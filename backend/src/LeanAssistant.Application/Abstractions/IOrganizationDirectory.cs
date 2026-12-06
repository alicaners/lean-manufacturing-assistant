namespace LeanAssistant.Application.Abstractions;

/// <summary>
/// What other modules may ask about the organization tree without reading its tables.
/// Implemented by the Organization module.
/// </summary>
public interface IOrganizationDirectory
{
    /// <summary>
    /// True when the plant exists and, if a line is given, the line belongs to that plant.
    /// Answered within the caller's own plant scope.
    /// </summary>
    Task<bool> IsValidScopeAsync(Guid factoryId, Guid? lineId, CancellationToken cancellationToken);

    /// <summary>
    /// The plant and line of a machine, or null when there is no such machine
    /// in the caller's plant. Answered within the caller's own plant scope.
    /// </summary>
    Task<MachineLocation?> FindMachineAsync(Guid machineId, CancellationToken cancellationToken);

    /// <summary>The plant's escalation time in minutes, or null when there is no such plant.</summary>
    Task<int?> FindEscalationMinutesAsync(Guid factoryId, CancellationToken cancellationToken);
}

/// <summary>Where a machine stands in the organization tree.</summary>
public sealed record MachineLocation(Guid FactoryId, Guid LineId);