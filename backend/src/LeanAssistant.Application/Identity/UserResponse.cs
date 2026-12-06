using LeanAssistant.Domain.Identity;
using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Application.Identity;

/// <summary>What the API shows about a user. Never includes the password hash.</summary>
public sealed record UserResponse(
    Guid Id,
    string UserName,
    string FullName,
    Role Role,
    bool IsActive,
    bool MustChangePassword,
    Guid? FactoryId,
    Guid? LineId,
    DateTimeOffset CreatedAt,
    MaintenanceSpecialty? Specialty)
{
    public static UserResponse From(User user) => new(
        user.Id,
        user.UserName,
        user.FullName,
        user.Role,
        user.IsActive,
        user.MustChangePassword,
        user.FactoryId,
        user.LineId,
        user.CreatedAt,
        user.Specialty);
}