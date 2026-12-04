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
    /// Adds and saves a new downtime. False when the machine already has an active one:
    /// another request got there first and the database's unique index caught it.
    /// </summary>
    Task<bool> TryAddAsync(Downtime downtime, CancellationToken cancellationToken);

    /// <summary>
    /// Saves the changes of a downtime read earlier. False when someone else changed it
    /// in the meantime; the downtime is then reloaded, so it shows the current values.
    /// </summary>
    Task<bool> TrySaveAsync(Downtime downtime, CancellationToken cancellationToken);
}