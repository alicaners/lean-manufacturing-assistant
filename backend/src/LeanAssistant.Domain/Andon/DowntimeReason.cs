namespace LeanAssistant.Domain.Andon;

/// <summary>
/// Why the machine stopped. Decides which team is notified.
/// Stored by name, so the order can change safely.
/// </summary>
public enum DowntimeReason
{
    Mechanical,
    Electrical,
    Material,
    Quality
}