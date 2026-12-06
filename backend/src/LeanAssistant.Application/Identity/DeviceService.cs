using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Identity;

namespace LeanAssistant.Application.Identity;

/// <summary>Registers the signed-in user's phones for push notifications.</summary>
public sealed class DeviceService(
    IDeviceTokenRepository devices,
    IUnitOfWork unitOfWork,
    ICurrentUser currentUser,
    TimeProvider timeProvider)
{
    private Guid CurrentUserId =>
        currentUser.UserId ?? throw new InvalidOperationException("Device endpoints require a signed-in user.");

    /// <summary>
    /// Safe to call on every app start: a known token is updated, not added again.
    /// A token registered by someone else moves to the caller, who is the one signed in on that phone now.
    /// </summary>
    public async Task RegisterAsync(RegisterDeviceRequest request, CancellationToken cancellationToken)
    {
        var token = request.Token.Trim();
        var now = timeProvider.GetUtcNow();

        var existing = await devices.FindByTokenAsync(token, cancellationToken);
        if (existing is null)
        {
            devices.Add(DeviceToken.Register(CurrentUserId, token, now));
        }
        else
        {
            existing.RegisterTo(CurrentUserId, now);
        }

        await unitOfWork.SaveChangesAsync(cancellationToken);
    }

    /// <summary>
    /// Stops pushes to the phone. Unknown tokens and tokens of other users are ignored,
    /// so the answer never reveals whose phone a token is.
    /// </summary>
    public async Task UnregisterAsync(string token, CancellationToken cancellationToken)
    {
        var existing = await devices.FindByTokenAsync(token.Trim(), cancellationToken);
        if (existing is null || existing.UserId != CurrentUserId)
        {
            return;
        }

        devices.Remove(existing);
        await unitOfWork.SaveChangesAsync(cancellationToken);
    }
}