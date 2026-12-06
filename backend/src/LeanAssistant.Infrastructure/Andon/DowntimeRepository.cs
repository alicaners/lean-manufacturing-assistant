using LeanAssistant.Application.Andon;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace LeanAssistant.Infrastructure.Andon;

public sealed class DowntimeRepository(AppDbContext dbContext) : IDowntimeRepository
{
    /// <summary>The partial unique index in <see cref="DowntimeConfiguration"/>.</summary>
    internal const string ActiveDowntimeIndex = "IX_Downtimes_MachineId_Active";
    
    /// <summary>The unique index in <see cref="DowntimeEscalationConfiguration"/>.</summary>
    internal const string OneEscalationPerLevelIndex = "IX_DowntimeEscalations_DowntimeId_Level";

    public Task<Downtime?> FindByIdAsync(Guid id, CancellationToken cancellationToken) =>
        dbContext.Set<Downtime>()
            .SingleOrDefaultAsync(downtime => downtime.Id == id, cancellationToken);

    public Task<Downtime?> FindActiveForMachineAsync(Guid machineId, CancellationToken cancellationToken) =>
        dbContext.Set<Downtime>()
            .SingleOrDefaultAsync(
                downtime => downtime.MachineId == machineId
                    && (downtime.Status == DowntimeStatus.Open || downtime.Status == DowntimeStatus.InProgress),
                cancellationToken);

    
    public async Task<IReadOnlyList<Downtime>> ListAsync(
        DowntimeFilter filter, DowntimeListPosition? after, int take, CancellationToken cancellationToken)
    {
        var query = dbContext.Set<Downtime>().AsNoTracking();

        if (filter.Status is { } status)
        {
            query = query.Where(downtime => downtime.Status == status);
        }

        if (filter.LineId is { } lineId)
        {
            query = query.Where(downtime => downtime.LineId == lineId);
        }

        if (filter.MachineId is { } machineId)
        {
            query = query.Where(downtime => downtime.MachineId == machineId);
        }

        if (filter.From is { } from)
        {
            query = query.Where(downtime => downtime.OpenedAt >= from);
        }

        if (filter.To is { } to)
        {
            query = query.Where(downtime => downtime.OpenedAt < to);
        }

        // Keyset paging, newest first: continue with the rows that come after the last one
        // of the previous page. PostgreSQL compares the pair in one step:
        // ("OpenedAt", "Id") < (@openedAt, @id), and walks the (FactoryId, OpenedAt, Id) index.
        if (after is not null)
        {
            var (openedAt, id) = (after.OpenedAt, after.Id);
            query = query.Where(downtime => EF.Functions.LessThan(
                ValueTuple.Create(downtime.OpenedAt, downtime.Id),
                ValueTuple.Create(openedAt, id)));
        }

        return await query
            .OrderByDescending(downtime => downtime.OpenedAt)
            .ThenByDescending(downtime => downtime.Id)
            .Take(take)
            .ToListAsync(cancellationToken);
    }       

    
    public async Task<RepairTimeSummary> SummarizeRepairTimesAsync(
        MttrFilter filter, CancellationToken cancellationToken)
    {
        var (from, to) = (filter.From, filter.To);

        // Only resolved downtimes count: cancelled and still active ones have no repair time.
        var resolved = dbContext.Set<Downtime>()
            .AsNoTracking()
            .Where(downtime => downtime.Status == DowntimeStatus.Resolved
                && downtime.OpenedAt >= from
                && downtime.OpenedAt < to);

        if (filter.LineId is { } lineId)
        {
            resolved = resolved.Where(downtime => downtime.LineId == lineId);
        }

        if (filter.MachineId is { } machineId)
        {
            resolved = resolved.Where(downtime => downtime.MachineId == machineId);
        }

        var count = await resolved.CountAsync(cancellationToken);
        if (count == 0)
        {
            return new RepairTimeSummary(null, 0);
        }

        // AVG(date_part('epoch', "ResolvedAt" - "StartedAt")) in SQL: the rows never leave the database.
        var averageSeconds = await resolved.AverageAsync(
            downtime => (downtime.ResolvedAt!.Value - downtime.StartedAt!.Value).TotalSeconds,
            cancellationToken);

        return new RepairTimeSummary(averageSeconds, count);
    }     

    public async Task<bool> TryAddAsync(Downtime downtime, CancellationToken cancellationToken)
    {
        dbContext.Add(downtime);

        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateException exception) when (exception.InnerException is PostgresException
        {
            SqlState: PostgresErrorCodes.UniqueViolation,
            ConstraintName: ActiveDowntimeIndex
        })
        {
            // The row was not written; stop tracking it so it is not tried again.
            dbContext.Entry(downtime).State = EntityState.Detached;
            return false;
        }
    }

    public async Task<bool> TrySaveAsync(Downtime downtime, CancellationToken cancellationToken)
    {
        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateConcurrencyException)
        {
            // Someone else saved first. Read the row again, so the caller can show what it is now.
            await dbContext.Entry(downtime).ReloadAsync(cancellationToken);

            // The change was lost, so its event must not be written by a later save.
            downtime.ClearDomainEvents();
            return false;
        }
    }
    
    public async Task<bool> TryAddEscalationAsync(DowntimeEscalation escalation, CancellationToken cancellationToken)
    {
        dbContext.Add(escalation);

        try
        {
            await dbContext.SaveChangesAsync(cancellationToken);
            return true;
        }
        catch (DbUpdateException exception) when (exception.InnerException is PostgresException
        {
            SqlState: PostgresErrorCodes.UniqueViolation,
            ConstraintName: OneEscalationPerLevelIndex
        })
        {
            // Not written, and neither was its outbox message; stop tracking it.
            dbContext.Entry(escalation).State = EntityState.Detached;
            return false;
        }
    }
}