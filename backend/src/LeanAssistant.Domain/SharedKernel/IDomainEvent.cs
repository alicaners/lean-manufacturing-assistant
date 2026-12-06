namespace LeanAssistant.Domain.SharedKernel;

/// <summary>
/// Something that happened in the domain and that other parts of the system may react to
/// (e.g. notify the screens of a line). Raised by an entity, written to the outbox
/// in the same transaction as the change, and handled afterwards by a background worker.
/// </summary>
public interface IDomainEvent
{
    /// <summary>When it happened, in UTC.</summary>
    DateTimeOffset OccurredAt { get; }
}