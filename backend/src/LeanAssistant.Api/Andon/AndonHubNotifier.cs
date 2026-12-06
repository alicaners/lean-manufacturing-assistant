using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using Microsoft.AspNetCore.SignalR;

namespace LeanAssistant.Api.Andon;

/// <summary>
/// Outbox handler: tells the open apps about a downtime change. Sent to the downtime's line,
/// the plant's technicians and the plant-wide users; nobody else in the plant, nobody in another plant.
/// If sending fails, the outbox worker tries again later.
/// </summary>
public sealed class AndonHubNotifier(IHubContext<AndonHub, IAndonClient> hub)
    : IDomainEventHandler<DowntimeStatusChanged>
{
    public Task HandleAsync(DowntimeStatusChanged domainEvent, CancellationToken cancellationToken)
    {
        var message = new DowntimeChangedMessage(
            domainEvent.DowntimeId,
            domainEvent.LineId,
            domainEvent.MachineId,
            domainEvent.Status,
            domainEvent.Reason,
            domainEvent.OccurredAt);

        return hub.Clients
            .Groups(
            [
                AndonGroups.Line(domainEvent.LineId),
                AndonGroups.Technicians(domainEvent.FactoryId),
                AndonGroups.PlantWide(domainEvent.FactoryId)
            ])
            .DowntimeChanged(message);
    }
}