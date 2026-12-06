using System.Collections.Concurrent;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;

namespace LeanAssistant.IntegrationTests.Andon;

/// <summary>A push sender for tests: remembers what would have been sent, and can play Firebase forgetting a token.</summary>
public sealed class RecordingPushSender : IPushSender
{
    private readonly ConcurrentQueue<(string[] Tokens, PushMessage Message)> _sent = new();
    private readonly ConcurrentDictionary<string, bool> _forgotten = new();

    /// <summary>Firebase will answer "Unregistered" for this token, as after the app was removed.</summary>
    public void Forget(string token) => _forgotten[token] = true;

    public Task<IReadOnlyCollection<string>> SendAsync(
        IReadOnlyList<string> tokens, PushMessage message, CancellationToken cancellationToken)
    {
        _sent.Enqueue((tokens.ToArray(), message));

        IReadOnlyCollection<string> unknown = tokens.Where(_forgotten.ContainsKey).ToArray();
        return Task.FromResult(unknown);
    }

    /// <summary>Every token a push about this downtime change was sent to.</summary>
    public string[] TokensFor(Guid downtimeId, DowntimeStatus status) =>
        _sent
            .Where(sent => sent.Message.Data["downtimeId"] == downtimeId.ToString()
                && sent.Message.Data["status"] == status.ToString()
                && !sent.Message.Data.ContainsKey("escalation"))
            .SelectMany(sent => sent.Tokens)
            .ToArray();


    /// <summary>Every token an escalation push about this downtime was sent to.</summary>
    public string[] EscalationTokensFor(Guid downtimeId, EscalationLevel level) =>
        _sent
            .Where(sent => sent.Message.Data["downtimeId"] == downtimeId.ToString()
                && sent.Message.Data.TryGetValue("escalation", out var sentLevel)
                && sentLevel == level.ToString())
            .SelectMany(sent => sent.Tokens)
            .ToArray();
}