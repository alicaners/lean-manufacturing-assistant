import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/features/andon/data/local_downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';

void main() {
  late AppDatabase database;
  late OutboxStore outbox;
  late LocalDowntimeReportRepository reports;
  late DateTime now;
  late int lastId;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(database);
    now = DateTime.utc(2026, 12, 8, 9);
    lastId = 0;
    reports = LocalDowntimeReportRepository(
      database,
      outbox,
      () => now,
      () => 'local-${++lastId}',
    );
  });

  tearDown(() => database.close());

  Future<ReportedDowntime> reportPress({String userId = 'user-1'}) {
    return reports.report(
      userId: userId,
      machineId: 'machine-1',
      machineName: 'Pres 4',
      reason: DowntimeReason.mechanical,
      description: 'Kalıp sıkıştı',
    );
  }

  test(
    'keeps the report on the phone and queues it under the same id',
    () async {
      final reported = await reportPress();

      expect(reported.localId, 'local-1');
      expect(reported.syncState, DowntimeSyncState.pending);

      final operation = await outbox.nextDue('user-1', now);
      expect(operation, isNotNull);
      expect(operation!.operationId, 'local-1');
      expect(operation.entityId, 'local-1');
      expect(operation.method, 'POST');
      expect(operation.path, '/api/downtimes');
      expect(jsonDecode(operation.body!), {
        'machineId': 'machine-1',
        'reason': 'Mechanical',
        'description': 'Kalıp sıkıştı',
        'reportedAt': '2026-12-08T09:00:00.000Z',
      });
    },
  );

  test(
    'keeps neither the report nor its queue entry if one cannot be written',
    () async {
      // An operation already holds the id the next report will get, so queuing it fails.
      await outbox.enqueue(
        operationId: 'local-1',
        userId: 'user-1',
        method: 'POST',
        path: '/api/other',
        now: now,
      );

      await expectLater(reportPress(), throwsA(anything));

      expect(await database.select(database.localDowntimes).get(), isEmpty);
    },
  );

  test('lists only the reports of the user, newest first', () async {
    await reportPress();
    now = now.add(const Duration(minutes: 5));
    await reportPress();
    await reportPress(userId: 'user-2');

    final list = await reports.watchReports('user-1').first;

    expect(list.map((report) => report.localId), ['local-2', 'local-1']);
  });

  test('records where the downtime stands on the server', () async {
    await reportPress();

    await reports.recordStatus('local-1', DowntimeStatus.cancelled);

    final list = await reports.watchReports('user-1').first;
    expect(list.single.status, DowntimeStatus.cancelled);
  });
}
