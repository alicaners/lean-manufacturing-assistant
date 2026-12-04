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

    public Task<Downtime?> FindByIdAsync(Guid id, CancellationToken cancellationToken) =>
        dbContext.Set<Downtime>()
            .SingleOrDefaultAsync(downtime => downtime.Id == id, cancellationToken);

    public Task<Downtime?> FindActiveForMachineAsync(Guid machineId, CancellationToken cancellationToken) =>
        dbContext.Set<Downtime>()
            .SingleOrDefaultAsync(
                downtime => downtime.MachineId == machineId
                    && (downtime.Status == DowntimeStatus.Open || downtime.Status == DowntimeStatus.InProgress),
                cancellationToken);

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
            return false;
        }
    }
}