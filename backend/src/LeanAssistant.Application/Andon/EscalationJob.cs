using LeanAssistant.Domain.Andon;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Runs when a downtime may have waited too long (scheduled when it is reported).
/// Checks the downtime again: only if it is still open is the escalation recorded,
/// and only once per level. The notification itself goes out through the outbox.
/// </summary>
public sealed class EscalationJob(
    IDowntimeRepository downtimes,
    TimeProvider timeProvider,
    ILogger<EscalationJob> logger)
{
    public async Task RunAsync(Guid downtimeId, EscalationLevel level, CancellationToken cancellationToken)
    {
        // No user here, so no plant filter: the job sees the downtime whatever its plant.
        var downtime = await downtimes.FindByIdAsync(downtimeId, cancellationToken);
        if (downtime is not { Status: DowntimeStatus.Open })
        {
            logger.LogDebug(
                "Downtime {DowntimeId} is no longer open; no {Level} escalation", downtimeId, level);
            return;
        }

        var escalation = DowntimeEscalation.Record(downtime, level, timeProvider.GetUtcNow());
        if (!await downtimes.TryAddEscalationAsync(escalation, cancellationToken))
        {
            logger.LogDebug("Downtime {DowntimeId} was already escalated to {Level}", downtimeId, level);
            return;
        }

        logger.LogInformation("Downtime {DowntimeId} escalated to {Level}", downtimeId, level);
    }
}