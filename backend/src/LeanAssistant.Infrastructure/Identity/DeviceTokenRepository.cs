using LeanAssistant.Application.Identity;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace LeanAssistant.Infrastructure.Identity;

public sealed class DeviceTokenRepository(AppDbContext dbContext) : IDeviceTokenRepository
{
    public Task<DeviceToken?> FindByTokenAsync(string token, CancellationToken cancellationToken) =>
        dbContext.Set<DeviceToken>()
            .SingleOrDefaultAsync(device => device.Token == token, cancellationToken);

    public void Add(DeviceToken device) => dbContext.Set<DeviceToken>().Add(device);

    // The audit interceptor turns this into a soft delete.
    public void Remove(DeviceToken device) => dbContext.Set<DeviceToken>().Remove(device);
}