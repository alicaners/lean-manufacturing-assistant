namespace LeanAssistant.Domain.SharedKernel;

/// <summary>
/// Base class for all entities: identity, audit timestamps,
/// soft delete and optimistic concurrency.
/// </summary>
public abstract class Entity
{
    public Guid Id { get; protected init; } = Guid.CreateVersion7();

    public DateTimeOffset CreatedAt { get; private set; }
    public DateTimeOffset UpdatedAt { get; private set; }

    public bool IsDeleted { get; private set; }
    public DateTimeOffset? DeletedAt { get; private set; }

    /// <summary>
    /// Concurrency token. Managed by the database; never set in code.
    /// </summary>
    public uint Version { get; private set; }
    
    private readonly List<IDomainEvent> _domainEvents = [];

    /// <summary>
    /// Events raised since the entity was last saved. On save they are written
    /// to the outbox in the same transaction, then cleared.
    /// </summary>
    public IReadOnlyCollection<IDomainEvent> DomainEvents => _domainEvents;

    public void ClearDomainEvents() => _domainEvents.Clear();

    /// <summary>Records that something happened; called by the entity's own methods.</summary>
    protected void Raise(IDomainEvent domainEvent) => _domainEvents.Add(domainEvent);

    public void MarkCreated(DateTimeOffset now)
    {
        EnsureUtc(now);
        CreatedAt = now;
        UpdatedAt = now;
    }

    public void MarkUpdated(DateTimeOffset now)
    {
        EnsureUtc(now);
        UpdatedAt = now;
    }

    public void MarkDeleted(DateTimeOffset now)
    {
        EnsureUtc(now);
        if (IsDeleted)
        {
            return;
        }

        IsDeleted = true;
        DeletedAt = now;
        UpdatedAt = now;
    }

    private static void EnsureUtc(DateTimeOffset value)
    {
        if (value.Offset != TimeSpan.Zero)
        {
            throw new ArgumentException("Timestamps must be in UTC.", nameof(value));
        }
    }
}