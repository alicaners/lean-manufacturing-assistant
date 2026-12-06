using System.Diagnostics;
using LeanAssistant.Api.Identity;
using LeanAssistant.Api.Idempotency;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Application.Andon;
using LeanAssistant.Domain.Identity;
using Microsoft.AspNetCore.Mvc;

namespace LeanAssistant.Api.Andon;

/// <summary>
/// Andon: reporting a stopped machine and repairing it.
/// Operators and supervisors report and cancel; technicians take and resolve.
/// Every signed-in user of the plant can read a downtime. Another plant's downtimes answer 404.
/// The writes honour the Idempotency-Key header, so the app can safely send them again.
/// </summary>
[ApiController]
[Route("api/downtimes")]
public sealed class DowntimesController(DowntimeService downtimes, ICurrentUser currentUser) : ControllerBase
{
    /// <summary>
    /// The plant's downtimes, newest first. Filter with status, lineId, machineId,
    /// and from / to (when it was opened); send the returned nextCursor back as cursor.
    /// </summary>
    [HttpGet]
    [ProducesResponseType<CursorPage<DowntimeResponse>>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<CursorPage<DowntimeResponse>>> List(
        [FromQuery] DowntimeListQuery query, CancellationToken cancellationToken) =>
        Ok(await downtimes.ListAsync(query, cancellationToken));

    /// <summary>
    /// MTTR (mean time to repair) of the downtimes opened in the period. For managers and supervisors;
    /// a supervisor assigned to a line gets that line's figure.
    /// </summary>
    [HttpGet("mttr")]
    [RequirePermission(Permission.ViewDashboard)]
    [ProducesResponseType<MttrResponse>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<MttrResponse>> Mttr(
        [FromQuery] MttrQuery query, CancellationToken cancellationToken)
    {
        var mttr = await downtimes.GetMttrAsync(query, cancellationToken);
        if (mttr is null)
        {
            return Problem(
                statusCode: StatusCodes.Status403Forbidden,
                title: "You can only see the figures of your own line.");
        }

        return Ok(mttr);
    }

    [HttpGet("{id:guid}")]
    [ProducesResponseType<DowntimeResponse>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<DowntimeResponse>> Get(Guid id, CancellationToken cancellationToken) =>
        ToResponse(await downtimes.GetAsync(id, cancellationToken));

    /// <summary>
    /// Reports a stopped machine. If the machine already has an active downtime,
    /// answers 409 with that downtime, so the app can open it instead.
    /// </summary>
    [HttpPost]
    [Idempotent]
    [RequirePermission(Permission.ReportDowntime)]
    [ProducesResponseType<DowntimeResponse>(StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<DowntimeResponse>> Report(
        ReportDowntimeRequest request, CancellationToken cancellationToken)
    {
        var result = await downtimes.ReportAsync(request, cancellationToken);
        if (result.Error is { } error)
        {
            return ToProblem(error, result.Downtime);
        }

        return CreatedAtAction(nameof(Get), new { id = result.Downtime!.Id }, result.Downtime);
    }

    /// <summary>A technician takes the downtime. If another technician was faster: 409 with the current state.</summary>
    [HttpPost("{id:guid}/start")]
    [Idempotent]
    [RequirePermission(Permission.ResolveDowntime)]
    [ProducesResponseType<DowntimeResponse>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<DowntimeResponse>> StartWork(Guid id, CancellationToken cancellationToken) =>
        ToResponse(await downtimes.StartWorkAsync(id, cancellationToken));

    [HttpPost("{id:guid}/resolve")]
    [Idempotent]
    [RequirePermission(Permission.ResolveDowntime)]
    [ProducesResponseType<DowntimeResponse>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<DowntimeResponse>> Resolve(
        Guid id, ResolveDowntimeRequest request, CancellationToken cancellationToken) =>
        ToResponse(await downtimes.ResolveAsync(id, request, cancellationToken));

    /// <summary>Cancels a downtime reported by mistake. Only before a technician takes it.</summary>
    [HttpPost("{id:guid}/cancel")]
    [Idempotent]
    [RequirePermission(Permission.ReportDowntime)]
    [ProducesResponseType<DowntimeResponse>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType<ProblemDetails>(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<DowntimeResponse>> Cancel(
        Guid id, CancelDowntimeRequest request, CancellationToken cancellationToken)
    {
        // A supervisor may cancel anyone's downtime; an operator only their own.
        var canCancelAny = currentUser.Role == Role.Supervisor;
        return ToResponse(await downtimes.CancelAsync(id, request, canCancelAny, cancellationToken));
    }

    private ActionResult<DowntimeResponse> ToResponse(AndonResult result) =>
        result.Error is { } error ? ToProblem(error, result.Downtime) : Ok(result.Downtime);

    private ActionResult ToProblem(AndonError error, DowntimeResponse? current) => error switch
    {
        AndonError.NotFound => NotFound(),
        AndonError.MachineNotFound => Problem(
            statusCode: StatusCodes.Status404NotFound,
            title: "There is no such machine in your plant."),
        AndonError.AlreadyActive => ConflictWithCurrent(
            "This machine already has an active downtime.", current),
        AndonError.NotOpen => ConflictWithCurrent(
            "Only an open downtime can be taken or cancelled.", current),
        AndonError.NotInProgress => ConflictWithCurrent(
            "Only a downtime that is being worked on can be resolved.", current),
        AndonError.ChangedConcurrently => ConflictWithCurrent(
            "Someone else changed this downtime at the same moment.", current),
        AndonError.NotAssignedTechnician => Problem(
            statusCode: StatusCodes.Status403Forbidden,
            title: "Only the technician who took this downtime can resolve it."),
        AndonError.NotAllowedToCancel => Problem(
            statusCode: StatusCodes.Status403Forbidden,
            title: "Only the person who reported this downtime, or a supervisor, can cancel it."),
        AndonError.OutsideLine => Problem(
            statusCode: StatusCodes.Status403Forbidden,
            title: "You can only report downtimes for machines on your own line."),
        _ => throw new UnreachableException()
    };

    /// <summary>409 in the standard error format, with the downtime as it is now under "downtime".</summary>
    private ObjectResult ConflictWithCurrent(string title, DowntimeResponse? current)
    {
        var problem = ProblemDetailsFactory.CreateProblemDetails(
            HttpContext, StatusCodes.Status409Conflict, title);

        if (current is not null)
        {
            problem.Extensions["downtime"] = current;
        }

        return new ObjectResult(problem) { StatusCode = StatusCodes.Status409Conflict };
    }
}