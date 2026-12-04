using FluentValidation;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Query string of <c>GET /api/downtimes/mttr</c>. The period is required and, as in the list,
/// means the downtimes opened in it.
/// </summary>
public sealed class MttrQuery
{
    public DateTimeOffset? From { get; init; }

    public DateTimeOffset? To { get; init; }

    public Guid? LineId { get; init; }

    public Guid? MachineId { get; init; }
}

/// <summary>
/// MTTR in whole seconds, empty when nothing was resolved (docs/business-rules.md, section 3.3),
/// and how many resolved downtimes it is based on.
/// </summary>
public sealed record MttrResponse(long? MeanTimeToRepairSeconds, int ResolvedCount);

/// <summary>What the database counted: the average repair time in seconds and the number of resolved downtimes.</summary>
public sealed record RepairTimeSummary(double? AverageSeconds, int ResolvedCount);

/// <summary>The checked filters, passed to the repository.</summary>
public sealed record MttrFilter(DateTimeOffset From, DateTimeOffset To, Guid? LineId, Guid? MachineId);

public sealed class MttrQueryValidator : AbstractValidator<MttrQuery>
{
    public MttrQueryValidator()
    {
        RuleFor(query => query.From)
            .NotNull()
            .WithMessage("A period is required: give both 'from' and 'to'.");

        RuleFor(query => query.To)
            .NotNull()
            .WithMessage("A period is required: give both 'from' and 'to'.");

        RuleFor(query => query.To)
            .Must((query, to) => query.From is null || to is null || to > query.From)
            .WithMessage("'to' must be later than 'from'.");
    }
}