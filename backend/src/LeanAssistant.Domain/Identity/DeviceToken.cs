using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Domain.Identity;

/// <summary>
/// A phone of a user that can receive push notifications: the token Firebase gave the app there.
/// A token belongs to one user at a time; when someone else signs in on the same phone, it moves to them.
/// </summary>
public sealed class DeviceToken : Entity
{
    public const int TokenMaxLength = 512;

    // Used by EF Core when it reads a token from the database.
    private DeviceToken()
    {
    }

    private DeviceToken(Guid userId, string token, DateTimeOffset now)
    {
        UserId = userId;
        Token = token;
        LastRegisteredAt = now;
    }

    public Guid UserId { get; private set; }

    public string Token { get; private set; } = null!;

    /// <summary>When the app last registered it; tokens unseen for long can be cleaned up later.</summary>
    public DateTimeOffset LastRegisteredAt { get; private set; }

    public static DeviceToken Register(Guid userId, string token, DateTimeOffset now)
    {
        if (userId == Guid.Empty)
        {
            throw new ArgumentException("User id cannot be empty.", nameof(userId));
        }

        return new DeviceToken(userId, Guard.Text(token, TokenMaxLength, nameof(token)), now);
    }

    /// <summary>The same phone registered again, by the same user or by someone who signed in after them.</summary>
    public void RegisterTo(Guid userId, DateTimeOffset now)
    {
        if (userId == Guid.Empty)
        {
            throw new ArgumentException("User id cannot be empty.", nameof(userId));
        }

        UserId = userId;
        LastRegisteredAt = now;
    }
}