using FluentValidation;
using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Application.Andon;

/// <summary>Body of <c>POST /api/downtimes</c>.</summary>
/// <param name="ReportedAt">
/// When the operator reported it on the phone; the report may have waited there without
/// network. Empty means now. See <see cref="Downtime.OpenedAtFor"/>.
/// </param>
public sealed record ReportDowntimeRequest(
    Guid MachineId,
    DowntimeReason Reason,
    string? Description,
    DateTimeOffset? ReportedAt = null);

/// <summary>Body of <c>POST /api/downtimes/{id}/resolve</c>.</summary>
public sealed record ResolveDowntimeRequest(string? Note);

/// <summary>Body of <c>POST /api/downtimes/{id}/cancel</c>.</summary>
public sealed record CancelDowntimeRequest(string Reason);

public sealed class ReportDowntimeRequestValidator : AbstractValidator<ReportDowntimeRequest>
{
    public ReportDowntimeRequestValidator()
    {
        RuleFor(request => request.MachineId)
            .NotEmpty();

        RuleFor(request => request.Reason)
            .IsInEnum();

        RuleFor(request => request.Description)
            .MaximumLength(Downtime.DescriptionMaxLength);
    }
}

public sealed class ResolveDowntimeRequestValidator : AbstractValidator<ResolveDowntimeRequest>
{
    public ResolveDowntimeRequestValidator()
    {
        RuleFor(request => request.Note)
            .MaximumLength(Downtime.NoteMaxLength);
    }
}

public sealed class CancelDowntimeRequestValidator : AbstractValidator<CancelDowntimeRequest>
{
    public CancelDowntimeRequestValidator()
    {
        // Also rejects text made only of spaces.
        RuleFor(request => request.Reason)
            .NotEmpty()
            .WithMessage("A reason is required to cancel a downtime.")
            .MaximumLength(Downtime.NoteMaxLength);
    }
}