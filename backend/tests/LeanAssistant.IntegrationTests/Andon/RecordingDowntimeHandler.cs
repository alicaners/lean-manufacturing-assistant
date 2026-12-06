using System.Collections.Concurrent;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;

namespace LeanAssistant.IntegrationTests.Andon;

/// <summary>
/// A handler for tests: remembers every downtime event the outbox worker hands to it,
/// and can be told to fail, like an unreachable push service.
/// </summary>
public sealed class RecordingDowntimeHandler : IDomainEventHandler<DowntimeStatusChanged>
{
    public const string SimulatedFailure = "Simulated failure";

    private readonly ConcurrentQueue<DowntimeStatusChanged> _handled = new();
    private readonly ConcurrentDictionary<Guid, int> _failuresLeft = new();

    public IReadOnlyCollection<DowntimeStatusChanged> Handled => _handled;

    /// <summary>The next events of this machine fail the given number of times.</summary>
    public void FailNext(Guid machineId, int times) => _failuresLeft[machineId] = times;

    public Task HandleAsync(DowntimeStatusChanged domainEvent, CancellationToken cancellationToken)
    {
        if (_failuresLeft.TryGetValue(domainEvent.MachineId, out var left) && left > 0)
        {
            _failuresLeft[domainEvent.MachineId] = left - 1;
            throw new InvalidOperationException(SimulatedFailure);
        }

        _handled.Enqueue(domainEvent);
        return Task.CompletedTask;
    }
}