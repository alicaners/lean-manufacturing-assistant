import 'dart:async';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/features/andon/data/local_downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';

/// Writes what the server answered to a report into its local record:
/// accepted with the server's id, or rejected with the reason.
@lazySingleton
class DowntimeOutcomeRecorder {
  DowntimeOutcomeRecorder(this._database, this._sender);

  final AppDatabase _database;
  final OutboxSender _sender;
  StreamSubscription<OutboxOutcome>? _subscription;

  /// Starts following the outbox. Called once when the app starts.
  void start() {
    _subscription ??= _sender.outcomes.listen(
      (outcome) => unawaited(record(outcome)),
    );
  }

  Future<void> record(OutboxOutcome outcome) async {
    final operation = outcome.operation;
    final localId = operation.entityId;

    // Only a report has a record on this phone; other operations are not ours.
    if (operation.path != LocalDowntimeReportRepository.reportPath ||
        localId == null) {
      return;
    }

    final changes = switch (outcome) {
      OutboxAccepted(:final response) => _accepted(response),
      OutboxRejected(:final failure) => _rejected(failure),
    };

    await (_database.update(
      _database.localDowntimes,
    )..where((downtime) => downtime.localId.equals(localId))).write(changes);
  }

  static LocalDowntimesCompanion _accepted(Object? response) {
    if (response case {'id': final String id, 'status': final String status}) {
      return LocalDowntimesCompanion(
        serverId: Value(id),
        status: Value(DowntimeStatus.parse(status)),
        syncState: const Value(DowntimeSyncState.accepted),
      );
    }

    // Accepted all the same; the answer just did not carry the downtime.
    return const LocalDowntimesCompanion(
      syncState: Value(DowntimeSyncState.accepted),
    );
  }

  static LocalDowntimesCompanion _rejected(Failure failure) {
    final rejection = switch (failure) {
      ConflictFailure() => DowntimeRejection.alreadyActive,
      ForbiddenFailure() => DowntimeRejection.notAllowed,
      NotFoundFailure() => DowntimeRejection.machineNotFound,
      // The sender rejects only the failures above and validation errors.
      _ => DowntimeRejection.invalid,
    };

    return LocalDowntimesCompanion(
      syncState: const Value(DowntimeSyncState.rejected),
      rejectionReason: Value(rejection.name),
    );
  }
}
