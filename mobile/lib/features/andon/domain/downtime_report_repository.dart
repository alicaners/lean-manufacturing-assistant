import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';

/// Reporting downtimes from this phone, with or without a network.
abstract interface class DowntimeReportRepository {
  /// Saves the report on the phone and queues it for the server, both at once.
  /// Needs no network: the outbox sends it as soon as it can.
  Future<ReportedDowntime> report({
    required String userId,
    required String machineId,
    required String machineName,
    required DowntimeReason reason,
    String? description,
  });

  /// The user's reports kept on this phone, newest first.
  /// Emits again whenever one of them changes, e.g. when the server accepts it.
  Stream<List<ReportedDowntime>> watchReports(String userId);

  /// Writes where the downtime stands on the server now, e.g. after cancelling it.
  Future<void> recordStatus(String localId, DowntimeStatus status);
}
