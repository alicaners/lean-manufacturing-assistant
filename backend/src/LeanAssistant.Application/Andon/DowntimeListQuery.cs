using FluentValidation;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Application.Andon;

/// <summary>Query string of <c>GET /api/downtimes</c>. Every filter is optional.</summary>
public sealed class DowntimeListQuery
{
    public DowntimeStatus? Status { get; init; }

    public Guid? LineId { get; init; }

    public Guid? MachineId { get; init; }

    /// <summary>Downtimes opened at or after this time.</summary>
    public DateTimeOffset? From { get; init; }

    /// <summary>Downtimes opened before this time.</summary>
    public DateTimeOffset? To { get; init; }

    /// <summary>The <c>nextCursor</c> of the previous page; empty for the first page.</summary>
    public string? Cursor { get; init; }

    public int Limit { get; init; } = Paging.DefaultLimit;
}

/// <summary>
/// Where the previous page ended. Two downtimes can open at the same moment,
/// so the id breaks the tie and every downtime has exactly one place in the order.
/// </summary>
public sealed record DowntimeListPosition(DateTimeOffset OpenedAt, Guid Id);

/// <summary>The filters, passed to the repository without paging details.</summary>
public sealed record DowntimeFilter(
    DowntimeStatus? Status, Guid? LineId, Guid? MachineId, DateTimeOffset? From, DateTimeOffset? To);

public sealed class DowntimeListQueryValidator : AbstractValidator<DowntimeListQuery>
{
    public DowntimeListQueryValidator()
    {
        RuleFor(query => query.Status)
            .IsInEnum();

        RuleFor(query => query.Limit)
            .InclusiveBetween(1, Paging.MaxLimit);

        RuleFor(query => query.To)
            .Must((query, to) => query.From is null || to is null || to > query.From)
            .WithMessage("'to' must be later than 'from'.");

        RuleFor(query => query.Cursor)
            .Must(cursor => Abstractions.Cursor.TryDecode<DowntimeListPosition>(cursor, out _))
            .When(query => query.Cursor is not null)
            .WithMessage("The cursor is not valid. Request the first page again without a cursor.");
    }
}