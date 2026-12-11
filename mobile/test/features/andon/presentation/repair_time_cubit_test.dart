import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/repair_time_summary.dart';
import 'package:lean_assistant/features/andon/presentation/repair_time_cubit.dart';

final _now = DateTime.utc(2026, 12, 10, 12);

const _week = RepairTimeSummary(
  resolvedCount: 4,
  meanTimeToRepair: Duration(minutes: 15),
);

const _month = RepairTimeSummary(
  resolvedCount: 9,
  meanTimeToRepair: Duration(minutes: 30),
);

/// Answers the MTTR as the test sets and remembers what was asked.
/// With [holdAnswers] each answer waits until the test completes it.
class _FakeAndon implements AndonRepository {
  Result<RepairTimeSummary> answer = const Ok(_week);
  bool holdAnswers = false;
  final List<Completer<Result<RepairTimeSummary>>> held = [];
  final List<({DateTime from, DateTime to, String? machineId})> asked = [];

  @override
  Future<Result<RepairTimeSummary>> repairTimes({
    required DateTime from,
    required DateTime to,
    String? machineId,
  }) {
    asked.add((from: from, to: to, machineId: machineId));
    if (!holdAnswers) return Future.value(answer);

    final completer = Completer<Result<RepairTimeSummary>>();
    held.add(completer);
    return completer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

void main() {
  late _FakeAndon andon;

  setUp(() => andon = _FakeAndon());

  RepairTimeCubit build() => RepairTimeCubit(andon)..now = () => _now;

  blocTest<RepairTimeCubit, RepairTimeState>(
    'loads the MTTR of a machine over the period up to now',
    build: build,
    act: (cubit) => cubit.load('m-1', HistoryPeriod.lastMonth),
    expect: () => [
      isA<RepairTimeLoading>(),
      isA<RepairTimeReady>().having(
        (state) => state.summary.meanTimeToRepair,
        'meanTimeToRepair',
        const Duration(minutes: 15),
      ),
    ],
    verify: (_) => expect(andon.asked.single, (
      from: _now.subtract(const Duration(days: 30)),
      to: _now,
      machineId: 'm-1',
    )),
  );

  blocTest<RepairTimeCubit, RepairTimeState>(
    'says why the MTTR could not be loaded',
    setUp: () => andon.answer = const Err(NetworkFailure()),
    build: build,
    act: (cubit) => cubit.load('m-1', HistoryPeriod.lastWeek),
    expect: () => [
      isA<RepairTimeLoading>(),
      isA<RepairTimeFailed>().having(
        (state) => state.failure,
        'failure',
        isA<NetworkFailure>(),
      ),
    ],
  );

  blocTest<RepairTimeCubit, RepairTimeState>(
    'keeps the last period chosen when an older answer comes in late',
    setUp: () => andon.holdAnswers = true,
    build: build,
    act: (cubit) async {
      // The user picks the last week, then the last month before it loads.
      final week = cubit.load('m-1', HistoryPeriod.lastWeek);
      final month = cubit.load('m-1', HistoryPeriod.lastMonth);

      andon.held[1].complete(const Ok(_month));
      await month;
      andon.held[0].complete(const Ok(_week));
      await week;
    },
    // The second "loading" is the same as the first, so it is not repeated.
    expect: () => [
      isA<RepairTimeLoading>(),
      isA<RepairTimeReady>().having(
        (state) => state.summary.resolvedCount,
        'resolvedCount',
        9,
      ),
    ],
  );
}
