using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.SharedKernel;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Outbox handler: push notifications for phones whose app may be closed.
/// A reported downtime goes to the technicians who handle its reason; a resolved one to its reporter.
/// Taken and cancelled downtimes reach the open screens through SignalR only.
/// If sending fails, the outbox worker tries again later.
/// </summary>
public sealed class AndonPushNotifier(
    IDeviceDirectory devices,
    IPushSender push,
    ILogger<AndonPushNotifier> logger) : IDomainEventHandler<DowntimeStatusChanged>
{
    public async Task HandleAsync(DowntimeStatusChanged domainEvent, CancellationToken cancellationToken)
    {
        IReadOnlyList<string> tokens;
        PushMessage message;

        switch (domainEvent.Status)
        {
            case DowntimeStatus.Open:
                tokens = await devices.TechnicianDevicesAsync(
                    domainEvent.FactoryId, SpecialtyFor(domainEvent.Reason), cancellationToken);
                message = new PushMessage(
                    "Yeni duruş",
                    $"{ReasonText(domainEvent.Reason)} kaynaklı bir duruş bildirildi. Müdahale bekleniyor.",
                    DataFor(domainEvent));
                break;

            case DowntimeStatus.Resolved:
                tokens = await devices.UserDevicesAsync(domainEvent.ReportedById, cancellationToken);
                message = new PushMessage(
                    "Duruş çözüldü",
                    "Bildirdiğiniz duruş çözüldü, makine yeniden çalışıyor.",
                    DataFor(domainEvent));
                break;

            default:
                return;
        }

        if (tokens.Count == 0)
        {
            return;
        }

        var unknown = await push.SendAsync(tokens, message, cancellationToken);
        if (unknown.Count > 0)
        {
            await devices.RemoveAsync(unknown, cancellationToken);
            logger.LogInformation("Removed {Count} device token(s) that Firebase no longer knows", unknown.Count);
        }
    }

    /// <summary>Which technicians a downtime is for. A new reason must be added here, or reporting it fails.</summary>
    public static MaintenanceSpecialty SpecialtyFor(DowntimeReason reason) => reason switch
    {
        DowntimeReason.Mechanical => MaintenanceSpecialty.Mechanical,
        DowntimeReason.Electrical => MaintenanceSpecialty.Electrical,
        DowntimeReason.Material => MaintenanceSpecialty.Material,
        DowntimeReason.Quality => MaintenanceSpecialty.Quality,
        _ => throw new ArgumentOutOfRangeException(nameof(reason), reason, "No specialty for this reason.")
    };

    internal static string ReasonText(DowntimeReason reason) => reason switch
    {
        DowntimeReason.Mechanical => "Mekanik",
        DowntimeReason.Electrical => "Elektrik",
        DowntimeReason.Material => "Malzeme",
        DowntimeReason.Quality => "Kalite",
        _ => reason.ToString()
    };

    // Lets the app open the right downtime when the notification is tapped.
    private static Dictionary<string, string> DataFor(DowntimeStatusChanged domainEvent) => new()
    {
        ["type"] = "downtime",
        ["downtimeId"] = domainEvent.DowntimeId.ToString(),
        ["machineId"] = domainEvent.MachineId.ToString(),
        ["status"] = domainEvent.Status.ToString()
    };
}