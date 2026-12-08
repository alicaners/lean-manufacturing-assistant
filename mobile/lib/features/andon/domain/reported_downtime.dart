import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';

/// A downtime reported on this phone, as the screens show it.
class ReportedDowntime {
  const ReportedDowntime({
    required this.localId,
    required this.machineId,
    required this.machineName,
    required this.reason,
    required this.status,
    required this.syncState,
    required this.openedAt,
    this.serverId,
    this.description,
    this.rejection,
  });

  final String localId;

  /// Empty until the server has accepted the report.
  final String? serverId;

  final String machineId;
  final String machineName;
  final DowntimeReason reason;
  final String? description;
  final DowntimeStatus status;
  final DowntimeSyncState syncState;
  final DateTime openedAt;

  /// Why the server refused it; set only when [syncState] is rejected.
  final DowntimeRejection? rejection;
}
