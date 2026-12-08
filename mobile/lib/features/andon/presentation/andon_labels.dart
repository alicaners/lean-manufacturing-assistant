import 'package:flutter/material.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';

extension DowntimeReasonLabel on DowntimeReason {
  /// The reason's name in the user's language.
  String label(AppLocalizations l10n) => switch (this) {
    DowntimeReason.mechanical => l10n.reasonMechanical,
    DowntimeReason.electrical => l10n.reasonElectrical,
    DowntimeReason.material => l10n.reasonMaterial,
    DowntimeReason.quality => l10n.reasonQuality,
  };

  IconData get icon => switch (this) {
    DowntimeReason.mechanical => Icons.build_outlined,
    DowntimeReason.electrical => Icons.electrical_services_outlined,
    DowntimeReason.material => Icons.inventory_2_outlined,
    DowntimeReason.quality => Icons.fact_check_outlined,
  };
}

extension DowntimeSyncStateLabel on DowntimeSyncState {
  String label(AppLocalizations l10n) => switch (this) {
    DowntimeSyncState.pending => l10n.syncStatePending,
    DowntimeSyncState.accepted => l10n.syncStateAccepted,
    DowntimeSyncState.rejected => l10n.syncStateRejected,
  };

  IconData get icon => switch (this) {
    DowntimeSyncState.pending => Icons.cloud_queue,
    DowntimeSyncState.accepted => Icons.cloud_done_outlined,
    DowntimeSyncState.rejected => Icons.error_outline,
  };
}

extension DowntimeRejectionLabel on DowntimeRejection {
  /// Why the server refused the report, in the user's language.
  String label(AppLocalizations l10n) => switch (this) {
    DowntimeRejection.alreadyActive => l10n.rejectionAlreadyActive,
    DowntimeRejection.notAllowed => l10n.rejectionNotAllowed,
    DowntimeRejection.machineNotFound => l10n.rejectionMachineNotFound,
    DowntimeRejection.invalid => l10n.rejectionInvalid,
  };
}
