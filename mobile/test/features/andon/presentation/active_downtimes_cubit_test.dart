import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/cursor_page.dart';
import 'package:lean_assistant/features/andon/domain/andon_live_updates.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/domain/repair_time_summary.dart';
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

const _pressName = PlantMachine(
  id: 'm-1',
  name: 'Pres 1',
  code: 'PRS-01',
  lineName: 'Pres Hattı 1',
);

/// Answers with whatever the test sets.
class _FakeAndon implements AndonRepository {
  Result<List<Downtime>> downtimes = Ok([_press]);
  Result<Map<String, PlantMachine>> machines = const Ok({'m-1': _pressName});

  @override
  Future<Result<List<Downtime>>> activeDowntimes() async => downtimes;

  @override
  Future<Result<Map<String, PlantMachine>>> plantMachines(
    String factoryId,
  ) async => machines;

  @override
  Future<Result<Downtime>> downtime(String downtimeId) =>
      throw UnimplementedError();

  @override
  Future<Result<CursorPage<Downtime>>> history(
    DowntimeHistoryFilter filter, {
    required DateTime since,
    String? cursor,
  }) => throw UnimplementedError();

  @override
  Future<Result<RepairTimeSummary>> repairTimes({
    required DateTime from,
    required DateTime to,
    String? machineId,
  }) => throw UnimplementedError();

  /// What the server answers to a take and a resolve.
  Result<Downtime> taken = const Err(NetworkFailure());
  Result<Downtime> resolved = const Err(NetworkFailure());

  @override
  Future<Result<Downtime>> take(String downtimeId) async => taken;

  @override
  Future<Result<Downtime>> resolve(String downtimeId, {String? note}) async =>
      resolved;

  @override
  Future<Result<Downtime>> cancel(
    String downtimeId, {
    required String reason,
  }) => throw UnimplementedError();
}

/// Live news the test sends by hand.
class _FakeLiveUpdates implements AndonLiveUpdates {
  final StreamController<void> news = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => news.stream;
}

void main() {
  late _FakeAndon andon;
  late _FakeLiveUpdates live;
  late ActiveDowntimesCubit cubit;

  setUp(() {
    andon = _FakeAndon();
    live = _FakeLiveUpdates();
    cubit = ActiveDowntimesCubit(andon, live);
  });

  tearDown(() => cubit.close());

  test('loads the active downtimes with the names of their machines', () async {
    await cubit.load('f-1');

    expect(cubit.state.status, ActiveDowntimesStatus.ready);
    expect(cubit.state.downtimes, [_press]);
    expect(cubit.state.machines['m-1']?.name, 'Pres 1');
  });

  test(
    'shows the downtimes even when the machine names cannot be read',
    () async {
      andon.machines = const Err(ServerFailure());

      await cubit.load('f-1');

      expect(cubit.state.status, ActiveDowntimesStatus.ready);
      expect(cubit.state.downtimes, [_press]);
      expect(cubit.state.machines, isEmpty);
    },
  );

  test('tells why the downtimes could not be loaded', () async {
    andon.downtimes = const Err(NetworkFailure());

    await cubit.load('f-1');

    expect(cubit.state.status, ActiveDowntimesStatus.failed);
    expect(cubit.state.failure, isA<NetworkFailure>());
  });

  test('keeps the list on screen when a refresh fails', () async {
    await cubit.load('f-1');
    andon.downtimes = const Err(NetworkFailure());

    await cubit.refresh();

    expect(cubit.state.status, ActiveDowntimesStatus.ready);
    expect(cubit.state.downtimes, [_press]);
    expect(cubit.state.machines['m-1']?.name, 'Pres 1');
  });

  test('refreshes the list when the hub says a downtime changed', () async {
    await cubit.load('f-1');
    final paint = Downtime(
      id: 'd-2',
      lineId: 'line-1',
      machineId: 'm-2',
      status: DowntimeStatus.open,
      reason: DowntimeReason.material,
      reportedById: 'u-2',
      openedAt: DateTime.utc(2026, 12, 8, 10),
    );
    andon.downtimes = Ok([_press, paint]);

    live.news.add(null);
    await pumpEventQueue();

    expect(cubit.state.downtimes, [_press, paint]);
  });

  test('loads again on news from the hub when the first load failed', () async {
    andon.downtimes = const Err(NetworkFailure());
    await cubit.load('f-1');
    expect(cubit.state.status, ActiveDowntimesStatus.failed);

    andon.downtimes = Ok([_press]);
    live.news.add(null);
    await pumpEventQueue();

    expect(cubit.state.status, ActiveDowntimesStatus.ready);
    expect(cubit.state.machines['m-1']?.name, 'Pres 1');
  });

  Downtime takenBy(String technicianId, DowntimeStatus status) => Downtime(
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

  test('a take shows the downtime as taken at once', () async {
    await cubit.load('f-1');
    andon.taken = Ok(takenBy('tech-1', DowntimeStatus.inProgress));

    final outcome = await cubit.take('d-1', userId: 'tech-1');

    expect(outcome, isA<ActionDone>());
    expect(cubit.state.downtimes.single.technicianId, 'tech-1');
    expect(cubit.state.busy, isEmpty);
  });

  test('tells when another technician took it first, and refreshes', () async {
    await cubit.load('f-1');
    andon.taken = const Err(
      ConflictFailure(
        problem: {
          'downtime': {
            'id': 'd-1',
            'lineId': 'line-1',
            'machineId': 'm-1',
            'status': 'InProgress',
            'reason': 'Mechanical',
            'reportedById': 'u-1',
            'openedAt': '2026-12-08T09:00:00Z',
            'technicianId': 'tech-2',
            'startedAt': '2026-12-08T09:04:00Z',
          },
        },
      ),
    );
    andon.downtimes = Ok([takenBy('tech-2', DowntimeStatus.inProgress)]);

    final outcome = await cubit.take('d-1', userId: 'tech-1');
    await pumpEventQueue();

    expect(outcome, isA<ActionTakenByOther>());
    expect(cubit.state.downtimes.single.technicianId, 'tech-2');
  });

  test('a resolved downtime leaves the list', () async {
    await cubit.load('f-1');
    andon.resolved = Ok(takenBy('tech-1', DowntimeStatus.resolved));

    final outcome = await cubit.resolve(
      'd-1',
      userId: 'tech-1',
      note: 'Kalıp değişti',
    );

    expect(outcome, isA<ActionDone>());
    expect(cubit.state.downtimes, isEmpty);
  });
}
