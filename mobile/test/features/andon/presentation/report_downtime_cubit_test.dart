import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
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
import 'package:lean_assistant/features/andon/presentation/report_downtime_state.dart';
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

/// A filled-in form, ready to send.
const _filled = ReportDowntimeState(
  machine: _press,
  reason: DowntimeReason.electrical,
);

/// A report the server accepted, still open.
ReportedDowntime _accepted() => ReportedDowntime(
  localId: 'local-1',
  serverId: 'd-1',
  machineId: 'm-1',
  machineName: 'Pres 4',
  reason: DowntimeReason.mechanical,
  status: DowntimeStatus.open,
  syncState: DowntimeSyncState.accepted,
  openedAt: DateTime.utc(2026, 12, 8, 14),
);

/// A report still waiting on the phone to be sent.
ReportedDowntime _waiting() => ReportedDowntime(
  localId: 'local-2',
  machineId: 'm-1',
  machineName: 'Pres 4',
  reason: DowntimeReason.mechanical,
  status: DowntimeStatus.open,
  syncState: DowntimeSyncState.pending,
  openedAt: DateTime.utc(2026, 12, 8, 15),
);

/// The downtime of [_accepted] as the server has it, in [status].
Downtime _onServer(DowntimeStatus status) => Downtime(
  id: 'd-1',
  lineId: 'line-1',
  machineId: 'm-1',
  status: status,
  reason: DowntimeReason.mechanical,
  reportedById: 'user-1',
  openedAt: DateTime.utc(2026, 12, 8, 14),
);

/// Remembers the reports it is given; fails on request.
class _FakeReports implements DowntimeReportRepository {
  final List<({String machineId, DowntimeReason reason, String? description})>
  saved = [];
  final StreamController<List<ReportedDowntime>> list =
      StreamController.broadcast();
  final Map<String, DowntimeStatus> recorded = {};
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
    return _waiting();
  }

  @override
  Stream<List<ReportedDowntime>> watchReports(String userId) => list.stream;

  @override
  Future<void> recordStatus(String localId, DowntimeStatus status) async {
    recorded[localId] = status;
  }
}

/// Answers a cancel and the questions about one downtime as the test sets;
/// nothing else is expected.
class _FakeAndon implements AndonRepository {
  Result<Downtime> cancelled = const Err(NetworkFailure());
  int cancelRequests = 0;

  /// What the server says about each downtime; others cannot be reached.
  final Map<String, Result<Downtime>> onServer = {};
  final List<String> asked = [];

  @override
  Future<Result<Downtime>> cancel(
    String downtimeId, {
    required String reason,
  }) async {
    cancelRequests++;
    return cancelled;
  }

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

  /// What the last cancel came to.
  DowntimeActionOutcome? outcome;

  setUp(() {
    reports = _FakeReports();
    sync = _MockOutboxSync();
    andon = _FakeAndon();
    outcome = null;
    when(() => sync.syncNow()).thenAnswer((_) async {});
  });

  ReportDowntimeCubit build() => ReportDowntimeCubit(reports, sync, andon);

  /// A state whose send button is in the given [submit] state.
  TypeMatcher<ReportDowntimeState> submitting(Matcher submit) =>
      isA<ReportDowntimeState>().having(
        (state) => state.submit,
        'submit',
        submit,
      );

  /// A state where the given reports have a cancel on its way.
  TypeMatcher<ReportDowntimeState> cancelling(Object ids) =>
      isA<ReportDowntimeState>().having(
        (state) => state.cancelling,
        'cancelling',
        ids,
      );

  group('the form', () {
    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'can be sent only with a machine and a reason',
      build: build,
      act: (cubit) => cubit
        ..chooseMachine(_press)
        ..chooseReason(DowntimeReason.electrical),
      expect: () => [
        isA<ReportDowntimeState>()
            .having((state) => state.machine, 'machine', _press)
            .having((state) => state.canSubmit, 'canSubmit', isFalse),
        isA<ReportDowntimeState>().having(
          (state) => state.canSubmit,
          'canSubmit',
          isTrue,
        ),
      ],
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'saves the report, clears the form and asks the outbox to send',
      build: build,
      seed: () => _filled,
      act: (cubit) => cubit.submit(userId: 'user-1', description: '   '),
      expect: () => [
        // The button waits while the phone saves it.
        submitting(isA<SubmitInProgress>())
            .having((state) => state.canSubmit, 'canSubmit', isFalse),
        // A clean form for the next downtime.
        submitting(isA<SubmitSucceeded>())
            .having((state) => state.machine, 'machine', isNull)
            .having((state) => state.reason, 'reason', isNull),
      ],
      verify: (_) {
        expect(reports.saved.single.machineId, 'm-1');
        expect(reports.saved.single.reason, DowntimeReason.electrical);
        // A note of only spaces is no note.
        expect(reports.saved.single.description, isNull);
        verify(() => sync.syncNow()).called(1);
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'a second tap while saving keeps one report',
      build: build,
      seed: () => _filled,
      act: (cubit) async {
        final first = cubit.submit(userId: 'user-1');
        final second = cubit.submit(userId: 'user-1');
        await (first, second).wait;
      },
      expect: () => [
        submitting(isA<SubmitInProgress>()),
        submitting(isA<SubmitSucceeded>()),
      ],
      verify: (_) {
        expect(reports.saved, hasLength(1));
        verify(() => sync.syncNow()).called(1);
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'keeps the form when the phone cannot save the report',
      setUp: () => reports.failing = true,
      build: build,
      seed: () => const ReportDowntimeState(
        machine: _press,
        reason: DowntimeReason.material,
      ),
      act: (cubit) => cubit.submit(userId: 'user-1'),
      expect: () => [
        submitting(isA<SubmitInProgress>()),
        submitting(isA<SubmitFailed>())
            .having((state) => state.machine, 'machine', _press)
            .having((state) => state.reason, 'reason', DowntimeReason.material),
      ],
      verify: (_) => verifyNever(() => sync.syncNow()),
    );
  });

  group('the list of reports', () {
    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'follows the reports of the user',
      build: build,
      act: (cubit) async {
        cubit.watch('user-1');
        reports.list.add([_waiting()]);
        await pumpEventQueue();
      },
      expect: () => [
        isA<ReportDowntimeState>().having(
          (state) => state.reports.single.syncState,
          'syncState',
          DowntimeSyncState.pending,
        ),
      ],
      // Not on the server yet: nothing to ask about.
      verify: (_) => expect(andon.asked, isEmpty),
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'asks the server where the unfinished reports stand',
      setUp: () =>
          andon.onServer['d-1'] = Ok(_onServer(DowntimeStatus.resolved)),
      build: build,
      act: (cubit) async {
        cubit.watch('user-1');
        reports.list.add([_accepted(), _waiting()]);
        await pumpEventQueue();
      },
      expect: () => [
        isA<ReportDowntimeState>().having(
          (state) => state.reports,
          'reports',
          hasLength(2),
        ),
      ],
      verify: (_) {
        // Only the one the server has: the other is still on its way.
        expect(andon.asked, ['d-1']);
        expect(reports.recorded, {'local-1': DowntimeStatus.resolved});
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'asks only once while the page is open',
      build: build,
      act: (cubit) async {
        cubit.watch('user-1');
        reports.list
          ..add([_accepted()])
          ..add([_accepted()]);
        await pumpEventQueue();
      },
      expect: () => [isA<ReportDowntimeState>(), isA<ReportDowntimeState>()],
      verify: (_) {
        expect(andon.asked, ['d-1']);
        // Not reachable: the phone's copy stays as it was.
        expect(reports.recorded, isEmpty);
      },
    );
  });

  group('cancelling', () {
    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'cancels a report and keeps that on the phone',
      setUp: () => andon.cancelled = Ok(_onServer(DowntimeStatus.cancelled)),
      build: build,
      act: (cubit) async => outcome = await cubit.cancel(
        _accepted(),
        reason: 'Yanlışlıkla bildirildi',
      ),
      expect: () => [
        // Its button waits while the cancel is on its way.
        cancelling({'local-1'}),
        cancelling(isEmpty),
      ],
      verify: (_) {
        expect(outcome, isA<ActionDone>());
        expect(reports.recorded['local-1'], DowntimeStatus.cancelled);
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'a second tap while cancelling sends nothing',
      setUp: () => andon.cancelled = Ok(_onServer(DowntimeStatus.cancelled)),
      build: build,
      act: (cubit) async {
        final first = cubit.cancel(_accepted(), reason: 'Yanlışlıkla');
        outcome = await cubit.cancel(_accepted(), reason: 'Yanlışlıkla');
        await first;
      },
      expect: () => [
        cancelling({'local-1'}),
        cancelling(isEmpty),
      ],
      verify: (_) {
        expect(outcome, isA<ActionIgnored>());
        expect(andon.cancelRequests, 1);
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'learns that a technician took it when the cancel comes too late',
      setUp: () => andon.cancelled = const Err(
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
      ),
      build: build,
      act: (cubit) async => outcome = await cubit.cancel(
        _accepted(),
        reason: 'Yanlışlıkla bildirildi',
      ),
      expect: () => [
        cancelling({'local-1'}),
        cancelling(isEmpty),
      ],
      verify: (_) {
        expect(outcome, isA<ActionNoLongerPossible>());
        expect(reports.recorded['local-1'], DowntimeStatus.inProgress);
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'does not keep a cancel for later when there is no network',
      // The fake answers a cancel with NetworkFailure unless told otherwise.
      build: build,
      act: (cubit) async => outcome = await cubit.cancel(
        _accepted(),
        reason: 'Yanlışlıkla bildirildi',
      ),
      expect: () => [
        cancelling({'local-1'}),
        cancelling(isEmpty),
      ],
      verify: (_) {
        expect(
          outcome,
          isA<ActionFailed>().having(
            (failed) => failed.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        );
        // The phone's copy stays as it was: still open.
        expect(reports.recorded, isEmpty);
      },
    );

    blocTest<ReportDowntimeCubit, ReportDowntimeState>(
      'cannot cancel a report that has not reached the server',
      build: build,
      act: (cubit) async => outcome = await cubit.cancel(
        _waiting(),
        reason: 'Yanlışlıkla bildirildi',
      ),
      expect: () => <ReportDowntimeState>[],
      verify: (_) {
        expect(outcome, isA<ActionIgnored>());
        expect(andon.cancelRequests, 0);
      },
    );
  });
}
