using System.Net;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Organization;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;

namespace LeanAssistant.IntegrationTests.Andon;

/// <summary>
/// MTTR through the API. The downtimes are written straight to the database with fixed times,
/// so the expected values are exact: the example in docs/business-rules.md, section 3.3.
/// </summary>
[Collection(ApiCollection.Name)]
public sealed class DowntimeMttrEndpointsTests(ApiFactory factory)
{
    private static readonly DateTimeOffset Day = new(2026, 3, 10, 0, 0, 0, TimeSpan.Zero);
    private const string DayPeriod = "from=2026-03-10T00:00:00Z&to=2026-03-11T00:00:00Z";

    private readonly IdentityTestClient _api = new(factory.CreateClient());

    /// <summary>A plant with a press (line 1) and a paint booth (line 2) and their downtimes.</summary>
    private sealed record Scenario(
        MachineResponse Press,
        MachineResponse PaintBooth,
        SignedInUser Manager,
        SignedInUser PaintSupervisor,
        SignedInUser Operator,
        Downtime[] PressDowntimesOfTheDay);

    [Fact]
    public async Task Mttr_of_a_machine_matches_the_business_rules_example()
    {
        var scenario = await CreateScenarioAsync();

        var mttr = await ReadMttrAsync(
            scenario.Manager, $"/api/downtimes/mttr?{DayPeriod}&machineId={scenario.Press.Id}");

        // A: 30 min, B: 10 min. The cancelled, the open and the next day's downtime are left out.
        Assert.Equal(20 * 60, mttr.MeanTimeToRepairSeconds);
        Assert.Equal(2, mttr.ResolvedCount);

        // The database gives the same answer as the domain's own calculation.
        var expected = DowntimeMetrics.MeanTimeToRepair(scenario.PressDowntimesOfTheDay);
        Assert.Equal((long)expected!.Value.TotalSeconds, mttr.MeanTimeToRepairSeconds);
    }

    [Fact]
    public async Task Mttr_of_the_plant_covers_every_line()
    {
        var scenario = await CreateScenarioAsync();

        var mttr = await ReadMttrAsync(scenario.Manager, $"/api/downtimes/mttr?{DayPeriod}");

        // Press 30 and 10 min, paint booth 40 min: (30 + 10 + 40) / 3 = 26 min 40 s.
        Assert.Equal(26 * 60 + 40, mttr.MeanTimeToRepairSeconds);
        Assert.Equal(3, mttr.ResolvedCount);
    }

    [Fact]
    public async Task Supervisor_of_a_line_sees_only_that_line()
    {
        var scenario = await CreateScenarioAsync();

        var ownLine = await ReadMttrAsync(scenario.PaintSupervisor, $"/api/downtimes/mttr?{DayPeriod}");
        var otherLine = await _api.SendAsync(
            HttpMethod.Get,
            $"/api/downtimes/mttr?{DayPeriod}&lineId={scenario.Press.LineId}",
            scenario.PaintSupervisor.Tokens);

        Assert.Equal(40 * 60, ownLine.MeanTimeToRepairSeconds);
        Assert.Equal(1, ownLine.ResolvedCount);
        Assert.Equal(HttpStatusCode.Forbidden, otherLine.StatusCode);
    }

    [Fact]
    public async Task Mttr_is_empty_when_nothing_was_resolved()
    {
        var scenario = await CreateScenarioAsync();

        var mttr = await ReadMttrAsync(
            scenario.Manager, "/api/downtimes/mttr?from=2026-03-12T00:00:00Z&to=2026-03-13T00:00:00Z");

        Assert.Null(mttr.MeanTimeToRepairSeconds);
        Assert.Equal(0, mttr.ResolvedCount);
    }

    [Fact]
    public async Task Operator_cannot_see_mttr()
    {
        var scenario = await CreateScenarioAsync();

        var response = await _api.SendAsync(
            HttpMethod.Get, $"/api/downtimes/mttr?{DayPeriod}", scenario.Operator.Tokens);

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Theory]
    [InlineData("/api/downtimes/mttr")]
    [InlineData("/api/downtimes/mttr?from=2026-03-10T00:00:00Z")]
    [InlineData("/api/downtimes/mttr?from=2026-03-11T00:00:00Z&to=2026-03-10T00:00:00Z")]
    public async Task Mttr_needs_a_valid_period(string url)
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var manager = await _api.CreateSignedInUserAsync(admin, Role.Manager, plant.Id);

        var response = await _api.SendAsync(HttpMethod.Get, url, manager.Tokens);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    // ---------- Helpers ----------

    private async Task<Scenario> CreateScenarioAsync()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var press = await _api.CreateMachineAsync(admin, plant.Id);
        var paintBooth = await _api.CreateMachineOnAnotherLineAsync(admin, press);

        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Manager, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Supervisor, plant.Id, paintBooth.LineId),
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id));

        var reporter = users[2].User.Id;
        var technician = Guid.CreateVersion7();

        // The example of business-rules section 3.3, plus the downtimes MTTR must leave out.
        var pressDowntimesOfTheDay = new[]
        {
            Resolved(press, reporter, technician, Day.AddHours(8), takenAfterMinutes: 5, repairedInMinutes: 30),
            Resolved(press, reporter, technician, Day.AddHours(10), takenAfterMinutes: 12, repairedInMinutes: 10),
            Cancelled(press, reporter, Day.AddHours(11)),
            Report(press, reporter, Day.AddHours(12))
        };
        var nextDay = Resolved(press, reporter, technician, Day.AddDays(1).AddHours(9), 1, 60);
        var paint = Resolved(paintBooth, reporter, technician, Day.AddHours(9), 1, 40);

        await using (var dbContext = factory.CreateDbContext())
        {
            dbContext.AddRange(pressDowntimesOfTheDay);
            dbContext.AddRange(nextDay, paint);
            await dbContext.SaveChangesAsync();
        }

        return new Scenario(press, paintBooth, users[0], users[1], users[2], pressDowntimesOfTheDay);
    }

    private static Downtime Report(MachineResponse machine, Guid reporter, DateTimeOffset openedAt) =>
        Downtime.Report(
            machine.FactoryId, machine.LineId, machine.Id, DowntimeReason.Mechanical, null, reporter, openedAt);

    private static Downtime Resolved(
        MachineResponse machine, Guid reporter, Guid technician,
        DateTimeOffset openedAt, int takenAfterMinutes, int repairedInMinutes)
    {
        var downtime = Report(machine, reporter, openedAt);
        var startedAt = openedAt.AddMinutes(takenAfterMinutes);

        Assert.Null(downtime.StartWork(technician, startedAt));
        Assert.Null(downtime.Resolve(technician, null, startedAt.AddMinutes(repairedInMinutes)));
        return downtime;
    }

    private static Downtime Cancelled(MachineResponse machine, Guid reporter, DateTimeOffset openedAt)
    {
        var downtime = Report(machine, reporter, openedAt);

        Assert.Null(downtime.Cancel(reporter, false, "Yanlış bildirim", openedAt.AddMinutes(2)));
        return downtime;
    }

    private async Task<MttrResponse> ReadMttrAsync(SignedInUser user, string url)
    {
        var response = await _api.SendAsync(HttpMethod.Get, url, user.Tokens);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        return await IdentityTestClient.ReadAsync<MttrResponse>(response);
    }
}