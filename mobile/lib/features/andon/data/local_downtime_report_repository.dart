import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:uuid/uuid.dart';

/// [DowntimeReportRepository] on the local database and the outbox.
@LazySingleton(as: DowntimeReportRepository)
class LocalDowntimeReportRepository implements DowntimeReportRepository {
  LocalDowntimeReportRepository(
    this._database,
    this._outbox,
    this._now,
    this._newId,
  );

  @factoryMethod
  factory LocalDowntimeReportRepository.withSystemClock(
    AppDatabase database,
    OutboxStore outbox,
  ) => LocalDowntimeReportRepository(
    database,
    outbox,
    () => DateTime.now().toUtc(),
    const Uuid().v4,
  );

  /// Where reports are sent. Outbox entries for this path are reports.
  static const String reportPath = '/api/downtimes';

  /// How many of the user's latest reports the list shows.
  static const int listLimit = 20;

  final AppDatabase _database;
  final OutboxStore _outbox;
  final DateTime Function() _now;
  final String Function() _newId;

  @override
  Future<ReportedDowntime> report({
    required String userId,
    required String machineId,
    required String machineName,
    required DowntimeReason reason,
    String? description,
  }) async {
    // One id for the record and its operation: the result of sending finds the record by it.
    final localId = _newId();
    final openedAt = _now();

    // Both are kept or neither: a report is never on the phone without being
    // on its way to the server, and never on its way without being on the phone.
    await _database.transaction(() async {
      await _database
          .into(_database.localDowntimes)
          .insert(
            LocalDowntimesCompanion.insert(
              localId: localId,
              userId: userId,
              machineId: machineId,
              machineName: machineName,
              reason: reason,
              description: Value(description),
              openedAt: openedAt,
            ),
          );
      await _outbox.enqueue(
        operationId: localId,
        userId: userId,
        method: 'POST',
        path: reportPath,
        now: openedAt,
        body: jsonEncode({
          'machineId': machineId,
          'reason': reason.apiName,
          'description': description,
          // The moment it was reported here: it may wait for the network,
          // and the server dates the downtime from it.
          'reportedAt': openedAt.toUtc().toIso8601String(),
        }),
        entityId: localId,
      );
    });

    return ReportedDowntime(
      localId: localId,
      machineId: machineId,
      machineName: machineName,
      reason: reason,
      description: description,
      status: DowntimeStatus.open,
      syncState: DowntimeSyncState.pending,
      openedAt: openedAt,
    );
  }

  @override
  Stream<List<ReportedDowntime>> watchReports(String userId) {
    final query = _database.select(_database.localDowntimes)
      ..where((downtime) => downtime.userId.equals(userId))
      ..orderBy([(downtime) => OrderingTerm.desc(downtime.openedAt)])
      ..limit(listLimit);

    return query.watch().map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<void> recordStatus(String localId, DowntimeStatus status) {
    return (_database.update(_database.localDowntimes)
          ..where((downtime) => downtime.localId.equals(localId)))
        .write(LocalDowntimesCompanion(status: Value(status)));
  }

  static ReportedDowntime _toDomain(LocalDowntime row) => ReportedDowntime(
    localId: row.localId,
    serverId: row.serverId,
    machineId: row.machineId,
    machineName: row.machineName,
    reason: row.reason,
    description: row.description,
    status: row.status,
    syncState: row.syncState,
    openedAt: row.openedAt,
    rejection: DowntimeRejection.values.asNameMap()[row.rejectionReason],
  );
}
