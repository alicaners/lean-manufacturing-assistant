using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Application.Andon;

public enum AndonError
{
    /// <summary>No such downtime, or it belongs to another plant (we do not say which). 404.</summary>
    NotFound,

    /// <summary>No such machine in the caller's plant. 404.</summary>
    MachineNotFound,

    /// <summary>The machine already has an open or in-progress downtime; it is returned. 409.</summary>
    AlreadyActive,

    /// <summary>Only an open downtime can be taken or cancelled; the current one is returned. 409.</summary>
    NotOpen,

    /// <summary>Only a downtime being worked on can be resolved; the current one is returned. 409.</summary>
    NotInProgress,

    /// <summary>Someone else changed the downtime at the same moment; the current one is returned. 409.</summary>
    ChangedConcurrently,

    /// <summary>Only the technician who took the downtime can resolve it. 403.</summary>
    NotAssignedTechnician,

      /// <summary>Only the reporter, or a supervisor, can cancel the downtime. 403.</summary>
    NotAllowedToCancel,

    /// <summary>The machine is on another line than the caller's. 403.</summary>
    OutsideLine
}

/// <summary>
/// Either the downtime after the change, or the reason there was no change.
/// For a conflict the downtime as it is now comes with the error, so the client can show it.
/// </summary>
public sealed record AndonResult(AndonError? Error, DowntimeResponse? Downtime)
{
    public static AndonResult Success(Downtime downtime) =>
        new(null, DowntimeResponse.From(downtime));

    public static AndonResult Failure(AndonError error, Downtime? current = null) =>
        new(error, current is null ? null : DowntimeResponse.From(current));
}