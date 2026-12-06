using System.Net;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Organization;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;

namespace LeanAssistant.IntegrationTests.Andon;

/// <summary>
/// The Idempotency-Key on the downtime endpoints: what the offline queue of the app relies on
/// when it sends a request again because the answer never arrived.
/// </summary>
[Collection(ApiCollection.Name)]
public sealed class IdempotencyTests(ApiFactory factory)
{
    private readonly IdentityTestClient _api = new(factory.CreateClient());

    private sealed record Plant(
        MachineResponse Machine, MachineResponse OtherMachine,
        SignedInUser Operator, SignedInUser OtherOperator, SignedInUser Technician);

    [Fact]
    public async Task Repeated_report_with_the_same_key_gets_the_first_answer()
    {
        var plant = await CreatePlantAsync();
        var key = NewKey();

        var first = await ReportAsync(plant.Operator, plant.Machine.Id, key);
        var again = await ReportAsync(plant.Operator, plant.Machine.Id, key);

        Assert.Equal(HttpStatusCode.Created, first.StatusCode);
        Assert.Equal(HttpStatusCode.Created, again.StatusCode);
        Assert.True(again.Headers.Contains("Idempotent-Replayed"));
        Assert.Equal(
            (await IdentityTestClient.ReadAsync<DowntimeResponse>(first)).Id,
            (await IdentityTestClient.ReadAsync<DowntimeResponse>(again)).Id);
        Assert.Single(await ListAsync(plant, plant.Machine.Id));
    }

    [Fact]
    public async Task Repeated_take_with_the_same_key_gets_the_first_answer_not_a_conflict()
    {
        var plant = await CreatePlantAsync();
        var downtime = await IdentityTestClient.ReadAsync<DowntimeResponse>(
            await ReportAsync(plant.Operator, plant.Machine.Id, NewKey()));
        var key = NewKey();

        var first = await StartAsync(plant.Technician, downtime.Id, key);
        var again = await StartAsync(plant.Technician, downtime.Id, key);
        var withoutKey = await StartAsync(plant.Technician, downtime.Id, null);

        Assert.Equal(HttpStatusCode.OK, first.StatusCode);
        Assert.Equal(HttpStatusCode.OK, again.StatusCode);
        Assert.Equal(DowntimeStatus.InProgress, (await IdentityTestClient.ReadAsync<DowntimeResponse>(again)).Status);

        // Without the key it is a new request, and the downtime is no longer open.
        Assert.Equal(HttpStatusCode.Conflict, withoutKey.StatusCode);
    }

    [Fact]
    public async Task Same_key_for_a_different_request_is_rejected()
    {
        var plant = await CreatePlantAsync();
        var key = NewKey();
        await ReportAsync(plant.Operator, plant.Machine.Id, key);

        var otherMachine = await ReportAsync(plant.Operator, plant.OtherMachine.Id, key);

        Assert.Equal(HttpStatusCode.UnprocessableEntity, otherMachine.StatusCode);
        Assert.Empty(await ListAsync(plant, plant.OtherMachine.Id));
    }

    [Fact]
    public async Task Keys_belong_to_their_user()
    {
        var plant = await CreatePlantAsync();
        var key = NewKey();

        var byOperator = await ReportAsync(plant.Operator, plant.Machine.Id, key);
        var byOtherOperator = await ReportAsync(plant.OtherOperator, plant.OtherMachine.Id, key);

        Assert.Equal(HttpStatusCode.Created, byOperator.StatusCode);
        Assert.Equal(HttpStatusCode.Created, byOtherOperator.StatusCode);
        Assert.False(byOtherOperator.Headers.Contains("Idempotent-Replayed"));
    }

    [Fact]
    public async Task Same_key_twice_at_the_same_moment_runs_once()
    {
        var plant = await CreatePlantAsync();
        var key = NewKey();

        var responses = await Task.WhenAll(
            ReportAsync(plant.Operator, plant.Machine.Id, key),
            ReportAsync(plant.Operator, plant.Machine.Id, key));

        // One ran; the other was told to wait (409) or got the same answer (201).
        Assert.Contains(responses, response => response.StatusCode == HttpStatusCode.Created);
        Assert.All(responses, response =>
            Assert.Contains(response.StatusCode, new[] { HttpStatusCode.Created, HttpStatusCode.Conflict }));
        Assert.Single(await ListAsync(plant, plant.Machine.Id));
    }

    [Fact]
    public async Task Too_long_key_is_rejected()
    {
        var plant = await CreatePlantAsync();

        var response = await ReportAsync(plant.Operator, plant.Machine.Id, new string('x', 101));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Empty(await ListAsync(plant, plant.Machine.Id));
    }

    // ---------- Helpers ----------

    private async Task<Plant> CreatePlantAsync()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var otherMachine = await _api.CreateMachineOnAnotherLineAsync(admin, machine);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));

        return new Plant(machine, otherMachine, users[0], users[1], users[2]);
    }

    private Task<HttpResponseMessage> ReportAsync(SignedInUser user, Guid machineId, string? key) =>
        _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", user.Tokens,
            new ReportDowntimeRequest(machineId, DowntimeReason.Mechanical, null), key);

    private Task<HttpResponseMessage> StartAsync(SignedInUser user, Guid downtimeId, string? key) =>
        _api.SendAsync(HttpMethod.Post, $"/api/downtimes/{downtimeId}/start", user.Tokens, null, key);

    private async Task<DowntimeResponse[]> ListAsync(Plant plant, Guid machineId)
    {
        var response = await _api.SendAsync(
            HttpMethod.Get, $"/api/downtimes?machineId={machineId}", plant.Technician.Tokens);
        return (await IdentityTestClient.ReadAsync<CursorPage<DowntimeResponse>>(response)).Items;
    }

    private static string NewKey() => Guid.NewGuid().ToString();
}