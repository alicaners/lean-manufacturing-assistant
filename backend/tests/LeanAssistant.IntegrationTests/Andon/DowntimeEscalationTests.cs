using System.Net;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Identity;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Infrastructure.Outbox;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Hangfire;
using LeanAssistant.Application.Organization;

namespace LeanAssistant.IntegrationTests.Andon;

/// <summary>
/// The escalation job, run directly (its scheduling is tested separately):
/// who is notified, that it happens once, and that it never gets in a technician's way.
/// </summary>
[Collection(ApiCollection.Name)]
public sealed class DowntimeEscalationTests(ApiFactory factory)
{
    private readonly IdentityTestClient _api = new(factory.CreateClient());

    [Fact]
    public async Task Supervisor_escalation_reaches_the_line_and_plant_wide_supervisors()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var otherLineMachine = await _api.CreateMachineOnAnotherLineAsync(admin, machine);

        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Supervisor, plant.Id, machine.LineId),
            _api.CreateSignedInUserAsync(admin, Role.Supervisor, plant.Id, otherLineMachine.LineId),
            _api.CreateSignedInUserAsync(admin, Role.Supervisor, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Manager, plant.Id));
        var lineSupervisorPhone = await RegisterPhoneAsync(users[1]);
        await RegisterPhoneAsync(users[2]);
        var plantWideSupervisorPhone = await RegisterPhoneAsync(users[3]);
        await RegisterPhoneAsync(users[4]);

        var downtime = await ReportAsync(users[0], machine.Id);
        await RunEscalationAsync(downtime.Id, EscalationLevel.Supervisor);

        await WaitUntilAsync(() =>
            factory.PushNotifications.EscalationTokensFor(downtime.Id, EscalationLevel.Supervisor).Length > 0);

        // Not the other line's supervisor, not the manager (that is the next level).
        Assert.Equal(
            new[] { lineSupervisorPhone, plantWideSupervisorPhone }.Order().ToArray(),
            factory.PushNotifications.EscalationTokensFor(downtime.Id, EscalationLevel.Supervisor).Order().ToArray());
    }

    [Fact]
    public async Task Manager_escalation_reaches_the_managers()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Manager, plant.Id));
        var managerPhone = await RegisterPhoneAsync(users[1]);

        var downtime = await ReportAsync(users[0], machine.Id);
        await RunEscalationAsync(downtime.Id, EscalationLevel.Manager);

        await WaitUntilAsync(() =>
            factory.PushNotifications.EscalationTokensFor(downtime.Id, EscalationLevel.Manager).Length > 0);

        Assert.Equal(
            managerPhone,
            Assert.Single(factory.PushNotifications.EscalationTokensFor(downtime.Id, EscalationLevel.Manager)));
    }

    [Fact]
    public async Task Taken_downtime_is_not_escalated()
    {
        var (downtime, technician) = await ReportWithTechnicianAsync();
        await _api.SendAsync(HttpMethod.Post, $"/api/downtimes/{downtime.Id}/start", technician.Tokens);

        await RunEscalationAsync(downtime.Id, EscalationLevel.Supervisor);

        Assert.Empty(await ReadEscalationsAsync(downtime.Id));
        Assert.Equal(0, await CountEscalationEventsAsync(downtime.Id));
    }

    [Fact]
    public async Task Running_the_job_twice_escalates_once()
    {
        var (downtime, _) = await ReportWithTechnicianAsync();

        await RunEscalationAsync(downtime.Id, EscalationLevel.Supervisor);
        await RunEscalationAsync(downtime.Id, EscalationLevel.Supervisor);

        Assert.Single(await ReadEscalationsAsync(downtime.Id));
        Assert.Equal(1, await CountEscalationEventsAsync(downtime.Id));
    }

    [Fact]
    public async Task Taking_and_escalating_at_the_same_moment_never_fails_the_technician()
    {
        // Repeated, because a race shows up only now and then.
        for (var round = 0; round < 10; round++)
        {
            var (downtime, technician) = await ReportWithTechnicianAsync();

            var take = _api.SendAsync(HttpMethod.Post, $"/api/downtimes/{downtime.Id}/start", technician.Tokens);
            var escalate = RunEscalationAsync(downtime.Id, EscalationLevel.Supervisor);
            await Task.WhenAll(take, escalate);

            // The technician always succeeds; the escalation happened at most once.
            Assert.Equal(HttpStatusCode.OK, (await take).StatusCode);
            Assert.True((await ReadEscalationsAsync(downtime.Id)).Length <= 1);
        }
    }
    
    [Fact]
    public async Task Reporting_plans_both_escalations_from_the_plant_setting()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        await _api.SendAsync(
            HttpMethod.Put, $"/api/factories/{plant.Id}/escalation", admin, new UpdateEscalationRequest(3));
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var reporter = await _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id);

        var downtime = await ReportAsync(reporter, machine.Id);

        var planned = await WaitForPlannedEscalationsAsync(downtime.Id);
        var reportedAt = downtime.OpenedAt.UtcDateTime;
        Assert.Equal(reportedAt.AddMinutes(3), planned[EscalationLevel.Supervisor], TimeSpan.FromSeconds(1));
        Assert.Equal(reportedAt.AddMinutes(6), planned[EscalationLevel.Manager], TimeSpan.FromSeconds(1));
    }

    // ---------- Helpers ----------

    private async Task RunEscalationAsync(Guid downtimeId, EscalationLevel level)
    {
        await using var scope = factory.Services.CreateAsyncScope();
        var job = scope.ServiceProvider.GetRequiredService<EscalationJob>();
        await job.RunAsync(downtimeId, level, CancellationToken.None);
    }
    /// <summary>The escalation jobs Hangfire has planned for the downtime and when they will run; waits up to 15 seconds.</summary>
    private async Task<Dictionary<EscalationLevel, DateTime>> WaitForPlannedEscalationsAsync(Guid downtimeId)
    {
        var monitoring = factory.Services.GetRequiredService<JobStorage>().GetMonitoringApi();
        var deadline = DateTimeOffset.UtcNow.AddSeconds(15);

        while (true)
        {
            var planned = monitoring.ScheduledJobs(0, 10_000)
                .Select(entry => entry.Value)
                .Where(scheduled => scheduled.Job?.Args.Count == 3
                    && scheduled.Job.Args[0] is Guid id && id == downtimeId)
                .ToDictionary(scheduled => (EscalationLevel)scheduled.Job!.Args[1], scheduled => scheduled.EnqueueAt);

            if (planned.Count == 2)
            {
                return planned;
            }

            if (DateTimeOffset.UtcNow > deadline)
            {
                Assert.Fail("Hangfire did not plan both escalations of the downtime in time.");
            }

            await Task.Delay(200);
        }
    }
    


    private async Task<(DowntimeResponse Downtime, SignedInUser Technician)> ReportWithTechnicianAsync()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));

        return (await ReportAsync(users[0], machine.Id), users[1]);
    }

    private async Task<DowntimeResponse> ReportAsync(SignedInUser reporter, Guid machineId)
    {
        var response = await _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", reporter.Tokens,
            new ReportDowntimeRequest(machineId, DowntimeReason.Mechanical, null));

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        return await IdentityTestClient.ReadAsync<DowntimeResponse>(response);
    }

    private async Task<string> RegisterPhoneAsync(SignedInUser user)
    {
        var token = $"test-device:{Guid.NewGuid():N}";
        var response = await _api.SendAsync(
            HttpMethod.Post, "/api/devices", user.Tokens, new RegisterDeviceRequest(token));

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        return token;
    }

    private async Task<DowntimeEscalation[]> ReadEscalationsAsync(Guid downtimeId)
    {
        await using var dbContext = factory.CreateDbContext();
        return await dbContext.Set<DowntimeEscalation>()
            .AsNoTracking()
            .Where(escalation => escalation.DowntimeId == downtimeId)
            .ToArrayAsync();
    }

    /// <summary>How many escalation events of the downtime were written to the outbox.</summary>
    private async Task<int> CountEscalationEventsAsync(Guid downtimeId)
    {
        await using var dbContext = factory.CreateDbContext();
        var payloads = await dbContext.Set<OutboxMessage>()
            .Where(message => message.Type == nameof(DowntimeEscalated))
            .Select(message => message.Payload)
            .ToListAsync();

        return payloads.Count(payload => payload.Contains(downtimeId.ToString(), StringComparison.Ordinal));
    }

    /// <summary>Waits until the condition holds; fails after 15 seconds.</summary>
    private static async Task WaitUntilAsync(Func<bool> condition)
    {
        var deadline = DateTimeOffset.UtcNow.AddSeconds(15);

        while (!condition())
        {
            if (DateTimeOffset.UtcNow > deadline)
            {
                Assert.Fail("The expected escalation push did not happen in time.");
            }

            await Task.Delay(100);
        }
    }
}