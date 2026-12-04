using LeanAssistant.Domain.Andon;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace LeanAssistant.IntegrationTests.Andon;

/// <summary>
/// Checks the Downtimes table itself on a real PostgreSQL: the mapping,
/// the one-active-downtime index and optimistic concurrency.
/// </summary>
[Collection(ApiCollection.Name)]
public sealed class DowntimePersistenceTests(ApiFactory factory)
{
    private static readonly DateTimeOffset OpenedAt =
        new(2026, 12, 4, 8, 0, 0, TimeSpan.Zero);

    // Every test uses its own machine, so tests sharing the database do not collide.
    private readonly Guid _factoryId = Guid.CreateVersion7();
    private readonly Guid _lineId = Guid.CreateVersion7();
    private readonly Guid _machineId = Guid.CreateVersion7();
    private readonly Guid _operator = Guid.CreateVersion7();
    private readonly Guid _technician = Guid.CreateVersion7();

    [Fact]
    public async Task Downtime_is_stored_and_read_back()
    {
        var downtime = NewDowntime();
        Assert.Null(downtime.StartWork(_technician, OpenedAt.AddMinutes(5)));
        Assert.Null(downtime.Resolve(_technician, "Kalıp değiştirildi", OpenedAt.AddMinutes(35)));
        await SaveAsync(downtime);

        await using var dbContext = factory.CreateDbContext();
        var stored = await dbContext.Set<Downtime>().SingleAsync(d => d.Id == downtime.Id);

        Assert.Equal(DowntimeStatus.Resolved, stored.Status);
        Assert.Equal(DowntimeReason.Electrical, stored.Reason);
        Assert.Equal("Sigorta attı", stored.Description);
        Assert.Equal(_technician, stored.TechnicianId);
        Assert.Equal(OpenedAt, stored.OpenedAt);
        Assert.Equal(TimeSpan.FromMinutes(30), stored.RepairTime);
        Assert.Equal("Kalıp değiştirildi", stored.ResolutionNote);
    }

    [Fact]
    public async Task Second_active_downtime_for_the_same_machine_is_rejected_by_the_database()
    {
        await SaveAsync(NewDowntime());

        var exception = await Assert.ThrowsAsync<DbUpdateException>(
            () => SaveAsync(NewDowntime(OpenedAt.AddMinutes(1))));

        var postgres = Assert.IsType<PostgresException>(exception.InnerException);
        Assert.Equal(PostgresErrorCodes.UniqueViolation, postgres.SqlState);
        Assert.Equal("IX_Downtimes_MachineId_Active", postgres.ConstraintName);
    }

    [Fact]
    public async Task New_downtime_can_be_reported_once_the_previous_one_is_closed()
    {
        var resolved = NewDowntime();
        Assert.Null(resolved.StartWork(_technician, OpenedAt.AddMinutes(5)));
        Assert.Null(resolved.Resolve(_technician, null, OpenedAt.AddMinutes(20)));
        await SaveAsync(resolved);

        var cancelled = NewDowntime(OpenedAt.AddMinutes(30));
        Assert.Null(cancelled.Cancel(_operator, canCancelAny: false, "Yanlış makine", OpenedAt.AddMinutes(31)));
        await SaveAsync(cancelled);

        await SaveAsync(NewDowntime(OpenedAt.AddMinutes(40)));

        await using var dbContext = factory.CreateDbContext();
        Assert.Equal(3, await dbContext.Set<Downtime>().CountAsync(d => d.MachineId == _machineId));
    }

    [Fact]
    public async Task Second_technician_saving_the_same_downtime_gets_a_concurrency_error()
    {
        var downtime = NewDowntime();
        await SaveAsync(downtime);

        // Two technicians open the downtime at the same time and both see it Open.
        await using var first = factory.CreateDbContext();
        await using var second = factory.CreateDbContext();
        var seenByFirst = await first.Set<Downtime>().SingleAsync(d => d.Id == downtime.Id);
        var seenBySecond = await second.Set<Downtime>().SingleAsync(d => d.Id == downtime.Id);

        Assert.Null(seenByFirst.StartWork(_technician, OpenedAt.AddMinutes(5)));
        Assert.Null(seenBySecond.StartWork(Guid.CreateVersion7(), OpenedAt.AddMinutes(5)));

        await first.SaveChangesAsync();
        await Assert.ThrowsAsync<DbUpdateConcurrencyException>(() => second.SaveChangesAsync());

        await using var check = factory.CreateDbContext();
        var stored = await check.Set<Downtime>().SingleAsync(d => d.Id == downtime.Id);
        Assert.Equal(_technician, stored.TechnicianId);
    }

    private Downtime NewDowntime(DateTimeOffset? openedAt = null)
    {
        var at = openedAt ?? OpenedAt;
        var downtime = Downtime.Report(
            _factoryId, _lineId, _machineId, DowntimeReason.Electrical, "Sigorta attı", _operator, at);

        // The audit interceptor sets these in the app; this context has no interceptor.
        downtime.MarkCreated(at);
        return downtime;
    }

    private async Task SaveAsync(Downtime downtime)
    {
        await using var dbContext = factory.CreateDbContext();
        dbContext.Add(downtime);
        await dbContext.SaveChangesAsync();
    }
}