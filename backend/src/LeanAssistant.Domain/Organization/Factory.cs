using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Domain.Organization;

/// <summary>A plant (fabrika): the top of the organization tree.</summary>
public sealed class Factory : Entity, IFactoryRoot, IAudited
{
    public const int NameMaxLength = 128;
    public const int CodeMaxLength = 16;

    /// <summary>Minutes an open downtime may wait before a supervisor is notified (docs/business-rules.md, 3.2).</summary>
    public const int DefaultEscalationMinutes = 10;
    public const int MinEscalationMinutes = 1;
    public const int MaxEscalationMinutes = 120;

    // Used by EF Core when it reads a plant from the database.
    private Factory()
    {
    }

    private Factory(string name, string code)
    {
        Name = name;
        Code = code;
    }

    public string Name { get; private set; } = null!;

    /// <summary>Short code shown on screens and labels, e.g. "IZM-1". Always upper case.</summary>
    public string Code { get; private set; } = null!;

    /// <summary>
    /// An open downtime not taken within this many minutes is escalated to the supervisor,
    /// and to the manager after twice as long.
    /// </summary>
    public int EscalationMinutes { get; private set; } = DefaultEscalationMinutes;

    public static Factory Create(string name, string code) =>
        new(Guard.Text(name, NameMaxLength, nameof(name)), NormalizeCode(code));

    public void Rename(string name) => Name = Guard.Text(name, NameMaxLength, nameof(name));


    public void ChangeEscalationTime(int minutes)
    {
        if (minutes is < MinEscalationMinutes or > MaxEscalationMinutes)
        {
            throw new ArgumentOutOfRangeException(
                nameof(minutes), minutes,
                $"Escalation time must be between {MinEscalationMinutes} and {MaxEscalationMinutes} minutes.");
        }

        EscalationMinutes = minutes;
    }

    /// <summary>" izm-1 " and "IZM-1" are the same plant code.</summary>
    public static string NormalizeCode(string code) =>
        Guard.Text(code, CodeMaxLength, nameof(code)).ToUpperInvariant();
}