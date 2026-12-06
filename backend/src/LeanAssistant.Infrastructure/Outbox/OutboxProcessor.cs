using System.Reflection;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.SharedKernel;
using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Infrastructure.Outbox;

/// <summary>
/// Background worker: every second, hands the waiting outbox messages to their
/// <see cref="IDomainEventHandler{TEvent}"/>s. A failed message is tried again later,
/// waiting twice as long after every failure (2 s, 4 s, 8 s … at most 5 min), up to 10 times.
/// </summary>
public sealed class OutboxProcessor(
    IServiceScopeFactory scopeFactory,
    TimeProvider timeProvider,
    ILogger<OutboxProcessor> logger) : BackgroundService
{
    public const int BatchSize = 20;
    public const int MaxAttempts = 10;

    private static readonly TimeSpan PollInterval = TimeSpan.FromSeconds(1);
    private static readonly TimeSpan MaxRetryDelay = TimeSpan.FromMinutes(5);

    private static readonly MethodInfo DispatchTypedMethod =
        typeof(OutboxProcessor).GetMethod(nameof(DispatchTypedAsync), BindingFlags.NonPublic | BindingFlags.Static)!;

    /// <summary>How long to wait before the next try, after the given number of failures.</summary>
    public static TimeSpan RetryDelay(int failedAttempts) =>
        TimeSpan.FromSeconds(Math.Min(Math.Pow(2, failedAttempts), MaxRetryDelay.TotalSeconds));

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(PollInterval, timeProvider);

        do
        {
            try
            {
                // A full batch means more may be waiting: keep going without waiting for the timer.
                while (await ProcessBatchAsync(stoppingToken) == BatchSize)
                {
                }
            }
            catch (Exception exception) when (exception is not OperationCanceledException)
            {
                // E.g. the database is unreachable. Nothing is lost: the messages stay in the table.
                logger.LogError(exception, "Outbox batch failed; trying again in a moment");
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }

    private async Task<int> ProcessBatchAsync(CancellationToken cancellationToken)
    {
        await using var scope = scopeFactory.CreateAsyncScope();
        var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var now = timeProvider.GetUtcNow();

        // FOR UPDATE SKIP LOCKED: when several API copies run, each locks different messages
        // and none waits for another. The locks hold until the commit below.
        await using var transaction = await dbContext.Database.BeginTransactionAsync(cancellationToken);

        var messages = await dbContext.Set<OutboxMessage>()
            .FromSql($"""
                SELECT * FROM "OutboxMessages"
                WHERE "ProcessedAt" IS NULL
                  AND "NextAttemptAt" <= {now}
                  AND "Attempts" < {MaxAttempts}
                ORDER BY "OccurredAt", "Id"
                LIMIT {BatchSize}
                FOR UPDATE SKIP LOCKED
                """)
            .ToListAsync(cancellationToken);

        foreach (var message in messages)
        {
            await ProcessAsync(scope.ServiceProvider, message, cancellationToken);
        }

        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return messages.Count;
    }

    private async Task ProcessAsync(IServiceProvider services, OutboxMessage message, CancellationToken cancellationToken)
    {
        try
        {
            var domainEvent = OutboxSerializer.Deserialize(message);
            await DispatchAsync(services, domainEvent, cancellationToken);
            message.MarkProcessed(timeProvider.GetUtcNow());
        }
        catch (Exception exception) when (exception is not OperationCanceledException)
        {
            var retryAt = timeProvider.GetUtcNow() + RetryDelay(message.Attempts + 1);
            message.MarkFailed(exception.Message, retryAt);

            if (message.Attempts >= MaxAttempts)
            {
                logger.LogError(
                    exception,
                    "Outbox message {MessageId} ({Type}) failed {Attempts} times and will not be tried again",
                    message.Id, message.Type, message.Attempts);
            }
            else
            {
                logger.LogWarning(
                    exception,
                    "Outbox message {MessageId} ({Type}) failed; attempt {Attempts}, next try at {RetryAt}",
                    message.Id, message.Type, message.Attempts, retryAt);
            }
        }
    }

    // The event's type is known only at run time, so the generic method is picked by reflection.
    private static Task DispatchAsync(IServiceProvider services, IDomainEvent domainEvent, CancellationToken cancellationToken) =>
        (Task)DispatchTypedMethod
            .MakeGenericMethod(domainEvent.GetType())
            .Invoke(null, [services, domainEvent, cancellationToken])!;

    private static async Task DispatchTypedAsync<TEvent>(
        IServiceProvider services, TEvent domainEvent, CancellationToken cancellationToken)
        where TEvent : IDomainEvent
    {
        foreach (var handler in services.GetServices<IDomainEventHandler<TEvent>>())
        {
            await handler.HandleAsync(domainEvent, cancellationToken);
        }
    }
}