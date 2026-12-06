namespace LeanAssistant.Domain.SharedKernel;

/// <summary>
/// The kind of downtime a maintenance technician is called for. Shared, because Identity
/// keeps it on the user and Andon matches it with a downtime's reason, without either
/// module depending on the other.
/// </summary>
public enum MaintenanceSpecialty
{
    Mechanical,
    Electrical,
    Material,
    Quality
}