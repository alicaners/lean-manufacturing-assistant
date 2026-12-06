using FluentValidation;
using LeanAssistant.Domain.Organization;

namespace LeanAssistant.Application.Organization;

/// <summary>Body of <c>PUT /api/factories/{id}/escalation</c>.</summary>
public sealed record UpdateEscalationRequest(int Minutes);

public sealed class UpdateEscalationRequestValidator : AbstractValidator<UpdateEscalationRequest>
{
    public UpdateEscalationRequestValidator()
    {
        RuleFor(request => request.Minutes)
            .InclusiveBetween(Factory.MinEscalationMinutes, Factory.MaxEscalationMinutes);
    }
}