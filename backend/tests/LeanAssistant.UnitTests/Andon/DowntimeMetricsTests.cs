using LeanAssistant.Domain.Andon;

namespace LeanAssistant.UnitTests.Andon;

public class DowntimeMetricsTests
{
    private static readonly DateTimeOffset Day = new(2026, 12, 4, 0, 0, 0, TimeSpan.Zero);

    private static readonly Guid FactoryId = Guid.CreateVersion7();
    private static readonly Guid LineId = Guid.CreateVersion7();
    private static readonly Guid MachineId = Guid.CreateVersion7();
    private static readonly Guid Operator = Guid.CreateVersion7();
    private static readonly Guid Technician = Guid.CreateVersion7();

    private static DateTimeOffset At(int hour, int minute) => Day.AddHours(hour).AddMinutes(minute);

    private static Downtime Reported(DateTimeOffset openedAt) =>
        Downtime.Report(FactoryId, LineId, MachineId, DowntimeReason.Mechanical, null, Operator, openedAt);

    private static Downtime Taken(DateTimeOffset openedAt, DateTimeOffset startedAt)
    {
        var downtime = Reported(openedAt);
        Assert.Null(downtime.StartWork(Technician, startedAt));
        return downtime;
    }

    private static Downtime Resolved(DateTimeOffset openedAt, DateTimeOffset startedAt, DateTimeOffset resolvedAt)
    {
        var downtime = Taken(openedAt, startedAt);
        Assert.Null(downtime.Resolve(Technician, null, resolvedAt));
        return downtime;
    }

    private static Downtime Cancelled(DateTimeOffset openedAt, DateTimeOffset cancelledAt)
    {
        var downtime = Reported(openedAt);
        Assert.Null(downtime.Cancel(Operator, canCancelAny: false, "Yanlış makine", cancelledAt));
        return downtime;
    }

    // ---------- Durations of one downtime ----------

    [Fact]
    public void Resolved_downtime_has_all_three_durations()
    {
        // Downtime A of the example in docs/business-rules.md, section 3.3.
        var downtime = Resolved(At(8, 0), At(8, 5), At(8, 35));

        Assert.Equal(TimeSpan.FromMinutes(5), downtime.ResponseTime);
        Assert.Equal(TimeSpan.FromMinutes(30), downtime.RepairTime);
        Assert.Equal(TimeSpan.FromMinutes(35), downtime.TotalDowntime);
    }

    [Fact]
    public void Open_downtime_has_no_durations_yet()
    {
        var downtime = Reported(At(8, 0));

        Assert.Null(downtime.ResponseTime);
        Assert.Null(downtime.RepairTime);
        Assert.Null(downtime.TotalDowntime);
    }

    [Fact]
    public void Taken_downtime_has_only_a_response_time()
    {
        var downtime = Taken(At(8, 0), At(8, 12));

        Assert.Equal(TimeSpan.FromMinutes(12), downtime.ResponseTime);
        Assert.Null(downtime.RepairTime);
        Assert.Null(downtime.TotalDowntime);
    }

    [Fact]
    public void Cancelled_downtime_has_no_durations()
    {
        var downtime = Cancelled(At(8, 0), At(8, 2));

        Assert.Null(downtime.ResponseTime);
        Assert.Null(downtime.RepairTime);
        Assert.Null(downtime.TotalDowntime);
    }

    // ---------- MTTR ----------

    [Fact]
    public void Mttr_of_the_business_rules_example_is_20_minutes()
    {
        var downtimes = new[]
        {
            Resolved(At(8, 0), At(8, 5), At(8, 35)),     // A: repair 30 min
            Resolved(At(10, 0), At(10, 12), At(10, 22))  // B: repair 10 min
        };

        Assert.Equal(TimeSpan.FromMinutes(20), DowntimeMetrics.MeanTimeToRepair(downtimes));
    }

    [Fact]
    public void Cancelled_and_active_downtimes_are_left_out_of_mttr()
    {
        var downtimes = new[]
        {
            Resolved(At(8, 0), At(8, 5), At(8, 35)),      // counts: 30 min
            Resolved(At(10, 0), At(10, 12), At(10, 22)),  // counts: 10 min
            Cancelled(At(11, 0), At(11, 1)),
            Taken(At(12, 0), At(12, 3)),
            Reported(At(13, 0))
        };

        Assert.Equal(TimeSpan.FromMinutes(20), DowntimeMetrics.MeanTimeToRepair(downtimes));
    }

    [Fact]
    public void Mttr_is_empty_when_nothing_was_resolved()
    {
        Assert.Null(DowntimeMetrics.MeanTimeToRepair([]));
        Assert.Null(DowntimeMetrics.MeanTimeToRepair([Reported(At(8, 0)), Cancelled(At(9, 0), At(9, 1))]));
    }
}