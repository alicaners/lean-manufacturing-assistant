using System.Collections.Concurrent;
using System.Net;
using System.Text.Json.Serialization;
using LeanAssistant.Api.Andon;
using LeanAssistant.Application.Andon;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Infrastructure.Outbox;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;
using Microsoft.AspNetCore.Http.Connections;
using Microsoft.AspNetCore.SignalR.Client;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;

namespace LeanAssistant.IntegrationTests.Andon;

[Collection(ApiCollection.Name)]
public sealed class AndonHubTests(ApiFactory factory)
{
    private readonly IdentityTestClient _api = new(factory.CreateClient());

    [Fact]
    public async Task Signed_in_user_connects_with_the_token_in_the_query_string()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var technician = await _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id);

        await using var connection = Connect(technician.Tokens.AccessToken);
        await connection.StartAsync();

        Assert.Equal(HubConnectionState.Connected, connection.State);
    }

    [Fact]
    public async Task Connection_without_a_token_is_refused()
    {
        await using var connection = Connect(accessToken: null);

        await Assert.ThrowsAnyAsync<Exception>(() => connection.StartAsync());
        Assert.Equal(HubConnectionState.Disconnected, connection.State);
    }

    [Fact]
    public async Task Downtime_change_reaches_its_line_the_technicians_and_plant_wide_users_only()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var otherLineMachine = await _api.CreateMachineOnAnotherLineAsync(admin, machine);
        var otherPlant = await _api.CreatePlantAsync(admin);

        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id, machine.LineId),
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id, otherLineMachine.LineId),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Manager, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, otherPlant.Id));

        await using var lineOperator = await ListenAsync(users[0]);
        await using var otherLineOperator = await ListenAsync(users[1]);
        await using var technician = await ListenAsync(users[2]);
        await using var manager = await ListenAsync(users[3]);
        await using var otherPlantTechnician = await ListenAsync(users[4]);

        var response = await _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", users[0].Tokens,
            new ReportDowntimeRequest(machine.Id, DowntimeReason.Mechanical, null));
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var downtime = await IdentityTestClient.ReadAsync<DowntimeResponse>(response);

        await WaitUntilAsync(() =>
            lineOperator.For(downtime.Id).Length > 0
            && technician.For(downtime.Id).Length > 0
            && manager.For(downtime.Id).Length > 0);

        var message = Assert.Single(technician.For(downtime.Id));
        Assert.Equal(DowntimeStatus.Open, message.Status);
        Assert.Equal(machine.LineId, message.LineId);
        Assert.Equal(machine.Id, message.MachineId);

        // Sent once to three groups, so everyone else would have it by now.
        await Task.Delay(TimeSpan.FromMilliseconds(500));
        Assert.Single(lineOperator.For(downtime.Id));
        Assert.Single(manager.For(downtime.Id));
        Assert.Empty(otherLineOperator.For(downtime.Id));
        Assert.Empty(otherPlantTechnician.For(downtime.Id));
    }

    [Fact]
    public async Task Every_status_change_is_sent_in_order()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));
        var (reporter, technicianUser) = (users[0], users[1]);

        await using var technician = await ListenAsync(technicianUser);

        var reported = await IdentityTestClient.ReadAsync<DowntimeResponse>(await _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", reporter.Tokens,
            new ReportDowntimeRequest(machine.Id, DowntimeReason.Electrical, null)));
        await _api.SendAsync(HttpMethod.Post, $"/api/downtimes/{reported.Id}/start", technicianUser.Tokens);
        await _api.SendAsync(
            HttpMethod.Post, $"/api/downtimes/{reported.Id}/resolve", technicianUser.Tokens,
            new ResolveDowntimeRequest(null));

        await WaitUntilAsync(() => technician.For(reported.Id).Length == 3);

        Assert.Equal(
            new[] { DowntimeStatus.Open, DowntimeStatus.InProgress, DowntimeStatus.Resolved },
            technician.For(reported.Id).Select(message => message.Status).ToArray());
    }

    [Fact]
    public async Task A_message_reaches_a_user_connected_to_another_API_instance()
    {
        // A second API instance on the same database and Redis, without an outbox worker of its own:
        // the message can only come from the first instance, through the Redis backplane.
        await using var secondInstance = factory.WithWebHostBuilder(builder =>
            builder.ConfigureTestServices(services =>
                services.Remove(services.Single(service => service.ImplementationType == typeof(OutboxProcessor)))));

        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));

        await using var technician = await ListenAsync(users[1], secondInstance.Server);

        // Reported to the first instance.
        var response = await _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", users[0].Tokens,
            new ReportDowntimeRequest(machine.Id, DowntimeReason.Material, null));
        var downtime = await IdentityTestClient.ReadAsync<DowntimeResponse>(response);

        await WaitUntilAsync(() => technician.For(downtime.Id).Length == 1);
        Assert.Equal(DowntimeStatus.Open, Assert.Single(technician.For(downtime.Id)).Status);
    }

    /// <summary>
    /// A real SignalR client over a WebSocket to an in-memory test server (the main one by default).
    /// The token goes in the query string, the way the mobile app sends it.
    /// </summary>
    private HubConnection Connect(string? accessToken, TestServer? server = null)
    {
        var target = server ?? factory.Server;
        var path = accessToken is null
            ? AndonHub.Route
            : $"{AndonHub.Route}?access_token={Uri.EscapeDataString(accessToken)}";

        return new HubConnectionBuilder()
            .WithUrl(new Uri(target.BaseAddress, path), options =>
            {
                options.Transports = HttpTransportType.WebSockets;
                options.SkipNegotiation = true;
                options.WebSocketFactory = async (context, cancellationToken) =>
                    await target.CreateWebSocketClient().ConnectAsync(context.Uri, cancellationToken);
            })
            .AddJsonProtocol(options =>
                options.PayloadSerializerOptions.Converters.Add(new JsonStringEnumConverter()))
            .Build();
    }

    /// <summary>Connects as the user and records every DowntimeChanged message they receive.</summary>
    private async Task<Listener> ListenAsync(SignedInUser user, TestServer? server = null)
    {
        var listener = new Listener(Connect(user.Tokens.AccessToken, server));
        await listener.Connection.StartAsync();
        return listener;
    }

    /// <summary>Waits until the condition holds; fails after 15 seconds.</summary>
    private static async Task WaitUntilAsync(Func<bool> condition)
    {
        var deadline = DateTimeOffset.UtcNow.AddSeconds(15);

        while (!condition())
        {
            if (DateTimeOffset.UtcNow > deadline)
            {
                Assert.Fail("The expected SignalR messages did not arrive in time.");
            }

            await Task.Delay(100);
        }
    }

    private sealed class Listener : IAsyncDisposable
    {
        private readonly ConcurrentQueue<DowntimeChangedMessage> _received = new();

        public Listener(HubConnection connection)
        {
            Connection = connection;

            // Registered before the connection starts, so no message can slip past.
            Connection.On<DowntimeChangedMessage>(nameof(IAndonClient.DowntimeChanged), _received.Enqueue);
        }

        public HubConnection Connection { get; }

        public DowntimeChangedMessage[] For(Guid downtimeId) =>
            _received.Where(message => message.DowntimeId == downtimeId).ToArray();

        public ValueTask DisposeAsync() => Connection.DisposeAsync();
    }
}