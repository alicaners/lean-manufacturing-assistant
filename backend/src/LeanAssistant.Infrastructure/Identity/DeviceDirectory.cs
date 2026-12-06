using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Domain.SharedKernel;
using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace LeanAssistant.Infrastructure.Identity;

/// <summary>
/// Answers "which phones?" from the Users and DeviceTokens tables. Runs in the outbox worker,
/// where no user is signed in, so every query names the plant itself.
/// </summary>
public sealed class DeviceDirectory(AppDbContext dbContext) : IDeviceDirectory
{
    public async Task<IReadOnlyList<string>> TechnicianDevicesAsync(
        Guid factoryId, MaintenanceSpecialty specialty, CancellationToken cancellationToken) =>
        await (
            from device in dbContext.Set<DeviceToken>()
            join user in dbContext.Set<User>() on device.UserId equals user.Id
            where user.FactoryId == factoryId
                && user.Role == Role.Technician
                && user.IsActive
                && (user.Specialty == null || user.Specialty == specialty)
            select device.Token)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<string>> UserDevicesAsync(Guid userId, CancellationToken cancellationToken) =>
        await (
            from device in dbContext.Set<DeviceToken>()
            join user in dbContext.Set<User>() on device.UserId equals user.Id
            where user.Id == userId && user.IsActive
            select device.Token)
            .ToListAsync(cancellationToken);

    
    public async Task<IReadOnlyList<string>> SupervisorDevicesAsync(
        Guid factoryId, Guid lineId, CancellationToken cancellationToken) =>
        await (
            from device in dbContext.Set<DeviceToken>()
            join user in dbContext.Set<User>() on device.UserId equals user.Id
            where user.FactoryId == factoryId
                && user.Role == Role.Supervisor
                && user.IsActive
                && (user.LineId == null || user.LineId == lineId)
            select device.Token)
            .ToListAsync(cancellationToken);

    public async Task<IReadOnlyList<string>> ManagerDevicesAsync(
        Guid factoryId, CancellationToken cancellationToken) =>
        await (
            from device in dbContext.Set<DeviceToken>()
            join user in dbContext.Set<User>() on device.UserId equals user.Id
            where user.FactoryId == factoryId && user.Role == Role.Manager && user.IsActive
            select device.Token)
            .ToListAsync(cancellationToken);        

    public async Task RemoveAsync(IReadOnlyCollection<string> tokens, CancellationToken cancellationToken)
    {
        var devices = await dbContext.Set<DeviceToken>()
            .Where(device => tokens.Contains(device.Token))
            .ToListAsync(cancellationToken);

        // The audit interceptor turns this into a soft delete.
        dbContext.Set<DeviceToken>().RemoveRange(devices);
        await dbContext.SaveChangesAsync(cancellationToken);
    }
}