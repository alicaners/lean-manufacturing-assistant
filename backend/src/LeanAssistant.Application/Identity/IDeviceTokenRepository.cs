using LeanAssistant.Domain.Identity;

namespace LeanAssistant.Application.Identity;

public interface IDeviceTokenRepository
{
    /// <summary>The active registration of a phone, whoever it belongs to.</summary>
    Task<DeviceToken?> FindByTokenAsync(string token, CancellationToken cancellationToken);

    void Add(DeviceToken device);

    void Remove(DeviceToken device);
}