namespace LeanAssistant.Domain.Andon;

/// <summary>
/// Where a downtime is in its life. Stored by name, so the order can change safely.
/// Open → InProgress → Resolved, or Open → Cancelled. Resolved and Cancelled are final.
/// </summary>
public enum DowntimeStatus
{
    /// <summary>Reported, waiting for a technician.</summary>
    Open,

    /// <summary>A technician has taken it and is working on the machine.</summary>
    InProgress,

    /// <summary>The machine runs again. Final.</summary>
    Resolved,

    /// <summary>Reported by mistake, closed before anyone took it. Final.</summary>
    Cancelled
}