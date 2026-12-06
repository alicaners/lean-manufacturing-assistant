using System.Text;
using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using LeanAssistant.Application.Abstractions;

namespace LeanAssistant.Infrastructure.Notifications;

/// <summary>Sends push notifications through Firebase Cloud Messaging with a service account.</summary>
public sealed class FirebasePushSender : IPushSender
{
    // Firebase accepts at most 500 tokens in one call.
    private const int MaxTokensPerCall = 500;

    private readonly FirebaseMessaging _messaging;

    public FirebasePushSender(string serviceAccountJson)
    {
        using var stream = new MemoryStream(Encoding.UTF8.GetBytes(serviceAccountJson));
        var credential = GoogleCredential.FromServiceAccountCredential(
            ServiceAccountCredential.FromServiceAccountData(stream));

        var app = FirebaseApp.Create(new AppOptions { Credential = credential }, "lean-assistant");
        _messaging = FirebaseMessaging.GetMessaging(app);
    }

    public async Task<IReadOnlyCollection<string>> SendAsync(
        IReadOnlyList<string> tokens, PushMessage message, CancellationToken cancellationToken)
    {
        var unknown = new List<string>();
        var failed = 0;

        foreach (var batch in tokens.Chunk(MaxTokensPerCall))
        {
            var response = await _messaging.SendEachForMulticastAsync(
                new MulticastMessage
                {
                    // Firebase is moving from registration tokens to installation IDs (FIDs), and
                    // Tokens accepts both during the migration. Which one the app sends is decided
                    // when the mobile app is connected to Firebase (stage 6); switch to Fids then.
#pragma warning disable CS0618 // Obsolete: see above
                    Tokens = batch,
#pragma warning restore CS0618
                    Notification = new Notification { Title = message.Title, Body = message.Body },
                    Data = message.Data,
                    // Shown at once even when the phone is idle: a stopped machine cannot wait.
                    Android = new AndroidConfig { Priority = Priority.High }
                },
                cancellationToken);

            for (var i = 0; i < batch.Length; i++)
            {
                var result = response.Responses[i];
                if (result.IsSuccess)
                {
                    continue;
                }

                if (result.Exception?.MessagingErrorCode == MessagingErrorCode.Unregistered)
                {
                    unknown.Add(batch[i]);
                }
                else
                {
                    failed++;
                }
            }
        }

        // E.g. Firebase is briefly unavailable: throwing makes the outbox worker try again later.
        if (failed > 0)
        {
            throw new InvalidOperationException(
                $"{failed} of {tokens.Count} push notification(s) could not be delivered.");
        }

        return unknown;
    }
}