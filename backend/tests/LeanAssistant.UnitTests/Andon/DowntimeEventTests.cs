using LeanAssistant.Domain.Andon;

namespace LeanAssistant.UnitTests.Andon;

public class DowntimeEventTests
{
    private static readonly DateTimeOffset OpenedAt =
        new(2026, 12, 4, 8, 0, 0, TimeSpan.Zero);

    private static readonly Guid FactoryId = Guid.CreateVersion7();
    private static readonly Guid LineId = Guid.CreateVersion7();
    private static readonly Guid MachineId = Guid.CreateVersion7();
    private static readonly Guid Operator = Guid.CreateVersion7();
    private static readonly Guid Technician = Guid.CreateVersion7();

    private static Downtime ReportDowntime() =>
        Downtime.Report(FactoryId, LineId, MachineId, DowntimeReason.Electrical, null, Operator, OpenedAt);

    [Fact]
    public void Reporting_raises_an_open_event_with_the_downtime_details()
    {
        var downtime = ReportDowntime();

        var raised = Assert.IsType<DowntimeStatusChanged>(Assert.Single(downtime.DomainEvents));
        Assert.Equal(downtime.Id, raised.DowntimeId);
        Assert.Equal(FactoryId, raised.FactoryId);
        Assert.Equal(LineId, raised.LineId);
        Assert.Equal(MachineId, raised.MachineId);
        Assert.Equal(DowntimeReason.Electrical, raised.Reason);
        Assert.Equal(DowntimeStatus.Open, raised.Status);
        Assert.Equal(OpenedAt, raised.OccurredAt);
    }

    [Fact]
    public void Every_status_change_raises_one_event_in_order()
    {
        var downtime = ReportDowntime();
        Assert.Null(downtime.StartWork(Technician, OpenedAt.AddMinutes(5)));
        Assert.Null(downtime.Resolve(Technician, null, OpenedAt.AddMinutes(35)));

        var statuses = downtime.DomainEvents.Cast<DowntimeStatusChanged>().Select(raised => raised.Status);

        Assert.Equal(
            new[] { DowntimeStatus.Open, DowntimeStatus.InProgress, DowntimeStatus.Resolved },
            statuses.ToArray());
        Assert.Equal(OpenedAt.AddMinutes(35), downtime.DomainEvents.Last().OccurredAt);
    }

    [Fact]
    public void Cancelling_raises_a_cancelled_event()
    {
        var downtime = ReportDowntime();
        downtime.ClearDomainEvents();

        Assert.Null(downtime.Cancel(Operator, canCancelAny: false, "Yanlış makine", OpenedAt.AddMinutes(1)));

        var raised = Assert.IsType<DowntimeStatusChanged>(Assert.Single(downtime.DomainEvents));
        Assert.Equal(DowntimeStatus.Cancelled, raised.Status);
    }

    [Fact]
    public void A_rejected_change_raises_no_event()
    {
        var downtime = ReportDowntime();
        downtime.ClearDomainEvents();

        // Resolving an open downtime is not allowed: nothing happened, so nothing is announced.
        Assert.Equal(DowntimeError.NotInProgress, downtime.Resolve(Technician, null, OpenedAt.AddMinutes(1)));

        Assert.Empty(downtime.DomainEvents);
    }
}