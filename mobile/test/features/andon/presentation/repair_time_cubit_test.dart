import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/repair_time_summary.dart';
import 'package:lean_assistant/features/andon/presentation/repair_time_cubit.dart';

final _now = DateTime.utc(2026, 12, 10, 12);

/// Answers the MTTR as the test sets and remembers what was asked.
class _FakeAndon implements AndonRepository {
  Result<RepairTimeSummary> answer = const Ok(
    RepairTimeSummary(
      resolvedCount: 4,
      meanTimeToRepair: Duration(minutes: 15),
    ),
  );
  final List<({DateTime from, DateTime to, String? machineId})> asked = [];

  @override
  Future<Result<RepairTimeSummary>> repairTimes({
    required DateTime from,
    required DateTime to,
    String? machineId,
  }) async {
    asked.add((from: from, to: to, machineId: machineId));
    return answer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

void main() {
  late _FakeAndon andon;
  late RepairTimeCubit cubit;

  setUp(() {
    andon = _FakeAndon();
    cubit = RepairTimeCubit(andon)..now = () => _now;
  });

  tearDown(() => cubit.close());

  test('loads the MTTR of a machine over the period up to now', () async {
    await cubit.load('m-1', HistoryPeriod.lastMonth);

    final state = cubit.state as RepairTimeReady;
    expect(state.summary.meanTimeToRepair, const Duration(minutes: 15));
    expect(andon.asked.single, (
      from: _now.subtract(const Duration(days: 30)),
      to: _now,
      machineId: 'm-1',
    ));
  });

  test('says why the MTTR could not be loaded', () async {
    andon.answer = const Err(NetworkFailure());

    await cubit.load('m-1', HistoryPeriod.lastWeek);

    expect((cubit.state as RepairTimeFailed).failure, isA<NetworkFailure>());
  });
}
