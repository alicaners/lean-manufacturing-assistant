using Hangfire;
using LeanAssistant.Application.Andon;
using LeanAssistant.Domain.Andon;

namespace LeanAssistant.Infrastructure.Andon;

/// <summary>
/// Plans the escalation job with Hangfire. The plan is stored in PostgreSQL, so it survives
/// a restart; when it is due, one API instance runs it, and a failed run is retried.
/// </summary>
public sealed class HangfireEscalationScheduler(IBackgroundJobClient jobs) : IEscalationScheduler
{
    public void Schedule(Guid downtimeId, EscalationLevel level, DateTimeOffset runAt) =>
        jobs.Schedule<EscalationJob>(
            job => job.RunAsync(downtimeId, level, CancellationToken.None),
            runAt);
}