using LeanAssistant.Application.Identity;
using Microsoft.AspNetCore.Mvc;

namespace LeanAssistant.Api.Identity;

/// <summary>The signed-in user's phones that receive push notifications.</summary>
[ApiController]
[Route("api/devices")]
public sealed class DevicesController(DeviceService devices) : ControllerBase
{
    /// <summary>
    /// Registers this phone. Call after signing in and whenever Firebase gives the app a new token.
    /// </summary>
    [HttpPost]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> Register(RegisterDeviceRequest request, CancellationToken cancellationToken)
    {
        await devices.RegisterAsync(request, cancellationToken);
        return NoContent();
    }

    /// <summary>Stops push notifications to this phone. Call before signing out.</summary>
    [HttpDelete("{token}")]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    public async Task<IActionResult> Unregister(string token, CancellationToken cancellationToken)
    {
        await devices.UnregisterAsync(token, cancellationToken);
        return NoContent();
    }
}