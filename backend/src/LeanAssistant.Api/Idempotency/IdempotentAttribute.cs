using Microsoft.AspNetCore.Mvc;

namespace LeanAssistant.Api.Idempotency;

/// <summary>Marks a write endpoint that honours the Idempotency-Key header (see <see cref="IdempotencyFilter"/>).</summary>
[AttributeUsage(AttributeTargets.Method)]
public sealed class IdempotentAttribute : TypeFilterAttribute
{
    public IdempotentAttribute()
        : base(typeof(IdempotencyFilter))
    {
    }
}