using Hangfire;
using Hangfire.Storage;
using LeanAssistant.Infrastructure.Idempotency;
using LeanAssistant.Infrastructure.Maintenance;
using LeanAssistant.Infrastructure.Outbox;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace LeanAssistant.IntegrationTests;

[Collection(ApiCollection.Name)]
public sealed class StorageCleanupTests(ApiFactory factory)
{
    [Fact]
    public async Task Old_idempotency_keys_and_old_handled_outbox_messages_are_deleted()
    {
        var now = DateTimeOffset.UtcNow;
        var oldKey = NewKey(now.AddHours(-25));
        var recentKey = NewKey(now.AddHours(-1));
        var oldMessage = HandledMessage(now.AddDays(-8));
        var recentMessage = HandledMessage(now.AddDays(-1));

        await using (var dbContext = factory.CreateDbContext())
        {
            dbContext.AddRange(oldKey, recentKey);
            dbContext.AddRange(oldMessage, recentMessage);
            await dbContext.SaveChangesAsync();
        }

        await using (var scope = factory.Services.CreateAsyncScope())
        {
            await scope.ServiceProvider.GetRequiredService<StorageCleanupJob>().RunAsync(CancellationToken.None);
        }

        await using var check = factory.CreateDbContext();
        var keyIds = await check.Set<IdempotencyRecord>().Select(record => record.Id).ToListAsync();
        var messageIds = await check.Set<OutboxMessage>().Select(message => message.Id).ToListAsync();

        Assert.DoesNotContain(oldKey.Id, keyIds);
        Assert.Contains(recentKey.Id, keyIds);
        Assert.DoesNotContain(oldMessage.Id, messageIds);
        Assert.Contains(recentMessage.Id, messageIds);
    }

    [Fact]
    public void Clean_up_is_scheduled_every_hour()
    {
        using var connection = factory.Services.GetRequiredService<JobStorage>().GetConnection();

        var job = Assert.Single(
            connection.GetRecurringJobs(),
            recurring => recurring.Id == StorageCleanupJob.RecurringJobId);
        Assert.Equal(Cron.Hourly(), job.Cron);
    }

    private static IdempotencyRecord NewKey(DateTimeOffset createdAt) =>
        new(Guid.CreateVersion7(), $"cleanup-test-{Guid.NewGuid()}", new string('a', 64), createdAt);

    // Already handled, so the outbox worker leaves it alone.
    private static OutboxMessage HandledMessage(DateTimeOffset at)
    {
        var message = new OutboxMessage("CleanupTest", "{}", at);
        message.MarkProcessed(at);
        return message;
    }
}