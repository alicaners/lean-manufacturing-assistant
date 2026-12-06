using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Application.Andon;

/// <summary>Plans an <see cref="EscalationJob"/> for later. Implemented with Hangfire, which keeps the plan in the database.</summary>
public interface IEscalationScheduler
{
    void Schedule(Guid downtimeId, EscalationLevel level, DateTimeOffset runAt);
}