import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/forms/submit_state.dart';
import 'package:lean_assistant/core/offline/outbox_sync.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockOutboxSync extends Mock implements OutboxSync {}

const _press = LineMachine(
  id: 'm-1',
  factoryId: 'f-1',
  lineId: 'line-1',
  name: 'Pres 4',
  code: 'PR-04',
  qrCode: 'abcdefghijklmnopqrstuv',
);

/// Remembers the reports it is given; fails on request.
class _FakeReports implements DowntimeReportRepository {
  final List<({String machineId, DowntimeReason reason, String? description})>
  saved = [];
  final StreamController<List<ReportedDowntime>> list =
      StreamController.broadcast();
  bool failing = false;

  @override
  Future<ReportedDowntime> report({
    required String userId,
    required String machineId,
    required String machineName,
    required DowntimeReason reason,
    String? description,
  }) async {
    if (failing) throw Exception('Disk full');

    saved.add((machineId: machineId, reason: reason, description: description));
    return ReportedDowntime(
      localId: 'local-1',
      machineId: machineId,
      machineName: machineName,
      reason: reason,
      description: description,
      status: DowntimeStatus.open,
      syncState: DowntimeSyncState.pending,
      openedAt: DateTime.utc(2026, 12, 8, 14),
    );
  }

  @override
  Stream<List<ReportedDowntime>> watchReports(String userId) => list.stream;

  final Map<String, DowntimeStatus> recorded = {};

  @override
  Future<void> recordStatus(String localId, DowntimeStatus status) async {
    recorded[localId] = status;
  }
}

/// Answers a cancel and the questions about one downtime as the test sets;
/// nothing else is expected.
class _FakeAndon implements AndonRepository {
  Result<Downtime> cancelled = const Err(NetworkFailure());

  /// What the server says about each downtime; others cannot be reached.
  final Map<String, Result<Downtime>> onServer = {};
  final List<String> asked = [];

  @override
  Future<Result<Downtime>> cancel(
    String downtimeId, {
    required String reason,
  }) async => cancelled;

  @override
  Future<Result<Downtime>> downtime(String downtimeId) async {
    asked.add(downtimeId);
    return onServer[downtimeId] ?? const Err(NetworkFailure());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

void main() {
  late _FakeReports reports;
  late _MockOutboxSync sync;
  late _FakeAndon andon;
  late ReportDowntimeCubit cubit;

  setUp(() {
    reports = _FakeReports();
    sync = _MockOutboxSync();
    andon = _FakeAndon();
    when(() => sync.syncNow()).thenAnswer((_) async {});
    cubit = ReportDowntimeCubit(reports, sync, andon);
  });

  tearDown(() => cubit.close());

  test('can be sent only with a machine and a reason', () {
    expect(cubit.state.canSubmit, isFalse);

    cubit.chooseMachine(_press);
    expect(cubit.state.canSubmit, isFalse);

    cubit.chooseReason(DowntimeReason.electrical);
    expect(cubit.state.canSubmit, isTrue);
  });

  test(
    'saves the report, clears the form and asks the outbox to send',
    () async {
      cubit
        ..chooseMachine(_press)
        ..chooseReason(DowntimeReason.electrical);

      await cubit.submit(userId: 'user-1', description: '   ');

      expect(reports.saved.single.machineId, 'm-1');
      expect(reports.saved.single.reason, DowntimeReason.electrical);
      // A note of only spaces is no note.
      expect(reports.saved.single.description, isNull);

      expect(cubit.state.submit, isA<SubmitSucceeded>());
      expect(cubit.state.machine, isNull);
      expect(cubit.state.reason, isNull);
      verify(() => sync.syncNow()).called(1);
    },
  );

  test('keeps the form when the phone cannot save the report', () async {
    reports.failing = true;
    cubit
      ..chooseMachine(_press)
      ..chooseReason(DowntimeReason.material);

    await cubit.submit(userId: 'user-1');

    expect(cubit.state.submit, isA<SubmitFailed>());
    expect(cubit.state.machine, _press);
    expect(cubit.state.reason, DowntimeReason.material);
    verifyNever(() => sync.syncNow());
  });

  test('follows the reports of the user', () async {
    cubit.watch('user-1');

    final report = await reports.report(
      userId: 'user-1',
      machineId: 'm-1',
      machineName: 'Pres 4',
      reason: DowntimeReason.quality,
    );
    reports.list.add([report]);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.reports.single.machineName, 'Pres 4');
  });

  ReportedDowntime accepted() => ReportedDowntime(
    localId: 'local-1',
    serverId: 'd-1',
    machineId: 'm-1',
    machineName: 'Pres 4',
    reason: DowntimeReason.mechanical,
    status: DowntimeStatus.open,
    syncState: DowntimeSyncState.accepted,
    openedAt: DateTime.utc(2026, 12, 8, 14),
  );

  Downtime onServer(DowntimeStatus status) => Downtime(
    id: 'd-1',
    lineId: 'line-1',
    machineId: 'm-1',
    status: status,
    reason: DowntimeReason.mechanical,
    reportedById: 'user-1',
    openedAt: DateTime.utc(2026, 12, 8, 14),
  );

  test('cancels a report and keeps that on the phone', () async {
    andon.cancelled = Ok(onServer(DowntimeStatus.cancelled));

    final outcome = await cubit.cancel(
      accepted(),
      reason: 'Yanlışlıkla bildirildi',
    );

    expect(outcome, isA<ActionDone>());
    expect(reports.recorded['local-1'], DowntimeStatus.cancelled);
    expect(cubit.state.cancelling, isEmpty);
  });

  test(
    'learns that a technician took it when the cancel comes too late',
    () async {
      andon.cancelled = const Err(
        ConflictFailure(
          problem: {
            'downtime': {
              'id': 'd-1',
              'lineId': 'line-1',
              'machineId': 'm-1',
              'status': 'InProgress',
              'reason': 'Mechanical',
              'reportedById': 'user-1',
              'openedAt': '2026-12-08T14:00:00Z',
              'technicianId': 'tech-1',
              'startedAt': '2026-12-08T14:02:00Z',
            },
          },
        ),
      );

      final outcome = await cubit.cancel(
        accepted(),
        reason: 'Yanlışlıkla bildirildi',
      );

      expect(outcome, isA<ActionNoLongerPossible>());
      expect(reports.recorded['local-1'], DowntimeStatus.inProgress);
    },
  );

  test('asks the server where the unfinished reports stand', () async {
    andon.onServer['d-1'] = Ok(onServer(DowntimeStatus.resolved));
    final waiting = ReportedDowntime(
      localId: 'local-2',
      machineId: 'm-1',
      machineName: 'Pres 4',
      reason: DowntimeReason.mechanical,
      status: DowntimeStatus.open,
      syncState: DowntimeSyncState.pending,
      openedAt: DateTime.utc(2026, 12, 8, 15),
    );

    cubit.watch('user-1');
    reports.list.add([accepted(), waiting]);
    await pumpEventQueue();

    // Only the one the server has: the other is still on its way.
    expect(andon.asked, ['d-1']);
    expect(reports.recorded, {'local-1': DowntimeStatus.resolved});
  });

  test('asks only once while the page is open', () async {
    cubit.watch('user-1');
    reports.list
      ..add([accepted()])
      ..add([accepted()]);
    await pumpEventQueue();

    expect(andon.asked, ['d-1']);
    // Not reachable: the phone's copy stays as it was.
    expect(reports.recorded, isEmpty);
  });
}
