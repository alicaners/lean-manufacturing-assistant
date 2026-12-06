using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Outbox handler: tells the supervisors of the line (and plant-wide supervisors),
/// or the plant's managers, that a downtime is still waiting for a technician.
/// </summary>
public sealed class EscalationNotifier(
    IDeviceDirectory devices,
    IPushSender push,
    ILogger<EscalationNotifier> logger) : IDomainEventHandler<DowntimeEscalated>
{
    public async Task HandleAsync(DowntimeEscalated domainEvent, CancellationToken cancellationToken)
    {
        var tokens = domainEvent.Level == EscalationLevel.Supervisor
            ? await devices.SupervisorDevicesAsync(domainEvent.FactoryId, domainEvent.LineId, cancellationToken)
            : await devices.ManagerDevicesAsync(domainEvent.FactoryId, cancellationToken);

        if (tokens.Count == 0)
        {
            return;
        }

        var waitedMinutes = (int)(domainEvent.OccurredAt - domainEvent.OpenedAt).TotalMinutes;
        var message = new PushMessage(
            "Duruş müdahale bekliyor",
            $"{AndonPushNotifier.ReasonText(domainEvent.Reason)} kaynaklı bir duruş {waitedMinutes} dakikadır üstlenilmedi.",
            new Dictionary<string, string>
            {
                ["type"] = "downtime",
                ["downtimeId"] = domainEvent.DowntimeId.ToString(),
                ["machineId"] = domainEvent.MachineId.ToString(),
                ["status"] = nameof(DowntimeStatus.Open),
                ["escalation"] = domainEvent.Level.ToString()
            });

        var unknown = await push.SendAsync(tokens, message, cancellationToken);
        if (unknown.Count > 0)
        {
            await devices.RemoveAsync(unknown, cancellationToken);
            logger.LogInformation("Removed {Count} device token(s) that Firebase no longer knows", unknown.Count);
        }
    }
}