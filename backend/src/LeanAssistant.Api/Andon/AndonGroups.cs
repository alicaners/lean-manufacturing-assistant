namespace LeanAssistant.Api.Andon;

/// <summary>
/// The SignalR groups of the Andon hub. Every user is in exactly one of them,
/// so a message sent to several groups still reaches each user once.
/// </summary>
public static class AndonGroups
{
    /// <summary>Users assigned to a line: operators and line supervisors.</summary>
    public static string Line(Guid lineId) => $"line:{lineId}";

    /// <summary>The plant's maintenance technicians; they work across the plant.</summary>
    public static string Technicians(Guid factoryId) => $"factory:{factoryId}:technicians";

    /// <summary>Users of the plant without a line: managers and plant-wide supervisors.</summary>
    public static string PlantWide(Guid factoryId) => $"factory:{factoryId}:plant-wide";
}