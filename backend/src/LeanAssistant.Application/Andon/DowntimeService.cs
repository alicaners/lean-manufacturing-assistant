using System.Diagnostics;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using Microsoft.Extensions.Logging;

namespace LeanAssistant.Application.Andon;

/// <summary>
/// Reporting and handling downtimes. The API checks the permission (who may report,
/// who may repair); the downtime itself checks the rules of its state machine.
/// Downtimes of another plant are hidden by the query filter, so they answer 404.
/// </summary>
public sealed class DowntimeService(
    IDowntimeRepository downtimes,
    IOrganizationDirectory organization,
    ICurrentUser currentUser,
    TimeProvider timeProvider,
    ILogger<DowntimeService> logger)
{
    private Guid CurrentUserId =>
        currentUser.UserId ?? throw new InvalidOperationException("Downtime endpoints require a signed-in user.");

    private DateTimeOffset Now => timeProvider.GetUtcNow();


    /// <summary>
    /// A user assigned to a line works only on that line's machines; a user without
    /// a line works across the plant (docs/business-rules.md, section 2).
    /// </summary>
    private bool IsOnCallersLine(Guid lineId) =>
        currentUser.LineId is not { } ownLine || ownLine == lineId;

    public async Task<AndonResult> GetAsync(Guid id, CancellationToken cancellationToken)
    {
        var downtime = await downtimes.FindByIdAsync(id, cancellationToken);
        return downtime is null ? AndonResult.Failure(AndonError.NotFound) : AndonResult.Success(downtime);
    }

    public async Task<CursorPage<DowntimeResponse>> ListAsync(
        DowntimeListQuery query, CancellationToken cancellationToken)
    {
        // The validator has already rejected damaged cursors; no cursor means the first page.
        Cursor.TryDecode<DowntimeListPosition>(query.Cursor, out var after);

        // PostgreSQL keeps these times in UTC, and Npgsql accepts only UTC values for them.
        // A client may send "+03:00"; the moment is the same, only written differently.
        var filter = new DowntimeFilter(
            query.Status,
            query.LineId,
            query.MachineId,
            query.From?.ToUniversalTime(),
            query.To?.ToUniversalTime());

        // One row more than asked: if it exists, there is a next page.
        var found = await downtimes.ListAsync(filter, after, query.Limit + 1, cancellationToken);

        var items = found.Take(query.Limit).Select(DowntimeResponse.From).ToArray();

        var nextCursor = found.Count > query.Limit
            ? Cursor.Encode(new DowntimeListPosition(items[^1].OpenedAt, items[^1].Id))
            : null;

        return new CursorPage<DowntimeResponse>(items, nextCursor);
    }


    /// <summary>
    /// MTTR of the period. A user assigned to a line gets that line's figure;
    /// null when such a user asks about another line.
    /// </summary>
    public async Task<MttrResponse?> GetMttrAsync(MttrQuery query, CancellationToken cancellationToken)
    {
        var lineId = query.LineId;
        if (currentUser.LineId is { } ownLine)
        {
            if (lineId is { } asked && asked != ownLine)
            {
                return null;
            }

            lineId = ownLine;
        }

        // The validator has made sure both ends of the period are given.
        var filter = new MttrFilter(
            query.From!.Value.ToUniversalTime(),
            query.To!.Value.ToUniversalTime(),
            lineId,
            query.MachineId);

        var summary = await downtimes.SummarizeRepairTimesAsync(filter, cancellationToken);

        // Rounded like DowntimeMetrics.MeanTimeToRepair, in whole seconds like every duration of the API.
        return new MttrResponse(
            summary.AverageSeconds is { } seconds ? (long)Math.Round(seconds) : null,
            summary.ResolvedCount);
    }

    public async Task<AndonResult> ReportAsync(ReportDowntimeRequest request, CancellationToken cancellationToken)
    {
        // Looked up within the caller's plant, so a machine of another plant is "not found".
        var machine = await organization.FindMachineAsync(request.MachineId, cancellationToken);
        if (machine is null)
        {
            return AndonResult.Failure(AndonError.MachineNotFound);
        }

        if (!IsOnCallersLine(machine.LineId))
        {
            return AndonResult.Failure(AndonError.OutsideLine);
        }

        // Usual case: someone has already reported this machine. Send them to that downtime.
        if (await downtimes.FindActiveForMachineAsync(request.MachineId, cancellationToken) is { } active)
        {
            return AndonResult.Failure(AndonError.AlreadyActive, active);
        }

        var downtime = Downtime.Report(
            machine.FactoryId,
            machine.LineId,
            request.MachineId,
            request.Reason,
            request.Description,
            CurrentUserId,
            Downtime.OpenedAtFor(request.ReportedAt, Now));

        // Rare case: two people reported the machine at the same moment and both passed
        // the check above. The database index lets only one in; the other gets the winner.
        if (!await downtimes.TryAddAsync(downtime, cancellationToken))
        {
            var winner = await downtimes.FindActiveForMachineAsync(request.MachineId, cancellationToken);
            return AndonResult.Failure(AndonError.AlreadyActive, winner);
        }

        logger.LogInformation(
            "Downtime {DowntimeId} reported for machine {MachineId}", downtime.Id, downtime.MachineId);
        return AndonResult.Success(downtime);
    }

    public Task<AndonResult> StartWorkAsync(Guid id, CancellationToken cancellationToken) =>
        ChangeAsync(id, downtime => downtime.StartWork(CurrentUserId, Now), cancellationToken);

    public Task<AndonResult> ResolveAsync(
        Guid id, ResolveDowntimeRequest request, CancellationToken cancellationToken) =>
        ChangeAsync(id, downtime => downtime.Resolve(CurrentUserId, request.Note, Now), cancellationToken);

    /// <param name="canCancelAny">True for a supervisor; decided by the API from the user's role.</param>
    public Task<AndonResult> CancelAsync(
        Guid id, CancelDowntimeRequest request, bool canCancelAny, CancellationToken cancellationToken) =>
        ChangeAsync(
            id,
            downtime => downtime.Cancel(
                CurrentUserId, canCancelAny && IsOnCallersLine(downtime.LineId), request.Reason, Now),
            cancellationToken);

    /// <summary>Reads the downtime, applies one change and saves it.</summary>
    private async Task<AndonResult> ChangeAsync(
        Guid id, Func<Downtime, DowntimeError?> change, CancellationToken cancellationToken)
    {
        var downtime = await downtimes.FindByIdAsync(id, cancellationToken);
        if (downtime is null)
        {
            return AndonResult.Failure(AndonError.NotFound);
        }

        if (change(downtime) is { } error)
        {
            return AndonResult.Failure(ToAndonError(error), downtime);
        }

        // Two technicians may both have read it as Open; only the first save counts.
        if (!await downtimes.TrySaveAsync(downtime, cancellationToken))
        {
            return AndonResult.Failure(AndonError.ChangedConcurrently, downtime);
        }

        logger.LogInformation("Downtime {DowntimeId} is now {Status}", downtime.Id, downtime.Status);
        return AndonResult.Success(downtime);
    }

    private static AndonError ToAndonError(DowntimeError error) => error switch
    {
        DowntimeError.NotOpen => AndonError.NotOpen,
        DowntimeError.NotInProgress => AndonError.NotInProgress,
        DowntimeError.NotAssignedTechnician => AndonError.NotAssignedTechnician,
        DowntimeError.NotAllowedToCancel => AndonError.NotAllowedToCancel,
        _ => throw new UnreachableException()
    };
}