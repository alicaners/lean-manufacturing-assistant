namespace LeanAssistant.Domain.Andon;

/// <summary>
/// Measures over many downtimes. The definitions are in docs/business-rules.md, section 3.3;
/// reports that compute them in the database must give the same results.
/// </summary>
public static class DowntimeMetrics
{
    /// <summary>
    /// MTTR (mean time to repair): the average repair time of resolved downtimes.
    /// Cancelled and still active downtimes are left out. Empty when nothing was resolved.
    /// </summary>
    public static TimeSpan? MeanTimeToRepair(IEnumerable<Downtime> downtimes)
    {
        ArgumentNullException.ThrowIfNull(downtimes);

        var repairTimes = downtimes
            .Where(downtime => downtime.Status == DowntimeStatus.Resolved)
            .Select(downtime => downtime.RepairTime!.Value)
            .ToList();

        if (repairTimes.Count == 0)
        {
            return null;
        }

        var averageTicks = repairTimes.Average(time => time.Ticks);
        return TimeSpan.FromTicks((long)Math.Round(averageTicks));
    }
}