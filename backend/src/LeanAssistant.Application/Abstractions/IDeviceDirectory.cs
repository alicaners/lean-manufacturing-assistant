using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Application.Abstractions;

/// <summary>
/// Which phones to notify, asked by other modules without reading the Identity tables.
/// Only active users count. Implemented by the Identity module.
/// </summary>
public interface IDeviceDirectory
{
    /// <summary>Phones of the plant's technicians who handle this kind of downtime, or every kind.</summary>
    Task<IReadOnlyList<string>> TechnicianDevicesAsync(
        Guid factoryId, MaintenanceSpecialty specialty, CancellationToken cancellationToken);

    /// <summary>Phones of one user.</summary>
    Task<IReadOnlyList<string>> UserDevicesAsync(Guid userId, CancellationToken cancellationToken);

    /// <summary>Forgets tokens Firebase no longer knows.</summary>
    Task RemoveAsync(IReadOnlyCollection<string> tokens, CancellationToken cancellationToken);
}