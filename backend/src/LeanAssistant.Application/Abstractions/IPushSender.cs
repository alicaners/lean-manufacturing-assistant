namespace LeanAssistant.Application.Abstractions;

/// <summary>Sends push notifications to phones (Firebase Cloud Messaging in production).</summary>
public interface IPushSender
{
    /// <summary>
    /// Sends the message to every token. Returns the tokens Firebase no longer knows (app removed,
    /// data cleared), so they can be deleted. Throws when delivery failed for a reason worth retrying.
    /// </summary>
    Task<IReadOnlyCollection<string>> SendAsync(
        IReadOnlyList<string> tokens, PushMessage message, CancellationToken cancellationToken);
}

/// <summary>
/// The notification the phone shows, plus data for the app: which screen to open.
/// Title and body are in Turkish, like the rest of the user interface.
/// </summary>
public sealed record PushMessage(string Title, string Body, IReadOnlyDictionary<string, string> Data);