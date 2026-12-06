using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Domain.Andon;

/// <summary>
/// A downtime was reported (Open), taken (InProgress), resolved or cancelled.
/// Carries what the receivers need to decide who to notify: the plant and line
/// for the screens, the reason for the right maintenance team.
/// </summary>
public sealed record DowntimeStatusChanged(
    Guid DowntimeId,
    Guid FactoryId,
    Guid LineId,
    Guid MachineId,
    Guid ReportedById,
    DowntimeReason Reason,
    DowntimeStatus Status,
    DateTimeOffset OccurredAt) : IDomainEvent;