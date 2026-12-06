using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Api.Andon;

/// <summary>The messages the Andon hub sends to the app. The app only listens.</summary>
public interface IAndonClient
{
    /// <summary>A downtime was reported, taken, resolved or cancelled.</summary>
    Task DowntimeChanged(DowntimeChangedMessage message);
}

/// <summary>
/// "Something changed" news, not the full record: the app refreshes from the API when it needs more.
/// If the message is lost, the app gets the current state when it reconnects (docs/architecture.md).
/// </summary>
public sealed record DowntimeChangedMessage(
    Guid DowntimeId,
    Guid LineId,
    Guid MachineId,
    DowntimeStatus Status,
    DowntimeReason Reason,
    DateTimeOffset OccurredAt);