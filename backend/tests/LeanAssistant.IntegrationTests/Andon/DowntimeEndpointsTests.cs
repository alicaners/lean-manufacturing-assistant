using System.Net;
using System.Text.Json;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Organization;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Infrastructure.Outbox;
using Microsoft.EntityFrameworkCore;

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

        [Fact]
    public async Task A_report_made_without_network_keeps_the_moment_it_was_made()
    {
        var plant = await CreatePlantAsync();
        // Whole seconds, so the moment comes back unchanged through JSON and PostgreSQL.
        var now = DateTimeOffset.UtcNow;
        var reportedAt = now.AddTicks(-(now.Ticks % TimeSpan.TicksPerSecond)).AddMinutes(-7);

        var reported = await ReadDowntimeAsync(
            await _api.SendAsync(
                HttpMethod.Post, "/api/downtimes", plant.Operator.Tokens,
                new ReportDowntimeRequest(plant.Machine.Id, DowntimeReason.Mechanical, null, reportedAt)),
            HttpStatusCode.Created);

        Assert.Equal(reportedAt, reported.OpenedAt);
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
    public async Task Operator_of_a_line_reports_only_for_machines_on_that_line()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await CreatePlantAsync();
        var otherLineMachine = await _api.CreateMachineOnAnotherLineAsync(admin, plant.Machine);
        var lineOperator = await _api.CreateSignedInUserAsync(
            admin, Role.Operator, plant.Id, plant.Machine.LineId);

        var onOtherLine = await ReportAsync(lineOperator, otherLineMachine.Id);
        var onOwnLine = await ReportAsync(lineOperator, plant.Machine.Id);

        Assert.Equal(HttpStatusCode.Forbidden, onOtherLine.StatusCode);
        Assert.Equal(HttpStatusCode.Created, onOwnLine.StatusCode);
    }

    [Fact]
    public async Task Supervisor_of_another_line_cannot_cancel()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await CreatePlantAsync();
        var otherLineMachine = await _api.CreateMachineOnAnotherLineAsync(admin, plant.Machine);
        var otherLineSupervisor = await _api.CreateSignedInUserAsync(
            admin, Role.Supervisor, plant.Id, otherLineMachine.LineId);
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        var response = await CancelAsync(otherLineSupervisor, downtime.Id, "Yanlış bildirim");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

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

        // ---------- List ----------

    [Fact]
    public async Task List_pages_cover_every_downtime_of_the_plant_newest_first()
    {
        var plant = await CreatePlantAsync();
        var created = new List<Guid>();
        for (var i = 0; i < 3; i++)
        {
            created.Add(await ReportAndResolveAsync(plant, plant.Machine.Id));
        }

        var open = await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        created.Add(open.Id);

        var seen = new List<Guid>();
        string? cursor = null;
        var pages = 0;

        do
        {
            var url = cursor is null ? "/api/downtimes?limit=3" : $"/api/downtimes?limit=3&cursor={cursor}";
            var page = await ReadPageAsync(plant.Supervisor, url);

            seen.AddRange(page.Items.Select(downtime => downtime.Id));
            cursor = page.NextCursor;
            pages++;
        }
        while (cursor is not null && pages < 10);

        // Four downtimes, three per page: two pages, newest first, each one exactly once.
        Assert.Equal(2, pages);
        Assert.Equal(Enumerable.Reverse(created).ToArray(), seen.ToArray());
    }

    [Fact]
    public async Task List_filters_by_status_machine_and_line()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await CreatePlantAsync();
        var otherMachine = await _api.CreateMachineOnAnotherLineAsync(admin, plant.Machine);

        var resolved = await ReportAndResolveAsync(plant, plant.Machine.Id);
        var open = (await ReadDowntimeAsync(
            await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created)).Id;
        var openOnOtherLine = (await ReadDowntimeAsync(
            await ReportAsync(plant.Operator, otherMachine.Id), HttpStatusCode.Created)).Id;

        var byStatus = await ReadPageAsync(plant.Supervisor, "/api/downtimes?status=Open");
        var byMachine = await ReadPageAsync(plant.Supervisor, $"/api/downtimes?machineId={plant.Machine.Id}");
        var byLine = await ReadPageAsync(plant.Supervisor, $"/api/downtimes?lineId={otherMachine.LineId}");

        Assert.Equal(new[] { openOnOtherLine, open }, byStatus.Items.Select(downtime => downtime.Id).ToArray());
        Assert.Equal(new[] { open, resolved }, byMachine.Items.Select(downtime => downtime.Id).ToArray());
        Assert.Equal(openOnOtherLine, Assert.Single(byLine.Items).Id);
    }

    [Fact]
    public async Task List_filters_by_the_time_the_downtime_was_opened()
    {
        var plant = await CreatePlantAsync();
        var before = DateTimeOffset.UtcNow.AddMinutes(-1);
        var downtime = await ReadDowntimeAsync(
            await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);
        var after = DateTimeOffset.UtcNow.AddMinutes(1);

        // The same moment written in Turkish time: the API must treat it like UTC.
        var beforeInTurkey = before.ToOffset(TimeSpan.FromHours(3));

        var inRange = await ReadPageAsync(
            plant.Supervisor, $"/api/downtimes?from={UrlTime(beforeInTurkey)}&to={UrlTime(after)}");
        var later = await ReadPageAsync(plant.Supervisor, $"/api/downtimes?from={UrlTime(after)}");
        var earlier = await ReadPageAsync(plant.Supervisor, $"/api/downtimes?to={UrlTime(before)}");

        Assert.Equal(downtime.Id, Assert.Single(inRange.Items).Id);
        Assert.Empty(later.Items);
        Assert.Empty(earlier.Items);
    }

    [Theory]
    [InlineData("/api/downtimes?cursor=not-a-valid-cursor")]
    [InlineData("/api/downtimes?limit=0")]
    [InlineData("/api/downtimes?limit=101")]
    [InlineData("/api/downtimes?from=2026-12-02T00:00:00Z&to=2026-12-01T00:00:00Z")]
    public async Task List_rejects_invalid_parameters(string url)
    {
        var admin = await _api.LoginAsAdminAsync();

        var response = await _api.SendAsync(HttpMethod.Get, url, admin);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }
        // ---------- Outbox ----------

    [Fact]
    public async Task Every_status_change_is_written_to_the_outbox()
    {
        var plant = await CreatePlantAsync();
        var downtimeId = await ReportAndResolveAsync(plant, plant.Machine.Id);

        var events = await ReadOutboxEventsAsync(plant.Machine.Id);

        Assert.All(events, raised => Assert.Equal(downtimeId, raised.DowntimeId));
        Assert.Equal(
            new[] { DowntimeStatus.Open, DowntimeStatus.InProgress, DowntimeStatus.Resolved },
            events.Select(raised => raised.Status).ToArray());
    }

    [Fact]
    public async Task Rejected_and_losing_changes_write_nothing_to_the_outbox()
    {
        var plant = await CreatePlantAsync();

        // Two reports at once: only one downtime is created.
        await Task.WhenAll(
            ReportAsync(plant.Operator, plant.Machine.Id),
            ReportAsync(plant.OtherOperator, plant.Machine.Id));
        var downtime = Assert.Single(
            (await ReadPageAsync(plant.Supervisor, $"/api/downtimes?machineId={plant.Machine.Id}")).Items);

        // Two technicians at once: one loses on the concurrency check.
        await Task.WhenAll(
            StartAsync(plant.Technician, downtime.Id),
            StartAsync(plant.OtherTechnician, downtime.Id));

        // Not allowed: a taken downtime cannot be cancelled.
        await CancelAsync(plant.Operator, downtime.Id, "Vazgeçtim");

        var events = await ReadOutboxEventsAsync(plant.Machine.Id);

        Assert.Equal(
            new[] { DowntimeStatus.Open, DowntimeStatus.InProgress },
            events.Select(raised => raised.Status).ToArray());
    }
    
    [Fact]
    public async Task Outbox_worker_hands_every_event_to_the_handlers()
    {
        var plant = await CreatePlantAsync();
        var downtimeId = await ReportAndResolveAsync(plant, plant.Machine.Id);

        await WaitUntilProcessedAsync(plant.Machine.Id, expectedCount: 3);

        var handled = HandledFor(plant.Machine.Id);
        Assert.All(handled, raised => Assert.Equal(downtimeId, raised.DowntimeId));
        Assert.Equal(
            new[] { DowntimeStatus.Open, DowntimeStatus.InProgress, DowntimeStatus.Resolved },
            handled.Select(raised => raised.Status).ToArray());
    }

    [Fact]
    public async Task A_failed_event_is_tried_again_later()
    {
        var plant = await CreatePlantAsync();
        factory.DowntimeEvents.FailNext(plant.Machine.Id, times: 1);

        await ReadDowntimeAsync(await ReportAsync(plant.Operator, plant.Machine.Id), HttpStatusCode.Created);

        // The first try fails; the next one, about 2 seconds later, succeeds.
        var message = Assert.Single(await WaitUntilProcessedAsync(plant.Machine.Id, expectedCount: 1));
        Assert.Equal(1, message.Attempts);
        Assert.Equal(RecordingDowntimeHandler.SimulatedFailure, message.LastError);
        Assert.Single(HandledFor(plant.Machine.Id));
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

    
    /// <summary>Reports a downtime and has the plant's technician take and resolve it.</summary>
    private async Task<Guid> ReportAndResolveAsync(Plant plant, Guid machineId)
    {
        var downtime = await ReadDowntimeAsync(await ReportAsync(plant.Operator, machineId), HttpStatusCode.Created);
        await ReadDowntimeAsync(await StartAsync(plant.Technician, downtime.Id));
        await ReadDowntimeAsync(await ResolveAsync(plant.Technician, downtime.Id, null));
        return downtime.Id;
    }

    private async Task<CursorPage<DowntimeResponse>> ReadPageAsync(SignedInUser user, string url)
    {
        var response = await _api.SendAsync(HttpMethod.Get, url, user.Tokens);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        return await IdentityTestClient.ReadAsync<CursorPage<DowntimeResponse>>(response);
    }

    // "+" in "+03:00" means a space in a URL, so the time must be escaped.
    private static string UrlTime(DateTimeOffset time) => Uri.EscapeDataString(time.ToString("O"));
    
    
    /// <summary>The downtime events written to the outbox for a machine, oldest first, read straight from the database.</summary>
    
    /// <summary>The downtime messages of a machine in the outbox, oldest first, read straight from the database.</summary>
    private async Task<(OutboxMessage Message, DowntimeStatusChanged Event)[]> ReadOutboxAsync(Guid machineId)
    {
        await using var dbContext = factory.CreateDbContext();

        var messages = await dbContext.Set<OutboxMessage>()
            .AsNoTracking()
            .Where(message => message.Type == nameof(DowntimeStatusChanged))
            .OrderBy(message => message.OccurredAt)
            .ThenBy(message => message.Id)
            .ToListAsync();

        return messages
            .Select(message => (
                Message: message,
                Event: JsonSerializer.Deserialize<DowntimeStatusChanged>(message.Payload, OutboxSerializer.Options)!))
            .Where(entry => entry.Event.MachineId == machineId)
            .ToArray();
    }

    private async Task<DowntimeStatusChanged[]> ReadOutboxEventsAsync(Guid machineId) =>
        (await ReadOutboxAsync(machineId)).Select(entry => entry.Event).ToArray();

    /// <summary>Waits until the worker has handled the machine's messages; fails after 15 seconds.</summary>
    private async Task<OutboxMessage[]> WaitUntilProcessedAsync(Guid machineId, int expectedCount)
    {
        var deadline = DateTimeOffset.UtcNow.AddSeconds(15);

        while (true)
        {
            var messages = (await ReadOutboxAsync(machineId)).Select(entry => entry.Message).ToArray();
            if (messages.Length == expectedCount && messages.All(message => message.ProcessedAt is not null))
            {
                return messages;
            }

            if (DateTimeOffset.UtcNow > deadline)
            {
                Assert.Fail($"The outbox worker did not handle {expectedCount} message(s) of the machine in time.");
            }

            await Task.Delay(200);
        }
    }

    private DowntimeStatusChanged[] HandledFor(Guid machineId) =>
        factory.DowntimeEvents.Handled.Where(handled => handled.MachineId == machineId).ToArray();
}