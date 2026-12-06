using FluentValidation;
using LeanAssistant.Domain.Identity;

namespace LeanAssistant.Application.Identity;

/// <summary>Body of <c>POST /api/devices</c>: the token Firebase gave the app on this phone.</summary>
public sealed record RegisterDeviceRequest(string Token);

public sealed class RegisterDeviceRequestValidator : AbstractValidator<RegisterDeviceRequest>
{
    public RegisterDeviceRequestValidator()
    {
        // Also rejects text made only of spaces.
        RuleFor(request => request.Token)
            .NotEmpty()
            .MaximumLength(DeviceToken.TokenMaxLength);
    }
}