using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Application.Abstractions;

/// <summary>
/// Reacts to a domain event after the change that raised it was saved (notify screens, send a push,
/// plan an escalation). Called by the outbox worker. After a failure the event is handled again,
/// so a handler must be safe to run twice for the same event.
/// </summary>
public interface IDomainEventHandler<in TEvent>
    where TEvent : IDomainEvent
{
    Task HandleAsync(TEvent domainEvent, CancellationToken cancellationToken);
}