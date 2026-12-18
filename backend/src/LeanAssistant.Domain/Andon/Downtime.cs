using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Domain.Andon;

/// <summary>
/// A machine stop reported from the shop floor (Andon). See docs/business-rules.md, section 3.
/// The status changes only through the methods below, so an invalid change
/// (e.g. starting work on a resolved downtime) cannot happen.
/// </summary>
public sealed class Downtime : Entity, IFactoryScoped, IAudited
{
    public const int DescriptionMaxLength = 1000;
    public const int NoteMaxLength = 1000;

    /// <summary>
    /// How long a report may wait on a phone without network and still keep the moment it
    /// was made: as long as the server keeps an Idempotency-Key.
    /// </summary>
    public static readonly TimeSpan MaxReportDelay = TimeSpan.FromHours(24);

    // Used by EF Core when it reads a downtime from the database.
    private Downtime()
    {
    }

    private Downtime(
        Guid factoryId,
        Guid lineId,
        Guid machineId,
        DowntimeReason reason,
        string? description,
        Guid reportedById,
        DateTimeOffset openedAt)
    {
        FactoryId = factoryId;
        LineId = lineId;
        MachineId = machineId;
        Reason = reason;
        Description = description;
        ReportedById = reportedById;
        OpenedAt = openedAt;
        Status = DowntimeStatus.Open;
    }

    public Guid FactoryId { get; private set; }

    /// <summary>The machine's line. Kept here so a line's screens can be notified without a join.</summary>
    public Guid LineId { get; private set; }

    public Guid MachineId { get; private set; }

    public DowntimeReason Reason { get; private set; }

    public string? Description { get; private set; }

    public DowntimeStatus Status { get; private set; }

    public Guid ReportedById { get; private set; }

    public DateTimeOffset OpenedAt { get; private set; }

    /// <summary>The technician who took the downtime.</summary>
    public Guid? TechnicianId { get; private set; }

    public DateTimeOffset? StartedAt { get; private set; }

    public DateTimeOffset? ResolvedAt { get; private set; }

    public string? ResolutionNote { get; private set; }

    public Guid? CancelledById { get; private set; }

    public DateTimeOffset? CancelledAt { get; private set; }

    public string? CancellationReason { get; private set; }

    /// <summary>Open or in progress. A machine can have at most one active downtime.</summary>
    public bool IsActive => Status is DowntimeStatus.Open or DowntimeStatus.InProgress;

    /// <summary>Response time: from reporting until a technician took it. Empty until taken.</summary>
    public TimeSpan? ResponseTime => StartedAt - OpenedAt;

    /// <summary>Repair time: from taking it until the machine runs again. Empty until resolved.</summary>
    public TimeSpan? RepairTime => ResolvedAt - StartedAt;

    /// <summary>Total downtime: from reporting until resolved. Empty until resolved.</summary>
    public TimeSpan? TotalDowntime => ResolvedAt - OpenedAt;

    Guid? IFactoryScoped.FactoryId => FactoryId;

    /// <summary>
    /// Opens a downtime. Takes ids rather than a Machine, because modules must not
    /// depend on each other; the application layer checks that the machine exists.
    /// </summary>
    public static Downtime Report(
        Guid factoryId,
        Guid lineId,
        Guid machineId,
        DowntimeReason reason,
        string? description,
        Guid reportedById,
        DateTimeOffset now)
    {
        RequireId(factoryId, nameof(factoryId));
        RequireId(lineId, nameof(lineId));
        RequireId(machineId, nameof(machineId));
        RequireId(reportedById, nameof(reportedById));
        EnsureUtc(now);

        if (!Enum.IsDefined(reason))
        {
            throw new ArgumentOutOfRangeException(nameof(reason), reason, "Unknown reason.");
        }

        // NEW: kept in a variable so its event can be raised before returning it.
        var downtime = new Downtime(
            factoryId,
            lineId,
            machineId,
            reason,
            OptionalText(description, DescriptionMaxLength, nameof(description)),
            reportedById,
            now);

        downtime.RaiseStatusChanged(now);
        return downtime;
    }


    /// <summary>
    /// When a downtime began: the moment the operator reported it on the phone, which may
    /// have waited there without network. A moment after <paramref name="receivedAt"/>, or
    /// longer before it than <see cref="MaxReportDelay"/>, means the phone's clock is wrong;
    /// then the moment the server received the report counts.
    /// </summary>
    public static DateTimeOffset OpenedAtFor(DateTimeOffset? reportedAt, DateTimeOffset receivedAt)
    {
        EnsureUtc(receivedAt);

        if (reportedAt?.ToUniversalTime() is { } reported
            && reported <= receivedAt
            && receivedAt - reported <= MaxReportDelay)
        {
            return reported;
        }

        return receivedAt;
    }
    /// <summary>A technician takes the downtime: Open → InProgress.</summary>
    public DowntimeError? StartWork(Guid technicianId, DateTimeOffset now)
    {
        RequireId(technicianId, nameof(technicianId));
        EnsureNotBefore(OpenedAt, now);

        if (Status != DowntimeStatus.Open)
        {
            return DowntimeError.NotOpen;
        }

        Status = DowntimeStatus.InProgress;
        TechnicianId = technicianId;
        StartedAt = now;
        RaiseStatusChanged(now); // NEW
        return null;
    }

    /// <summary>The technician who took it reports the machine running: InProgress → Resolved.</summary>
    public DowntimeError? Resolve(Guid technicianId, string? note, DateTimeOffset now)
    {
        RequireId(technicianId, nameof(technicianId));
        var trimmedNote = OptionalText(note, NoteMaxLength, nameof(note));

        if (Status != DowntimeStatus.InProgress)
        {
            return DowntimeError.NotInProgress;
        }

        if (technicianId != TechnicianId)
        {
            return DowntimeError.NotAssignedTechnician;
        }

        EnsureNotBefore(StartedAt!.Value, now);

        Status = DowntimeStatus.Resolved;
        ResolvedAt = now;
        ResolutionNote = trimmedNote;
        RaiseStatusChanged(now); // NEW
        return null;
    }

    /// <summary>
    /// Closes a downtime reported by mistake: Open → Cancelled. A reason is required.
    /// The reporter may cancel only their own; a supervisor may cancel any
    /// (<paramref name="canCancelAny"/>, decided by the caller from the user's role).
    /// </summary>
    public DowntimeError? Cancel(Guid userId, bool canCancelAny, string reason, DateTimeOffset now)
    {
        RequireId(userId, nameof(userId));
        var trimmedReason = Guard.Text(reason, NoteMaxLength, nameof(reason));
        EnsureNotBefore(OpenedAt, now);

        if (Status != DowntimeStatus.Open)
        {
            return DowntimeError.NotOpen;
        }

        if (userId != ReportedById && !canCancelAny)
        {
            return DowntimeError.NotAllowedToCancel;
        }

        Status = DowntimeStatus.Cancelled;
        CancelledById = userId;
        CancelledAt = now;
        CancellationReason = trimmedReason;
        RaiseStatusChanged(now); // NEW
        return null;
    }

    // NEW: called at the end of every successful change, so Status is already the new one.
    // Called at the end of every successful change, so Status is already the new one.
    private void RaiseStatusChanged(DateTimeOffset now) =>
        Raise(new DowntimeStatusChanged(Id, FactoryId, LineId, MachineId, ReportedById, Reason, Status, now));

    private static void RequireId(Guid id, string paramName)
    {
        if (id == Guid.Empty)
        {
            throw new ArgumentException("Id cannot be empty.", paramName);
        }
    }

    private static string? OptionalText(string? value, int maxLength, string paramName) =>
        string.IsNullOrWhiteSpace(value) ? null : Guard.Text(value, maxLength, paramName);

    private static void EnsureUtc(DateTimeOffset value)
    {
        if (value.Offset != TimeSpan.Zero)
        {
            throw new ArgumentException("Timestamps must be in UTC.", nameof(value));
        }
    }

    // The clock is injected; a time before an earlier step means a bug, not a user mistake.
    private static void EnsureNotBefore(DateTimeOffset earlier, DateTimeOffset now)
    {
        EnsureUtc(now);
        if (now < earlier)
        {
            throw new ArgumentException("Time cannot go backwards.", nameof(now));
        }
    }
}