using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// A downtime as the API returns it. Durations are whole seconds and empty
/// until the step they measure has happened (docs/business-rules.md, section 3.3).
/// </summary>
public sealed record DowntimeResponse(
    Guid Id,
    Guid FactoryId,
    Guid LineId,
    Guid MachineId,
    DowntimeStatus Status,
    DowntimeReason Reason,
    string? Description,
    Guid ReportedById,
    DateTimeOffset OpenedAt,
    Guid? TechnicianId,
    DateTimeOffset? StartedAt,
    DateTimeOffset? ResolvedAt,
    string? ResolutionNote,
    Guid? CancelledById,
    DateTimeOffset? CancelledAt,
    string? CancellationReason,
    long? ResponseTimeSeconds,
    long? RepairTimeSeconds,
    long? TotalDowntimeSeconds)
{
    public static DowntimeResponse From(Downtime downtime) =>
        new(
            downtime.Id,
            downtime.FactoryId,
            downtime.LineId,
            downtime.MachineId,
            downtime.Status,
            downtime.Reason,
            downtime.Description,
            downtime.ReportedById,
            downtime.OpenedAt,
            downtime.TechnicianId,
            downtime.StartedAt,
            downtime.ResolvedAt,
            downtime.ResolutionNote,
            downtime.CancelledById,
            downtime.CancelledAt,
            downtime.CancellationReason,
            Seconds(downtime.ResponseTime),
            Seconds(downtime.RepairTime),
            Seconds(downtime.TotalDowntime));

    private static long? Seconds(TimeSpan? duration) =>
        duration is { } value ? (long)value.TotalSeconds : null;
}