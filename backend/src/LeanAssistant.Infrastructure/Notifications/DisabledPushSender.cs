using LeanAssistant.Application.Abstractions;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Infrastructure.Notifications;

/// <summary>Used when no Firebase service account is configured (e.g. on a developer machine): sends nothing.</summary>
public sealed class DisabledPushSender(ILogger<DisabledPushSender> logger) : IPushSender
{
    public Task<IReadOnlyCollection<string>> SendAsync(
        IReadOnlyList<string> tokens, PushMessage message, CancellationToken cancellationToken)
    {
        logger.LogDebug(
            "Push notifications are not configured; \"{Title}\" was not sent to {Count} device(s)",
            message.Title, tokens.Count);

        return Task.FromResult<IReadOnlyCollection<string>>([]);
    }
}