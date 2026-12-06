using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Domain.Andon;

/// <summary>An open downtime waited too long, and the supervisor or the manager is to be told.</summary>
public sealed record DowntimeEscalated(
    Guid DowntimeId,
    Guid FactoryId,
    Guid LineId,
    Guid MachineId,
    DowntimeReason Reason,
    EscalationLevel Level,
    DateTimeOffset OpenedAt,
    DateTimeOffset OccurredAt) : IDomainEvent;