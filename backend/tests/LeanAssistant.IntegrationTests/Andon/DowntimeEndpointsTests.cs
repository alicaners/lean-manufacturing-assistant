using System.Net;
using System.Text.Json;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Organization;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;

namespace LeanAssistant.IntegrationTests.Andon;

[Collection(ApiCollection.Name)]
public sealed class DowntimeEndpointsTests(ApiFactory factory)
{
    private readonly IdentityTestClient _api = new(factory.CreateClient());

    /// <summary>A fresh plant with one machine and one user of every role that takes part in Andon.</summary>
    private sealed record Plant(
        Guid Id,
        MachineResponse Machine,
        SignedInUser Operator,
        SignedInUser OtherOperator,
        SignedInUser Supervisor,
        SignedInUser Technician,
        SignedInUser OtherTechnician);

    // ---------- Happy path ----------

    [Fact]
    public async Task Operator_reports_and_technician_takes_and_resolves_the_downtime()
    {
        var plant = await CreatePlantAsync();

        var reported = await ReadDowntimeAsync(
            await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        Assert.Equal(DowntimeStatus.Open, reported.Status);
        Assert.Equal(plant.Id, reported.FactoryId);
        Assert.Equal(plant.Machine.LineId, reported.LineId);
        Assert.Equal(plant.Operator.User.Id, reported.ReportedById);

        var taken = await ReadDowntimeAsync(await StartAsync(plant.Technician, reported.Id));
        Assert.Equal(DowntimeStatus.InProgress, taken.Status);
        Assert.Equal(plant.Technician.User.Id, taken.TechnicianId);
        Assert.NotNull(taken.ResponseTimeSeconds);

        var resolved = await ReadDowntimeAsync(await ResolveAsync(plant.Technician, reported.Id, "Kalıp değiştirildi"));
        Assert.Equal(DowntimeStatus.Resolved, resolved.Status);
        Assert.Equal("Kalıp değiştirildi", resolved.ResolutionNote);
        Assert.NotNull(resolved.RepairTimeSeconds);
        Assert.NotNull(resolved.TotalDowntimeSeconds);

        // Anyone in the plant can read it.
        var read = await ReadDowntimeAsync(
            await _api.SendAsync(HttpMethod.Get, $"/api/downtimes/{reported.Id}", plant.Supervisor.Tokens));
        Assert.Equal(DowntimeStatus.Resolved, read.Status);
    }

    // ---------- One active downtime per machine ----------

    [Fact]
    public async Task Second_report_for_the_same_machine_answers_409_with_the_active_downtime()
    {
        var plant = await CreatePlantAsync();
        var first = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        var second = await ReportAsync(plant.OtherOperator, plant.Machine.Id);

        Assert.Equal(HttpStatusCode.Conflict, second.StatusCode);
        Assert.Equal(first.Id, (await ReadCurrentAsync(second)).Id);
    }

    [Fact]
    public async Task Two_reports_at_the_same_moment_create_only_one_downtime()
    {
        var plant = await CreatePlantAsync();

        var responses = await Task.WhenAll(
            ReportAsync(plant.Operator, plant.Machine.Id),
            ReportAsync(plant.OtherOperator, plant.Machine.Id));

        var created = Assert.Single(responses, response => response.StatusCode == HttpStatusCode.Created);
        var rejected = Assert.Single(responses, response => response.StatusCode == HttpStatusCode.Conflict);
        var winner = await ReadDowntimeAsync(created, HttpStatusCode.Created);
        Assert.Equal(winner.Id, (await ReadCurrentAsync(rejected)).Id);
    }

    [Fact]
    public async Task New_downtime_can_be_reported_after_the_previous_one_is_resolved()
    {
        var plant = await CreatePlantAsync();
        var first = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        await ReadDowntimeAsync(await StartAsync(plant.Technician, first.Id));
        await ReadDowntimeAsync(await ResolveAsync(plant.Technician, first.Id, null));

        var second = await ReportAsync(plant.Operator, plant.Machine.Id);

        Assert.Equal(HttpStatusCode.Created, second.StatusCode);
    }

    // ---------- Taking a downtime ----------

    [Fact]
    public async Task Two_technicians_taking_at_the_same_moment_only_one_wins()
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        var responses = await Task.WhenAll(
            StartAsync(plant.Technician, downtime.Id),
            StartAsync(plant.OtherTechnician, downtime.Id));

        var won = Assert.Single(responses, response => response.StatusCode == HttpStatusCode.OK);
        var lost = Assert.Single(responses, response => response.StatusCode == HttpStatusCode.Conflict);
        var winner = await ReadDowntimeAsync(won);

        // The loser sees who took it.
        var current = await ReadCurrentAsync(lost);
        Assert.Equal(DowntimeStatus.InProgress, current.Status);
        Assert.Equal(winner.TechnicianId, current.TechnicianId);
    }

    [Fact]
    public async Task Only_the_technician_who_took_it_can_resolve_it()
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        await ReadDowntimeAsync(await StartAsync(plant.Technician, downtime.Id));

        var response = await ResolveAsync(plant.OtherTechnician, downtime.Id, null);

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task Resolving_a_resolved_downtime_answers_409_with_its_current_state()
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        await ReadDowntimeAsync(await StartAsync(plant.Technician, downtime.Id));
        await ReadDowntimeAsync(await ResolveAsync(plant.Technician, downtime.Id, null));

        var again = await ResolveAsync(plant.Technician, downtime.Id, null);

        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal(DowntimeStatus.Resolved, (await ReadCurrentAsync(again)).Status);
    }

    // ---------- Cancelling ----------

    [Fact]
    public async Task Reporter_cancels_their_own_open_downtime()
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        var cancelled = await ReadDowntimeAsync(await CancelAsync(plant.Operator, downtime.Id, "Yanlış makine"));

        Assert.Equal(DowntimeStatus.Cancelled, cancelled.Status);
        Assert.Equal("Yanlış makine", cancelled.CancellationReason);
    }

    [Fact]
    public async Task Another_operator_cannot_cancel_but_a_supervisor_can()
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        var byOtherOperator = await CancelAsync(plant.OtherOperator, downtime.Id, "Yanlış");
        Assert.Equal(HttpStatusCode.Forbidden, byOtherOperator.StatusCode);

        var bySupervisor = await ReadDowntimeAsync(await CancelAsync(plant.Supervisor, downtime.Id, "Mükerrer bildirim"));
        Assert.Equal(DowntimeStatus.Cancelled, bySupervisor.Status);
        Assert.Equal(plant.Supervisor.User.Id, bySupervisor.CancelledById);
    }

    [Fact]
    public async Task Downtime_cannot_be_cancelled_once_a_technician_took_it()
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        await ReadDowntimeAsync(await StartAsync(plant.Technician, downtime.Id));

        var response = await CancelAsync(plant.Operator, downtime.Id, "Vazgeçtim");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal(DowntimeStatus.InProgress, (await ReadCurrentAsync(response)).Status);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    public async Task Cancel_without_a_reason_is_rejected(string reason)
    {
        var plant = await CreatePlantAsync();
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        var response = await CancelAsync(plant.Operator, downtime.Id, reason);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    // ---------- Permissions and plant scope ----------

    [Fact]
    public async Task Technician_cannot_report_and_operator_cannot_take()
    {
        var plant = await CreatePlantAsync();

        var reportByTechnician = await ReportAsync(plant.Technician, plant.Machine.Id);
        Assert.Equal(HttpStatusCode.Forbidden, reportByTechnician.StatusCode);

        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        var takeByOperator = await StartAsync(plant.Operator, downtime.Id);
        Assert.Equal(HttpStatusCode.Forbidden, takeByOperator.StatusCode);
    }

    [Fact]
    public async Task Machines_and_downtimes_of_another_plant_are_not_found()
    {
        var plant = await CreatePlantAsync();
        var otherPlant = await CreatePlantAsync();
        var otherDowntime = await ReadDowntimeAsync(
            await ReportAsync(otherPlant.Operator, otherPlant.Machine.Id), HttpStatusCode.Created);

        var report = await ReportAsync(plant.Operator, otherPlant.Machine.Id);
        var read = await _api.SendAsync(HttpMethod.Get, $"/api/downtimes/{otherDowntime.Id}", plant.Operator.Tokens);
        var take = await StartAsync(plant.Technician, otherDowntime.Id);

        Assert.Equal(HttpStatusCode.NotFound, report.StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, read.StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, take.StatusCode);
    }

    // ---------- Helpers ----------

    private async Task<Plant> CreatePlantAsync()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);

        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Supervisor, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));

        return new Plant(plant.Id, machine, users[0], users[1], users[2], users[3], users[4]);
    }

    private Task<HttpResponseMessage> ReportAsync(SignedInUser user, Guid machineId) =>
        _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", user.Tokens,
            new ReportDowntimeRequest(machineId, DowntimeReason.Mechanical, "Pres kalıbı sıkıştı"));

    private Task<HttpResponseMessage> StartAsync(SignedInUser user, Guid downtimeId) =>
        _api.SendAsync(HttpMethod.Post, $"/api/downtimes/{downtimeId}/start", user.Tokens);

    private Task<HttpResponseMessage> ResolveAsync(SignedInUser user, Guid downtimeId, string? note) =>
        _api.SendAsync(
            HttpMethod.Post, $"/api/downtimes/{downtimeId}/resolve", user.Tokens, new ResolveDowntimeRequest(note));

    private Task<HttpResponseMessage> CancelAsync(SignedInUser user, Guid downtimeId, string reason) =>
        _api.SendAsync(
            HttpMethod.Post, $"/api/downtimes/{downtimeId}/cancel", user.Tokens, new CancelDowntimeRequest(reason));

    private static async Task<DowntimeResponse> ReadDowntimeAsync(
        HttpResponseMessage response, HttpStatusCode expected = HttpStatusCode.OK)
    {
        Assert.Equal(expected, response.StatusCode);
        return await IdentityTestClient.ReadAsync<DowntimeResponse>(response);
    }

    /// <summary>The "downtime" a 409 answer carries: the downtime as it is now.</summary>
    private static async Task<DowntimeResponse> ReadCurrentAsync(HttpResponseMessage conflict)
    {
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);

        using var problem = JsonDocument.Parse(await conflict.Content.ReadAsStringAsync());
        var current = problem.RootElement.GetProperty("downtime").Deserialize<DowntimeResponse>(IdentityTestClient.Json);

        Assert.NotNull(current);
        return current;
    }
}