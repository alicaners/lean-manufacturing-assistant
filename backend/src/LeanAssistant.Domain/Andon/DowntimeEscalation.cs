using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Domain.Andon;

/// <summary>
/// Record that a downtime was escalated to one level. At most one per downtime and level,
/// kept in its own table so that escalating never touches the downtime row a technician
/// may be taking at that very moment.
/// </summary>
public sealed class DowntimeEscalation : Entity, IFactoryScoped
{
    // Used by EF Core when it reads an escalation from the database.
    private DowntimeEscalation()
    {
    }

    private DowntimeEscalation(Downtime downtime, EscalationLevel level, DateTimeOffset now)
    {
        DowntimeId = downtime.Id;
        FactoryId = downtime.FactoryId;
        LineId = downtime.LineId;
        Level = level;
        EscalatedAt = now;
    }

    public Guid DowntimeId { get; private set; }

    public Guid FactoryId { get; private set; }

    public Guid LineId { get; private set; }

    public EscalationLevel Level { get; private set; }

    public DateTimeOffset EscalatedAt { get; private set; }

    Guid? IFactoryScoped.FactoryId => FactoryId;

    /// <summary>Only a downtime still waiting for a technician can be escalated.</summary>
    public static DowntimeEscalation Record(Downtime downtime, EscalationLevel level, DateTimeOffset now)
    {
        ArgumentNullException.ThrowIfNull(downtime);

        if (downtime.Status != DowntimeStatus.Open)
        {
            throw new InvalidOperationException("Only an open downtime can be escalated.");
        }

        if (!Enum.IsDefined(level))
        {
            throw new ArgumentOutOfRangeException(nameof(level), level, "Unknown escalation level.");
        }

        var escalation = new DowntimeEscalation(downtime, level, now);
        escalation.Raise(new DowntimeEscalated(
            downtime.Id, downtime.FactoryId, downtime.LineId, downtime.MachineId,
            downtime.Reason, level, downtime.OpenedAt, now));

        return escalation;
    }
}