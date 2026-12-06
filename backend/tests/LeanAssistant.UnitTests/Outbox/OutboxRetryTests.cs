using LeanAssistant.Infrastructure.Outbox;

namespace LeanAssistant.UnitTests.Outbox;

public class OutboxRetryTests
{
    [Theory]
    [InlineData(1, 2)]
    [InlineData(2, 4)]
    [InlineData(5, 32)]
    [InlineData(9, 300)] // 2^9 = 512 s, capped at 5 minutes
    public void Wait_doubles_after_every_failure_up_to_five_minutes(int failedAttempts, int expectedSeconds) =>
        Assert.Equal(TimeSpan.FromSeconds(expectedSeconds), OutboxProcessor.RetryDelay(failedAttempts));
}