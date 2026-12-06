using LeanAssistant.Domain.Andon;

namespace LeanAssistant.UnitTests.Andon;

public class DowntimeEscalationTests
{
    private static readonly DateTimeOffset OpenedAt = new(2026, 12, 6, 8, 0, 0, TimeSpan.Zero);

    private static Downtime OpenDowntime() =>
        Downtime.Report(
            Guid.CreateVersion7(), Guid.CreateVersion7(), Guid.CreateVersion7(),
            DowntimeReason.Electrical, null, Guid.CreateVersion7(), OpenedAt);

    [Fact]
    public void Escalating_an_open_downtime_raises_an_event()
    {
        var downtime = OpenDowntime();

        var escalation = DowntimeEscalation.Record(downtime, EscalationLevel.Supervisor, OpenedAt.AddMinutes(10));

        var raised = Assert.IsType<DowntimeEscalated>(Assert.Single(escalation.DomainEvents));
        Assert.Equal(downtime.Id, raised.DowntimeId);
        Assert.Equal(EscalationLevel.Supervisor, raised.Level);
        Assert.Equal(OpenedAt, raised.OpenedAt);
        Assert.Equal(OpenedAt.AddMinutes(10), raised.OccurredAt);
    }

    [Fact]
    public void A_taken_downtime_cannot_be_escalated()
    {
        var downtime = OpenDowntime();
        Assert.Null(downtime.StartWork(Guid.CreateVersion7(), OpenedAt.AddMinutes(3)));

        Assert.Throws<InvalidOperationException>(
            () => DowntimeEscalation.Record(downtime, EscalationLevel.Supervisor, OpenedAt.AddMinutes(10)));
    }
}