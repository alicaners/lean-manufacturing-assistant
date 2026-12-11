import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_live_updates.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';

final _press = Downtime(
  id: 'd-1',
  lineId: 'line-1',
  machineId: 'm-1',
  status: DowntimeStatus.open,
  reason: DowntimeReason.mechanical,
  reportedById: 'u-1',
  openedAt: DateTime.utc(2026, 12, 8, 9),
);

final _paint = Downtime(
  id: 'd-2',
  lineId: 'line-1',
  machineId: 'm-2',
  status: DowntimeStatus.open,
  reason: DowntimeReason.material,
  reportedById: 'u-2',
  openedAt: DateTime.utc(2026, 12, 8, 10),
);

const _pressName = PlantMachine(
  id: 'm-1',
  name: 'Pres 1',
  code: 'PRS-01',
  lineName: 'Pres Hattı 1',
);

/// The press downtime once [technicianId] took it, in the given [status].
Downtime _takenBy(String technicianId, DowntimeStatus status) => Downtime(
  id: _press.id,
  lineId: _press.lineId,
  machineId: _press.machineId,
  status: status,
  reason: _press.reason,
  reportedById: _press.reportedById,
  openedAt: _press.openedAt,
  technicianId: technicianId,
  startedAt: DateTime.utc(2026, 12, 8, 9, 5),
);

/// The server's 409 answer, with the downtime as it stands now.
ConflictFailure _conflict({required String status, String? technicianId}) =>
    ConflictFailure(
      problem: {
        'downtime': {
          'id': 'd-1',
          'lineId': 'line-1',
          'machineId': 'm-1',
          'status': status,
          'reason': 'Mechanical',
          'reportedById': 'u-1',
          'openedAt': '2026-12-08T09:00:00Z',
          'technicianId': ?technicianId,
          if (technicianId != null) 'startedAt': '2026-12-08T09:04:00Z',
        },
      },
    );

/// Answers with whatever the test sets, and counts what was asked.
class _FakeAndon implements AndonRepository {
  Result<List<Downtime>> downtimes = Ok([_press]);
  Result<Map<String, PlantMachine>> machines = const Ok({'m-1': _pressName});

  /// When set, the next list request waits until the test completes it.
  Completer<Result<List<Downtime>>>? held;
  int listRequests = 0;

  /// What the server answers to a take and a resolve.
  Result<Downtime> taken = const Err(NetworkFailure());
  Result<Downtime> resolved = const Err(NetworkFailure());
  int takeRequests = 0;

  @override
  Future<Result<List<Downtime>>> activeDowntimes() {
    listRequests++;
    final waiting = held;
    held = null;
    return waiting?.future ?? Future.value(downtimes);
  }

  @override
  Future<Result<Map<String, PlantMachine>>> plantMachines(
    String factoryId,
  ) async => machines;

  @override
  Future<Result<Downtime>> take(String downtimeId) async {
    takeRequests++;
    return taken;
  }

  @override
  Future<Result<Downtime>> resolve(String downtimeId, {String? note}) async =>
      resolved;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

/// Live news the test sends by hand.
class _FakeLiveUpdates implements AndonLiveUpdates {
  final StreamController<void> news = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => news.stream;
}

/// A state with the given status that shows the given downtimes, in order.
TypeMatcher<ActiveDowntimesState> _shows(
  ActiveDowntimesStatus status, [
  List<String> ids = const [],
]) => isA<ActiveDowntimesState>()
    .having((state) => state.status, 'status', status)
    .having(
      (state) => [for (final downtime in state.downtimes) downtime.id],
      'downtimes',
      ids,
    );

const _loading = ActiveDowntimesStatus.loading;
const _ready = ActiveDowntimesStatus.ready;
const _failed = ActiveDowntimesStatus.failed;

void main() {
  late _FakeAndon andon;
  late _FakeLiveUpdates live;

  /// What the last take or resolve came to.
  DowntimeActionOutcome? outcome;

  setUp(() {
    andon = _FakeAndon();
    live = _FakeLiveUpdates();
    outcome = null;
  });

  ActiveDowntimesCubit build() => ActiveDowntimesCubit(andon, live);

  /// The list on screen with the press downtime, ready to act on.
  ActiveDowntimesState withPress() => ActiveDowntimesState(
    status: _ready,
    downtimes: [_press],
    machines: const {'m-1': _pressName},
  );

  group('loading', () {
    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'loads the active downtimes with the names of their machines',
      build: build,
      act: (cubit) => cubit.load('f-1'),
      // The page opens in "loading" already, so the first state is the answer.
      expect: () => [
        _shows(_ready, ['d-1']).having(
          (state) => state.machines['m-1']?.name,
          'machine name',
          'Pres 1',
        ),
      ],
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'shows the downtimes even when the machine names cannot be read',
      setUp: () => andon.machines = const Err(ServerFailure()),
      build: build,
      act: (cubit) => cubit.load('f-1'),
      expect: () => [
        _shows(_ready, [
          'd-1',
        ]).having((state) => state.machines, 'machines', isEmpty),
      ],
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'tells why the downtimes could not be loaded',
      setUp: () => andon.downtimes = const Err(NetworkFailure()),
      build: build,
      act: (cubit) => cubit.load('f-1'),
      expect: () => [
        _shows(_failed)
            .having((state) => state.failure, 'failure', isA<NetworkFailure>()),
      ],
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'goes back to loading on a retry',
      build: build,
      seed: () => const ActiveDowntimesState(
        status: _failed,
        failure: NetworkFailure(),
      ),
      act: (cubit) => cubit.load('f-1'),
      expect: () => [
        _shows(_loading),
        _shows(_ready, ['d-1']),
      ],
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'keeps the list on screen when a refresh fails',
      setUp: () => andon.downtimes = const Err(NetworkFailure()),
      build: build,
      seed: withPress,
      act: (cubit) => cubit.refresh(),
      // Nothing changes: a list a moment old beats an empty screen.
      expect: () => <ActiveDowntimesState>[],
      verify: (_) => expect(andon.listRequests, 1),
    );
  });

  group('live news', () {
    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'refreshes the list when the hub says a downtime changed',
      build: build,
      act: (cubit) async {
        await cubit.load('f-1');
        andon.downtimes = Ok([_press, _paint]);

        live.news.add(null);
        await pumpEventQueue();
      },
      expect: () => [
        _shows(_ready, ['d-1']),
        _shows(_ready, ['d-1', 'd-2']),
      ],
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'loads again on news from the hub when the first load failed',
      setUp: () => andon.downtimes = const Err(NetworkFailure()),
      build: build,
      act: (cubit) async {
        await cubit.load('f-1');
        andon.downtimes = Ok([_press]);

        live.news.add(null);
        await pumpEventQueue();
      },
      expect: () => [
        _shows(_failed),
        _shows(_loading),
        _shows(_ready, ['d-1']).having(
          (state) => state.machines['m-1']?.name,
          'machine name',
          'Pres 1',
        ),
      ],
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'does not miss news that comes while the list loads',
      build: build,
      act: (cubit) async {
        final firstAnswer = andon.held = Completer();
        final loading = cubit.load('f-1');

        // A downtime is reported while the list is on its way, and the
        // answer was made before it: it does not have the new downtime.
        live.news.add(null);
        await pumpEventQueue();
        andon.downtimes = Ok([_press, _paint]);
        firstAnswer.complete(Ok([_press]));

        await loading;
        await pumpEventQueue();
      },
      expect: () => [
        _shows(_ready, ['d-1']),
        _shows(_ready, ['d-1', 'd-2']),
      ],
    );
  });

  group('taking and resolving', () {
    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'a take shows the downtime as taken at once',
      setUp: () =>
          andon.taken = Ok(_takenBy('tech-1', DowntimeStatus.inProgress)),
      build: build,
      seed: withPress,
      act: (cubit) async => outcome = await cubit.take('d-1', userId: 'tech-1'),
      expect: () => [
        // The button waits while the request is on its way.
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', {'d-1'}),
        _shows(_ready, ['d-1'])
            .having(
              (state) => state.downtimes.single.technicianId,
              'technician',
              'tech-1',
            )
            .having((state) => state.busy, 'busy', isEmpty),
      ],
      verify: (_) => expect(outcome, isA<ActionDone>()),
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'a second tap while the take is on its way sends nothing',
      setUp: () =>
          andon.taken = Ok(_takenBy('tech-1', DowntimeStatus.inProgress)),
      build: build,
      seed: withPress,
      act: (cubit) async {
        final first = cubit.take('d-1', userId: 'tech-1');
        outcome = await cubit.take('d-1', userId: 'tech-1');
        await first;
      },
      expect: () => [
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', {'d-1'}),
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', isEmpty),
      ],
      verify: (_) {
        expect(outcome, isA<ActionIgnored>());
        expect(andon.takeRequests, 1);
      },
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'tells when another technician took it first, and refreshes',
      setUp: () => andon
        ..taken = Err(_conflict(status: 'InProgress', technicianId: 'tech-2'))
        ..downtimes = Ok([_takenBy('tech-2', DowntimeStatus.inProgress)]),
      build: build,
      seed: withPress,
      act: (cubit) async {
        outcome = await cubit.take('d-1', userId: 'tech-1');
        await pumpEventQueue();
      },
      expect: () => [
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', {'d-1'}),
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', isEmpty),
        // The refreshed list shows who has it.
        _shows(_ready, ['d-1']).having(
          (state) => state.downtimes.single.technicianId,
          'technician',
          'tech-2',
        ),
      ],
      verify: (_) => expect(outcome, isA<ActionTakenByOther>()),
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'tells when the downtime was cancelled meanwhile, and refreshes',
      setUp: () => andon
        ..taken = Err(_conflict(status: 'Cancelled'))
        ..downtimes = const Ok([]),
      build: build,
      seed: withPress,
      act: (cubit) async {
        outcome = await cubit.take('d-1', userId: 'tech-1');
        await pumpEventQueue();
      },
      expect: () => [
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', {'d-1'}),
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', isEmpty),
        _shows(_ready),
      ],
      verify: (_) => expect(outcome, isA<ActionNoLongerPossible>()),
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'says why a take did not reach the server, without refreshing',
      // The fake answers a take with NetworkFailure unless told otherwise.
      build: build,
      seed: withPress,
      act: (cubit) async {
        outcome = await cubit.take('d-1', userId: 'tech-1');
        await pumpEventQueue();
      },
      expect: () => [
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', {'d-1'}),
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', isEmpty),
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
        expect(andon.listRequests, 0);
      },
    );

    blocTest<ActiveDowntimesCubit, ActiveDowntimesState>(
      'a resolved downtime leaves the list',
      setUp: () =>
          andon.resolved = Ok(_takenBy('tech-1', DowntimeStatus.resolved)),
      build: build,
      seed: withPress,
      act: (cubit) async => outcome = await cubit.resolve(
        'd-1',
        userId: 'tech-1',
        note: 'Kalıp değişti',
      ),
      expect: () => [
        _shows(_ready, ['d-1']).having((state) => state.busy, 'busy', {'d-1'}),
        _shows(_ready),
      ],
      verify: (_) => expect(outcome, isA<ActionDone>()),
    );
  });
}
