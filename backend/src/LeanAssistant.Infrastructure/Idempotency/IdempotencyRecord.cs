namespace LeanAssistant.Infrastructure.Idempotency;

/// <summary>
/// A request a user sent with an Idempotency-Key, and the answer it got. When the same key
/// comes again, the stored answer is sent instead of doing the work twice.
/// Not an <c>Entity</c>: technical data, kept for a day, then deleted for good.
/// </summary>
public sealed class IdempotencyRecord
{
    public const int KeyMaxLength = 100;

    // Used by EF Core when it reads a record from the database.
    private IdempotencyRecord()
    {
    }

    public IdempotencyRecord(Guid userId, string key, string fingerprint, DateTimeOffset now)
    {
        UserId = userId;
        Key = key;
        Fingerprint = fingerprint;
        CreatedAt = now;
        StartedAt = now;
    }

    public Guid Id { get; private set; } = Guid.CreateVersion7();

    /// <summary>Keys belong to a user: two users may happen to send the same key.</summary>
    public Guid UserId { get; private set; }

    public string Key { get; private set; } = null!;

    /// <summary>A hash of the method, the address and the body: the same key must mean the same request.</summary>
    public string Fingerprint { get; private set; } = null!;

    /// <summary>When the key was first seen; the record is kept for a day from then.</summary>
    public DateTimeOffset CreatedAt { get; private set; }

    /// <summary>When the current attempt began; one that never finished is given up after a while.</summary>
    public DateTimeOffset StartedAt { get; private set; }

    public DateTimeOffset? CompletedAt { get; private set; }

    public int? StatusCode { get; private set; }

    public string? ContentType { get; private set; }

    /// <summary>The answer's body as JSON; empty for answers without one (e.g. 404).</summary>
    public string? ResponseBody { get; private set; }

    public bool IsCompleted => CompletedAt is not null;

    public void Restart(DateTimeOffset now) => StartedAt = now;

    public void Complete(int statusCode, string? contentType, string? responseBody, DateTimeOffset now)
    {
        StatusCode = statusCode;
        ContentType = contentType;
        ResponseBody = responseBody;
        CompletedAt = now;
    }
}