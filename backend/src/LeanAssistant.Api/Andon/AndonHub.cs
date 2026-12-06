using System.Security.Claims;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Infrastructure.Identity;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace LeanAssistant.Api.Andon;

/// <summary>
/// Real-time Andon updates. On connecting, a user joins the one group that matches
/// their role, plant and line (see <see cref="AndonGroups"/>). The hub only sends;
/// every change still goes through the REST API.
/// </summary>
[Authorize]
public sealed class AndonHub : Hub<IAndonClient>
{
    public const string Route = "/hubs/andon";

    public override async Task OnConnectedAsync()
    {
        if (GroupFor(Context.User) is { } group)
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, group);
        }

        await base.OnConnectedAsync();
    }

    /// <summary>The user's group, read from the access token; null for an admin without a plant.</summary>
    private static string? GroupFor(ClaimsPrincipal? user)
    {
        if (ReadGuid(user, JwtAccessTokenIssuer.FactoryClaim) is not { } factoryId)
        {
            return null;
        }

        if (user?.FindFirst(JwtAccessTokenIssuer.RoleClaim)?.Value == nameof(Role.Technician))
        {
            return AndonGroups.Technicians(factoryId);
        }

        return ReadGuid(user, JwtAccessTokenIssuer.LineClaim) is { } lineId
            ? AndonGroups.Line(lineId)
            : AndonGroups.PlantWide(factoryId);
    }

    private static Guid? ReadGuid(ClaimsPrincipal? user, string claimType) =>
        Guid.TryParse(user?.FindFirst(claimType)?.Value, out var value) ? value : null;
}