using LeanAssistant.Domain.Andon;

namespace LeanAssistant.UnitTests.Andon;

public class DowntimeTests
{
    private static readonly DateTimeOffset OpenedAt =
        new(2026, 12, 4, 8, 0, 0, TimeSpan.Zero);

    private static readonly Guid FactoryId = Guid.CreateVersion7();
    private static readonly Guid LineId = Guid.CreateVersion7();
    private static readonly Guid MachineId = Guid.CreateVersion7();
    private static readonly Guid Operator = Guid.CreateVersion7();
    private static readonly Guid OtherOperator = Guid.CreateVersion7();
    private static readonly Guid Supervisor = Guid.CreateVersion7();
    private static readonly Guid Technician = Guid.CreateVersion7();
    private static readonly Guid OtherTechnician = Guid.CreateVersion7();

    private static Downtime ReportDowntime(string? description = "Pres kalıbı sıkıştı") =>
        Downtime.Report(
            FactoryId, LineId, MachineId, DowntimeReason.Mechanical, description, Operator, OpenedAt);

    private static Downtime TakenDowntime()
    {
        var downtime = ReportDowntime();
        Assert.Null(downtime.StartWork(Technician, OpenedAt.AddMinutes(5)));
        return downtime;
    }

    private static Downtime ResolvedDowntime()
    {
        var downtime = TakenDowntime();
        Assert.Null(downtime.Resolve(Technician, null, OpenedAt.AddMinutes(35)));
        return downtime;
    }

    private static Downtime CancelledDowntime()
    {
        var downtime = ReportDowntime();
        Assert.Null(downtime.Cancel(Operator, canCancelAny: false, "Yanlış makine", OpenedAt.AddMinutes(1)));
        return downtime;
    }

    // ---------- Report ----------

    [Fact]
    public void Report_opens_a_downtime_with_the_given_details()
    {
        var downtime = ReportDowntime();

        Assert.Equal(DowntimeStatus.Open, downtime.Status);
        Assert.True(downtime.IsActive);
        Assert.Equal(FactoryId, downtime.FactoryId);
        Assert.Equal(LineId, downtime.LineId);
        Assert.Equal(MachineId, downtime.MachineId);
        Assert.Equal(DowntimeReason.Mechanical, downtime.Reason);
        Assert.Equal("Pres kalıbı sıkıştı", downtime.Description);
        Assert.Equal(Operator, downtime.ReportedById);
        Assert.Equal(OpenedAt, downtime.OpenedAt);
        Assert.Null(downtime.TechnicianId);
        Assert.Null(downtime.StartedAt);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public void Description_is_optional(string? description)
    {
        Assert.Null(ReportDowntime(description).Description);
    }

    [Fact]
    public void Description_is_trimmed()
    {
        Assert.Equal("Yağ kaçağı", ReportDowntime("  Yağ kaçağı  ").Description);
    }

    [Fact]
    public void Too_long_description_is_rejected()
    {
        var description = new string('x', Downtime.DescriptionMaxLength + 1);

        Assert.Throws<ArgumentException>(() => ReportDowntime(description));
    }

    [Fact]
    public void Empty_ids_are_rejected()
    {
        Assert.Throws<ArgumentException>(() => Downtime.Report(
            Guid.Empty, LineId, MachineId, DowntimeReason.Mechanical, null, Operator, OpenedAt));
        Assert.Throws<ArgumentException>(() => Downtime.Report(
            FactoryId, LineId, Guid.Empty, DowntimeReason.Mechanical, null, Operator, OpenedAt));
        Assert.Throws<ArgumentException>(() => Downtime.Report(
            FactoryId, LineId, MachineId, DowntimeReason.Mechanical, null, Guid.Empty, OpenedAt));
    }

    [Fact]
    public void Unknown_reason_is_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(() => Downtime.Report(
            FactoryId, LineId, MachineId, (DowntimeReason)99, null, Operator, OpenedAt));
    }

    [Fact]
    public void Local_time_is_rejected()
    {
        var local = new DateTimeOffset(2026, 12, 4, 11, 0, 0, TimeSpan.FromHours(3));

        Assert.Throws<ArgumentException>(() => Downtime.Report(
            FactoryId, LineId, MachineId, DowntimeReason.Mechanical, null, Operator, local));
    }

        // ---------- When a downtime began ----------

    private static readonly DateTimeOffset ReceivedAt = OpenedAt.AddMinutes(20);

    [Fact]
    public void A_report_that_waited_on_the_phone_keeps_the_moment_it_was_made()
    {
        Assert.Equal(OpenedAt, Downtime.OpenedAtFor(OpenedAt, ReceivedAt));
    }

    [Fact]
    public void A_moment_in_another_time_zone_is_kept_in_UTC()
    {
        var openedAt = Downtime.OpenedAtFor(OpenedAt.ToOffset(TimeSpan.FromHours(3)), ReceivedAt);

        Assert.Equal(OpenedAt, openedAt);
        Assert.Equal(TimeSpan.Zero, openedAt.Offset);
    }

    [Fact]
    public void Without_the_moment_the_server_received_it_counts()
    {
        Assert.Equal(ReceivedAt, Downtime.OpenedAtFor(null, ReceivedAt));
    }

    [Fact]
    public void A_moment_in_the_future_means_a_wrong_clock()
    {
        Assert.Equal(ReceivedAt, Downtime.OpenedAtFor(ReceivedAt.AddMinutes(1), ReceivedAt));
    }

    [Fact]
    public void A_moment_older_than_the_longest_wait_means_a_wrong_clock()
    {
        var oldest = ReceivedAt - Downtime.MaxReportDelay;

        Assert.Equal(oldest, Downtime.OpenedAtFor(oldest, ReceivedAt));
        Assert.Equal(ReceivedAt, Downtime.OpenedAtFor(oldest.AddMinutes(-1), ReceivedAt));
    }
    // ---------- StartWork: Open → InProgress ----------

    [Fact]
    public void Technician_takes_an_open_downtime()
    {
        var downtime = ReportDowntime();
        var startedAt = OpenedAt.AddMinutes(5);

        var error = downtime.StartWork(Technician, startedAt);

        Assert.Null(error);
        Assert.Equal(DowntimeStatus.InProgress, downtime.Status);
        Assert.True(downtime.IsActive);
        Assert.Equal(Technician, downtime.TechnicianId);
        Assert.Equal(startedAt, downtime.StartedAt);
    }

    [Fact]
    public void Second_technician_cannot_take_a_taken_downtime()
    {
        var downtime = TakenDowntime();

        var error = downtime.StartWork(OtherTechnician, OpenedAt.AddMinutes(6));

        Assert.Equal(DowntimeError.NotOpen, error);
        Assert.Equal(Technician, downtime.TechnicianId);
        Assert.Equal(OpenedAt.AddMinutes(5), downtime.StartedAt);
    }

    // ---------- Resolve: InProgress → Resolved ----------

    [Fact]
    public void Assigned_technician_resolves_the_downtime()
    {
        var downtime = TakenDowntime();
        var resolvedAt = OpenedAt.AddMinutes(35);

        var error = downtime.Resolve(Technician, "  Kalıp değiştirildi ", resolvedAt);

        Assert.Null(error);
        Assert.Equal(DowntimeStatus.Resolved, downtime.Status);
        Assert.False(downtime.IsActive);
        Assert.Equal(resolvedAt, downtime.ResolvedAt);
        Assert.Equal("Kalıp değiştirildi", downtime.ResolutionNote);
    }

    [Fact]
    public void Other_technician_cannot_resolve()
    {
        var downtime = TakenDowntime();

        var error = downtime.Resolve(OtherTechnician, null, OpenedAt.AddMinutes(35));

        Assert.Equal(DowntimeError.NotAssignedTechnician, error);
        Assert.Equal(DowntimeStatus.InProgress, downtime.Status);
        Assert.Null(downtime.ResolvedAt);
    }

    [Fact]
    public void Open_downtime_cannot_be_resolved_before_it_is_taken()
    {
        var downtime = ReportDowntime();

        var error = downtime.Resolve(Technician, null, OpenedAt.AddMinutes(10));

        Assert.Equal(DowntimeError.NotInProgress, error);
        Assert.Equal(DowntimeStatus.Open, downtime.Status);
    }

    // ---------- Cancel: Open → Cancelled ----------

    [Fact]
    public void Reporter_cancels_an_open_downtime_with_a_reason()
    {
        var downtime = ReportDowntime();
        var cancelledAt = OpenedAt.AddMinutes(1);

        var error = downtime.Cancel(Operator, canCancelAny: false, " Yanlış makine ", cancelledAt);

        Assert.Null(error);
        Assert.Equal(DowntimeStatus.Cancelled, downtime.Status);
        Assert.False(downtime.IsActive);
        Assert.Equal(Operator, downtime.CancelledById);
        Assert.Equal(cancelledAt, downtime.CancelledAt);
        Assert.Equal("Yanlış makine", downtime.CancellationReason);
    }

    [Fact]
    public void Reporter_cannot_cancel_after_a_technician_took_it()
    {
        var downtime = TakenDowntime();

        var error = downtime.Cancel(Operator, canCancelAny: false, "Vazgeçtim", OpenedAt.AddMinutes(6));

        Assert.Equal(DowntimeError.NotOpen, error);
        Assert.Equal(DowntimeStatus.InProgress, downtime.Status);
    }

    [Fact]
    public void Another_operator_cannot_cancel_someone_elses_downtime()
    {
        var downtime = ReportDowntime();

        var error = downtime.Cancel(OtherOperator, canCancelAny: false, "Yanlış", OpenedAt.AddMinutes(1));

        Assert.Equal(DowntimeError.NotAllowedToCancel, error);
        Assert.Equal(DowntimeStatus.Open, downtime.Status);
    }

    [Fact]
    public void Supervisor_can_cancel_any_open_downtime()
    {
        var downtime = ReportDowntime();

        var error = downtime.Cancel(Supervisor, canCancelAny: true, "Mükerrer bildirim", OpenedAt.AddMinutes(2));

        Assert.Null(error);
        Assert.Equal(DowntimeStatus.Cancelled, downtime.Status);
        Assert.Equal(Supervisor, downtime.CancelledById);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    public void Cancel_requires_a_reason(string reason)
    {
        var downtime = ReportDowntime();

        Assert.Throws<ArgumentException>(
            () => downtime.Cancel(Operator, canCancelAny: false, reason, OpenedAt.AddMinutes(1)));
        Assert.Equal(DowntimeStatus.Open, downtime.Status);
    }

    // ---------- Final states ----------

    [Fact]
    public void Resolved_downtime_cannot_change_any_more()
    {
        var downtime = ResolvedDowntime();
        var later = OpenedAt.AddHours(1);

        Assert.Equal(DowntimeError.NotOpen, downtime.StartWork(OtherTechnician, later));
        Assert.Equal(DowntimeError.NotInProgress, downtime.Resolve(Technician, null, later));
        Assert.Equal(DowntimeError.NotOpen, downtime.Cancel(Supervisor, canCancelAny: true, "Geç", later));
        Assert.Equal(DowntimeStatus.Resolved, downtime.Status);
    }

    [Fact]
    public void Cancelled_downtime_cannot_change_any_more()
    {
        var downtime = CancelledDowntime();
        var later = OpenedAt.AddHours(1);

        Assert.Equal(DowntimeError.NotOpen, downtime.StartWork(Technician, later));
        Assert.Equal(DowntimeError.NotInProgress, downtime.Resolve(Technician, null, later));
        Assert.Equal(DowntimeError.NotOpen, downtime.Cancel(Supervisor, canCancelAny: true, "Tekrar", later));
        Assert.Equal(DowntimeStatus.Cancelled, downtime.Status);
    }

    // ---------- Time ----------

    [Fact]
    public void Time_cannot_go_backwards()
    {
        var downtime = ReportDowntime();

        Assert.Throws<ArgumentException>(() => downtime.StartWork(Technician, OpenedAt.AddMinutes(-1)));

        var taken = TakenDowntime();
        Assert.Throws<ArgumentException>(() => taken.Resolve(Technician, null, OpenedAt.AddMinutes(4)));
    }
}