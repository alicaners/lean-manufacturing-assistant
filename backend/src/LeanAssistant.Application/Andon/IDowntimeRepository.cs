using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Downtimes of the caller's plant. Unlike other repositories, the two write methods save
/// at once: only they can tell a database conflict apart and turn it into an answer.
/// </summary>
public interface IDowntimeRepository
{
    Task<Downtime?> FindByIdAsync(Guid id, CancellationToken cancellationToken);

    /// <summary>The open or in-progress downtime of the machine, if there is one.</summary>
    Task<Downtime?> FindActiveForMachineAsync(Guid machineId, CancellationToken cancellationToken);

    
    /// <summary>
    /// Downtimes matching the filter, newest first, starting right after <paramref name="after"/>
    /// (from the newest when null). Read only: the returned downtimes are not tracked.
    /// </summary>
    Task<IReadOnlyList<Downtime>> ListAsync(
        DowntimeFilter filter, DowntimeListPosition? after, int take, CancellationToken cancellationToken);

    
    /// <summary>The repair times of the resolved downtimes matching the filter, summed up in the database.</summary>
    Task<RepairTimeSummary> SummarizeRepairTimesAsync(MttrFilter filter, CancellationToken cancellationToken);    

    /// <summary>
    /// Adds and saves a new downtime. False when the machine already has an active one:
    /// another request got there first and the database's unique index caught it.
    /// </summary>
    Task<bool> TryAddAsync(Downtime downtime, CancellationToken cancellationToken);

    /// <summary>
    /// Saves the changes of a downtime read earlier. False when someone else changed it
    /// in the meantime; the downtime is then reloaded, so it shows the current values.
    /// </summary>
    Task<bool> TrySaveAsync(Downtime downtime, CancellationToken cancellationToken);
    
    /// <summary>
    /// Adds and saves an escalation. False when the downtime was already escalated to that level:
    /// the job ran twice, and the database's unique index caught it.
    /// </summary>
    Task<bool> TryAddEscalationAsync(DowntimeEscalation escalation, CancellationToken cancellationToken);
}