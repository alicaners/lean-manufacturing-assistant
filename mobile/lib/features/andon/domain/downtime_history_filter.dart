import 'package:lean_assistant/features/andon/domain/downtime_status.dart';

/// How far back the downtime history goes.
enum HistoryPeriod {
  lastWeek(Duration(days: 7)),
  lastMonth(Duration(days: 30));

  const HistoryPeriod(this.length);

  final Duration length;
}

/// What the downtime history is narrowed down to.
class DowntimeHistoryFilter {
  const DowntimeHistoryFilter({
    this.status,
    this.machineId,
    this.period = HistoryPeriod.lastWeek,
  });

  /// Only downtimes in this state; null means every state.
  final DowntimeStatus? status;

  /// Only this machine's downtimes; null means every machine.
  final String? machineId;

  final HistoryPeriod period;

  DowntimeHistoryFilter withStatus(DowntimeStatus? status) =>
      DowntimeHistoryFilter(
        status: status,
        machineId: machineId,
        period: period,
      );

  DowntimeHistoryFilter withMachine(String? machineId) => DowntimeHistoryFilter(
    status: status,
    machineId: machineId,
    period: period,
  );

  DowntimeHistoryFilter withPeriod(HistoryPeriod period) =>
      DowntimeHistoryFilter(
        status: status,
        machineId: machineId,
        period: period,
      );
}
