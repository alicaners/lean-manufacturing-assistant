using LeanAssistant.Infrastructure.Idempotency;
using LeanAssistant.Infrastructure.Outbox;
using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Infrastructure.Maintenance;

/// <summary>
/// Hourly clean-up of technical tables that would otherwise only grow: idempotency keys older
/// than a day, and outbox messages handled more than a week ago. Messages that could never be
/// handled are kept, so someone can look into them.
/// </summary>
public sealed class StorageCleanupJob(
    AppDbContext dbContext,
    TimeProvider timeProvider,
    ILogger<StorageCleanupJob> logger)
{
    public const string RecurringJobId = "storage-cleanup";

    /// <summary>The app sends a request again within minutes, so a day is plenty.</summary>
    public static readonly TimeSpan IdempotencyKeysKeptFor = TimeSpan.FromHours(24);

    /// <summary>Long enough to answer "was that notification sent?" for the past days.</summary>
    public static readonly TimeSpan ProcessedOutboxKeptFor = TimeSpan.FromDays(7);

    public async Task RunAsync(CancellationToken cancellationToken)
    {
        var now = timeProvider.GetUtcNow();
        var oldestKey = now - IdempotencyKeysKeptFor;
        var oldestMessage = now - ProcessedOutboxKeptFor;

        var keys = await dbContext.Set<IdempotencyRecord>()
            .Where(record => record.CreatedAt < oldestKey)
            .ExecuteDeleteAsync(cancellationToken);

        // ProcessedAt is empty for messages never handled, so they never match.
        var messages = await dbContext.Set<OutboxMessage>()
            .Where(message => message.ProcessedAt < oldestMessage)
            .ExecuteDeleteAsync(cancellationToken);

        if (keys + messages > 0)
        {
            logger.LogInformation(
                "Clean-up removed {Keys} idempotency key(s) and {Messages} outbox message(s)", keys, messages);
        }
    }
}