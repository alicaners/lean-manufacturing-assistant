namespace LeanAssistant.Domain.Andon;

/// <summary>
/// Why a downtime refused a change. These are expected situations on the shop floor
/// (two technicians, a stale screen), so they are returned, not thrown.
/// </summary>
public enum DowntimeError
{
    /// <summary>Only an open downtime can be taken or cancelled. The API answers 409.</summary>
    NotOpen,

    /// <summary>Only a downtime being worked on can be resolved. The API answers 409.</summary>
    NotInProgress,

    /// <summary>Only the technician who took the downtime can resolve it. The API answers 403.</summary>
    NotAssignedTechnician,

    /// <summary>Only the person who reported it, or a supervisor, can cancel it. The API answers 403.</summary>
    NotAllowedToCancel
}