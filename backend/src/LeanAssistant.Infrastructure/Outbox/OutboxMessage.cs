namespace LeanAssistant.Infrastructure.Outbox;

/// <summary>
/// A domain event waiting to be handled by the outbox worker. Written in the same transaction
/// as the change that raised it, so either both are saved or neither.
/// Not an <c>Entity</c>: it has no plant, is never soft-deleted and is not audited.
/// </summary>
public sealed class OutboxMessage
{
    public const int TypeMaxLength = 200;
    public const int LastErrorMaxLength = 2000;

    // Used by EF Core when it reads a message from the database.
    private OutboxMessage()
    {
    }

    public OutboxMessage(string type, string payload, DateTimeOffset occurredAt)
    {
        Type = type;
        Payload = payload;
        OccurredAt = occurredAt;
        NextAttemptAt = occurredAt;
    }

    public Guid Id { get; private set; } = Guid.CreateVersion7();

    /// <summary>The event's type name, e.g. "DowntimeStatusChanged"; says how to read <see cref="Payload"/>.</summary>
    public string Type { get; private set; } = null!;

    /// <summary>The event itself, as JSON.</summary>
    public string Payload { get; private set; } = null!;

    public DateTimeOffset OccurredAt { get; private set; }

    /// <summary>When the worker handled it; empty while it is still waiting.</summary>
    public DateTimeOffset? ProcessedAt { get; private set; }

    /// <summary>How many times handling it has failed.</summary>
    public int Attempts { get; private set; }

    /// <summary>The worker picks it up from this time on; pushed later after every failure.</summary>
    public DateTimeOffset NextAttemptAt { get; private set; }

    public string? LastError { get; private set; }
    
    public void MarkProcessed(DateTimeOffset now) => ProcessedAt = now;

    /// <summary>Counts the failure and moves the next try to <paramref name="retryAt"/>.</summary>
    public void MarkFailed(string error, DateTimeOffset retryAt)
    {
        Attempts++;
        LastError = error.Length <= LastErrorMaxLength ? error : error[..LastErrorMaxLength];
        NextAttemptAt = retryAt;
    }
}