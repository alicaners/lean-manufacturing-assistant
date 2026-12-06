using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;

namespace LeanAssistant.Infrastructure.Idempotency;

public enum IdempotencyOutcome
{
    /// <summary>First time: do the work, then store the answer.</summary>
    Started,

    /// <summary>Seen and answered before: send the stored answer.</summary>
    Replay,

    /// <summary>The first request with this key is still running.</summary>
    InProgress,

    /// <summary>The key was used for a different request.</summary>
    Mismatch
}

public sealed record IdempotencyBegin(IdempotencyOutcome Outcome, IdempotencyRecord? Record);

/// <summary>
/// Remembers requests sent with an Idempotency-Key. Uses a DbContext of its own, so its saves
/// never mix with the changes of the request it guards.
/// </summary>
public sealed class IdempotencyStore(IServiceScopeFactory scopeFactory, TimeProvider timeProvider)
{
    internal const string UniqueKeyIndex = "IX_IdempotencyRecords_UserId_Key";

    /// <summary>An attempt that has not finished after this long is taken as lost (e.g. the server stopped).</summary>
    public static readonly TimeSpan AbandonedAfter = TimeSpan.FromSeconds(30);

    public async Task<IdempotencyBegin> BeginAsync(
        Guid userId, string key, string fingerprint, CancellationToken cancellationToken)
    {
        await using var scope = scopeFactory.CreateAsyncScope();
        var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var now = timeProvider.GetUtcNow();

        var existing = await dbContext.Set<IdempotencyRecord>()
            .SingleOrDefaultAsync(record => record.UserId == userId && record.Key == key, cancellationToken);

        if (existing is null)
        {
            var record = new IdempotencyRecord(userId, key, fingerprint, now);
            dbContext.Add(record);

            try
            {
                await dbContext.SaveChangesAsync(cancellationToken);
                return new IdempotencyBegin(IdempotencyOutcome.Started, record);
            }
            catch (DbUpdateException exception) when (exception.InnerException is PostgresException
            {
                SqlState: PostgresErrorCodes.UniqueViolation,
                ConstraintName: UniqueKeyIndex
            })
            {
                // Another request with the same key got in a moment earlier.
                return new IdempotencyBegin(IdempotencyOutcome.InProgress, null);
            }
        }

        if (existing.Fingerprint != fingerprint)
        {
            return new IdempotencyBegin(IdempotencyOutcome.Mismatch, existing);
        }

        if (existing.IsCompleted)
        {
            return new IdempotencyBegin(IdempotencyOutcome.Replay, existing);
        }

        if (now - existing.StartedAt < AbandonedAfter)
        {
            return new IdempotencyBegin(IdempotencyOutcome.InProgress, existing);
        }

        // The earlier attempt never finished: let this one try again.
        existing.Restart(now);
        await dbContext.SaveChangesAsync(cancellationToken);
        return new IdempotencyBegin(IdempotencyOutcome.Started, existing);
    }

    public async Task CompleteAsync(
        Guid recordId, int statusCode, string? contentType, string? responseBody, CancellationToken cancellationToken)
    {
        await using var scope = scopeFactory.CreateAsyncScope();
        var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();

        var record = await dbContext.Set<IdempotencyRecord>()
            .SingleAsync(found => found.Id == recordId, cancellationToken);
        record.Complete(statusCode, contentType, responseBody, timeProvider.GetUtcNow());
        await dbContext.SaveChangesAsync(cancellationToken);
    }

    /// <summary>The request failed on the server; forget the key, so the app can simply try again.</summary>
    public async Task AbandonAsync(Guid recordId, CancellationToken cancellationToken)
    {
        await using var scope = scopeFactory.CreateAsyncScope();
        var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();

        await dbContext.Set<IdempotencyRecord>()
            .Where(record => record.Id == recordId)
            .ExecuteDeleteAsync(cancellationToken);
    }
}