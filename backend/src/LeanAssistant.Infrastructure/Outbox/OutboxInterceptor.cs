using LeanAssistant.Domain.SharedKernel;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace LeanAssistant.Infrastructure.Outbox;

/// <summary>
/// Writes the domain events of every saved entity to the outbox, in the same transaction:
/// <list type="bullet">
/// <item>before the save: turns the events into <see cref="OutboxMessage"/> rows,</item>
/// <item>after a successful save: clears the events, so they are not written twice,</item>
/// <item>after a failed save: takes the rows back, so a change that did not happen announces nothing.</item>
/// </list>
/// Keeps no state between saves, so one instance serves every DbContext.
/// </summary>
public sealed class OutboxInterceptor : SaveChangesInterceptor
{
    public override InterceptionResult<int> SavingChanges(
        DbContextEventData eventData, InterceptionResult<int> result)
    {
        AddOutboxMessages(eventData.Context);
        return base.SavingChanges(eventData, result);
    }

    public override ValueTask<InterceptionResult<int>> SavingChangesAsync(
        DbContextEventData eventData, InterceptionResult<int> result, CancellationToken cancellationToken = default)
    {
        AddOutboxMessages(eventData.Context);
        return base.SavingChangesAsync(eventData, result, cancellationToken);
    }

    public override int SavedChanges(SaveChangesCompletedEventData eventData, int result)
    {
        ClearDomainEvents(eventData.Context);
        return base.SavedChanges(eventData, result);
    }

    public override ValueTask<int> SavedChangesAsync(
        SaveChangesCompletedEventData eventData, int result, CancellationToken cancellationToken = default)
    {
        ClearDomainEvents(eventData.Context);
        return base.SavedChangesAsync(eventData, result, cancellationToken);
    }

    public override void SaveChangesFailed(DbContextErrorEventData eventData)
    {
        DropUnsavedMessages(eventData.Context);
        base.SaveChangesFailed(eventData);
    }

    public override Task SaveChangesFailedAsync(
        DbContextErrorEventData eventData, CancellationToken cancellationToken = default)
    {
        DropUnsavedMessages(eventData.Context);
        return base.SaveChangesFailedAsync(eventData, cancellationToken);
    }

    private static void AddOutboxMessages(DbContext? context)
    {
        if (context is null)
        {
            return;
        }

        // Collected first and added at the end: adding rows to the context
        // while looping over its tracked entries would change the list being read.
        var messages = context.ChangeTracker.Entries<Entity>()
            .SelectMany(entry => entry.Entity.DomainEvents)
            .Select(OutboxSerializer.ToMessage)
            .ToList();

        context.Set<OutboxMessage>().AddRange(messages);
    }

    private static void ClearDomainEvents(DbContext? context)
    {
        if (context is null)
        {
            return;
        }

        foreach (var entry in context.ChangeTracker.Entries<Entity>())
        {
            entry.Entity.ClearDomainEvents();
        }
    }

    private static void DropUnsavedMessages(DbContext? context)
    {
        if (context is null)
        {
            return;
        }

        var unsaved = context.ChangeTracker.Entries<OutboxMessage>()
            .Where(entry => entry.State == EntityState.Added)
            .ToList();

        foreach (var entry in unsaved)
        {
            entry.State = EntityState.Detached;
        }
    }
}