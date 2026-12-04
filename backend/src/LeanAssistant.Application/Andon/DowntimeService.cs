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

    public async Task<AndonResult> GetAsync(Guid id, CancellationToken cancellationToken)
    {
        var downtime = await downtimes.FindByIdAsync(id, cancellationToken);
        return downtime is null ? AndonResult.Failure(AndonError.NotFound) : AndonResult.Success(downtime);
    }

    public async Task<AndonResult> ReportAsync(ReportDowntimeRequest request, CancellationToken cancellationToken)
    {
        // Looked up within the caller's plant, so a machine of another plant is "not found".
        var machine = await organization.FindMachineAsync(request.MachineId, cancellationToken);
        if (machine is null)
        {
            return AndonResult.Failure(AndonError.MachineNotFound);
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
            Now);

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
            downtime => downtime.Cancel(CurrentUserId, canCancelAny, request.Reason, Now),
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