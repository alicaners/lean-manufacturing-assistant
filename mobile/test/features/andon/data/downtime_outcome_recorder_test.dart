import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/features/andon/data/downtime_outcome_recorder.dart';
import 'package:lean_assistant/features/andon/data/local_downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:mocktail/mocktail.dart';

class _MockOutboxSender extends Mock implements OutboxSender {}

void main() {
  late AppDatabase database;
  late OutboxStore outbox;
  late LocalDowntimeReportRepository reports;
  late DowntimeOutcomeRecorder recorder;
  final now = DateTime.utc(2026, 12, 8, 9);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(database);
    reports = LocalDowntimeReportRepository(
      database,
      outbox,
      () => now,
      () => 'local-1',
    );
    recorder = DowntimeOutcomeRecorder(database, _MockOutboxSender());
  });

  tearDown(() => database.close());

  /// Reports a downtime and returns its queued operation, as the sender hands it over.
  Future<OutboxOperation> reportAndTakeOperation() async {
    await reports.report(
      userId: 'user-1',
      machineId: 'machine-1',
      machineName: 'Pres 4',
      reason: DowntimeReason.electrical,
    );
    return (await outbox.nextDue('user-1', now))!;
  }

  Future<ReportedDowntime> theReport() async =>
      (await reports.watchReports('user-1').first).single;

  test('marks the report accepted with the id the server gave', () async {
    final operation = await reportAndTakeOperation();

    await recorder.record(
      OutboxAccepted(operation, {'id': 'server-1', 'status': 'Open'}),
    );

    final report = await theReport();
    expect(report.syncState, DowntimeSyncState.accepted);
    expect(report.serverId, 'server-1');
    expect(report.status, DowntimeStatus.open);
  });

  test(
    'marks the report rejected when the machine already has a downtime',
    () async {
      final operation = await reportAndTakeOperation();

      await recorder.record(OutboxRejected(operation, const ConflictFailure()));

      final report = await theReport();
      expect(report.syncState, DowntimeSyncState.rejected);
      expect(report.rejection, DowntimeRejection.alreadyActive);
    },
  );

  test(
    'leaves the report alone for an operation about something else',
    () async {
      final operation = await reportAndTakeOperation();

      await recorder.record(
        OutboxAccepted(
          operation.copyWith(path: '/api/downtimes/server-1/start'),
          null,
        ),
      );

      expect((await theReport()).syncState, DowntimeSyncState.pending);
    },
  );
}
