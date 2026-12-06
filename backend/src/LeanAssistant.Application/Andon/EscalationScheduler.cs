using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Outbox handler: when a downtime is reported, plans its escalations from the plant's setting:
/// the supervisor after the escalation time, the manager after twice as long.
/// A changed setting applies to downtimes reported afterwards.
/// </summary>
public sealed class EscalationScheduler(
    IOrganizationDirectory organization,
    IEscalationScheduler scheduler,
    ILogger<EscalationScheduler> logger) : IDomainEventHandler<DowntimeStatusChanged>
{
    public async Task HandleAsync(DowntimeStatusChanged domainEvent, CancellationToken cancellationToken)
    {
        if (domainEvent.Status != DowntimeStatus.Open)
        {
            return;
        }

        var minutes = await organization.FindEscalationMinutesAsync(domainEvent.FactoryId, cancellationToken);
        if (minutes is null)
        {
            logger.LogWarning(
                "Plant {FactoryId} of downtime {DowntimeId} was not found; no escalation planned",
                domainEvent.FactoryId, domainEvent.DowntimeId);
            return;
        }

        // Counted from the moment it was reported, not from now: the outbox may run a little late.
        var reportedAt = domainEvent.OccurredAt;
        scheduler.Schedule(domainEvent.DowntimeId, EscalationLevel.Supervisor, reportedAt.AddMinutes(minutes.Value));
        scheduler.Schedule(domainEvent.DowntimeId, EscalationLevel.Manager, reportedAt.AddMinutes(2 * minutes.Value));
    }
}