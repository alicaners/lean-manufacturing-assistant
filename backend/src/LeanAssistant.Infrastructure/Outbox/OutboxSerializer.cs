using System.Text.Json;
using System.Text.Json.Serialization;
using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.Infrastructure.Outbox;

/// <summary>
/// Turns domain events into outbox messages and back. Enums are written as text, so the JSON reads well.
/// </summary>
public static class OutboxSerializer
{
    public static readonly JsonSerializerOptions Options = new(JsonSerializerDefaults.Web)
    {
        Converters = { new JsonStringEnumConverter() }
    };

    // NEW: every domain event type, by name. Built once; a duplicate name stops the app at startup,
    // because the outbox could not tell the two types apart.
    private static readonly Dictionary<string, Type> EventTypes =
        typeof(IDomainEvent).Assembly.GetTypes()
            .Where(type => type is { IsClass: true, IsAbstract: false } && typeof(IDomainEvent).IsAssignableFrom(type))
            .ToDictionary(type => type.Name);

    public static OutboxMessage ToMessage(IDomainEvent domainEvent)
    {
        var type = domainEvent.GetType();
        return new OutboxMessage(
            type.Name,
            JsonSerializer.Serialize(domainEvent, type, Options),
            domainEvent.OccurredAt);
    }

    // NEW: the reverse of ToMessage. The Type column says which class the JSON becomes.
    public static IDomainEvent Deserialize(OutboxMessage message)
    {
        if (!EventTypes.TryGetValue(message.Type, out var type))
        {
            throw new InvalidOperationException($"Unknown domain event type '{message.Type}'.");
        }

        return (IDomainEvent)JsonSerializer.Deserialize(message.Payload, type, Options)!;
    }
}