import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/cursor_page.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_state.dart';

final _now = DateTime.utc(2026, 12, 10, 12);

Downtime _downtime(String id) => Downtime(
  id: id,
  lineId: 'line-1',
  machineId: 'm-1',
  status: DowntimeStatus.resolved,
  reason: DowntimeReason.mechanical,
  reportedById: 'u-1',
  openedAt: DateTime.utc(2026, 12, 9, 10),
);

/// Answers each history request with the next answer the test queued,
/// and remembers what was asked.
class _FakeAndon implements AndonRepository {
  final List<Result<CursorPage<Downtime>>> answers = [];
  final List<({DowntimeHistoryFilter filter, DateTime since, String? cursor})>
  asked = [];

  Result<Map<String, PlantMachine>> machines = const Ok({
    'm-1': PlantMachine(
      id: 'm-1',
      name: 'Pres 1',
      code: 'PRS-01',
      lineName: 'Pres Hattı 1',
    ),
  });

  @override
  Future<Result<CursorPage<Downtime>>> history(
    DowntimeHistoryFilter filter, {
    required DateTime since,
    String? cursor,
  }) async {
    asked.add((filter: filter, since: since, cursor: cursor));
    return answers.removeAt(0);
  }

  @override
  Future<Result<Map<String, PlantMachine>>> plantMachines(
    String factoryId,
  ) async => machines;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

Result<CursorPage<Downtime>> _page(List<String> ids, {String? nextCursor}) =>
    Ok(
      CursorPage(
        items: [for (final id in ids) _downtime(id)],
        nextCursor: nextCursor,
      ),
    );

void main() {
  late _FakeAndon andon;
  late DowntimeHistoryCubit cubit;

  setUp(() {
    andon = _FakeAndon();
    cubit = DowntimeHistoryCubit(andon)..now = () => _now;
  });

  tearDown(() => cubit.close());

  List<String> shownIds() => [
    for (final downtime in cubit.state.downtimes) downtime.id,
  ];

  test('loads the last week and names the machines', () async {
    andon.answers.add(_page(['d-1', 'd-2']));

    await cubit.start('f-1');

    expect(cubit.state.status, DowntimeHistoryStatus.ready);
    expect(shownIds(), ['d-1', 'd-2']);
    expect(cubit.state.machines['m-1']?.name, 'Pres 1');
    expect(andon.asked.single.since, _now.subtract(const Duration(days: 7)));
    expect(andon.asked.single.cursor, isNull);
  });

  test('keeps the list to one machine for its own page', () async {
    andon.answers.add(_page(['d-1']));

    await cubit.start('f-1', machineId: 'm-1');

    expect(andon.asked.single.filter.machineId, 'm-1');
  });

  test('still shows the list when the machine names cannot be read', () async {
    andon
      ..machines = const Err(NetworkFailure())
      ..answers.add(_page(['d-1']));

    await cubit.start('f-1');

    expect(shownIds(), ['d-1']);
    expect(cubit.state.machines, isEmpty);
  });

  test('says why the first page could not be loaded', () async {
    andon.answers.add(const Err(NetworkFailure()));

    await cubit.start('f-1');

    expect(cubit.state.status, DowntimeHistoryStatus.failed);
    expect(cubit.state.failure, isA<NetworkFailure>());
  });

  test('adds the next page where the list ended', () async {
    andon.answers
      ..add(_page(['d-1'], nextCursor: 'next'))
      ..add(_page(['d-2']));

    await cubit.start('f-1');
    await cubit.loadMore();

    expect(shownIds(), ['d-1', 'd-2']);
    expect(cubit.state.hasMore, isFalse);
    // The same list: from where it ended, over the same period.
    expect(andon.asked.last.cursor, 'next');
    expect(andon.asked.last.since, andon.asked.first.since);
  });

  test('keeps the list when the next page fails, and tries again', () async {
    andon.answers
      ..add(_page(['d-1'], nextCursor: 'next'))
      ..add(const Err(NetworkFailure()))
      ..add(_page(['d-2']));

    await cubit.start('f-1');
    await cubit.loadMore();

    expect(shownIds(), ['d-1']);
    expect(cubit.state.loadMoreFailure, isA<NetworkFailure>());

    // Not again by itself: scrolling would ask over and over.
    await cubit.loadMore();
    expect(andon.asked, hasLength(2));

    await cubit.retryLoadMore();
    expect(shownIds(), ['d-1', 'd-2']);
  });

  test('starts over when the filter changes', () async {
    andon.answers
      ..add(_page(['d-1'], nextCursor: 'next'))
      ..add(_page(['d-9']));

    await cubit.start('f-1');
    await cubit.periodChanged(HistoryPeriod.lastMonth);

    expect(shownIds(), ['d-9']);
    expect(cubit.state.filter.period, HistoryPeriod.lastMonth);
    expect(andon.asked.last.since, _now.subtract(const Duration(days: 30)));
    expect(andon.asked.last.cursor, isNull);
  });

  test('narrows the list down to a state and a machine', () async {
    andon.answers
      ..add(_page(['d-1']))
      ..add(_page(['d-2']))
      ..add(_page(['d-3']));

    await cubit.start('f-1');
    await cubit.statusChanged(DowntimeStatus.cancelled);
    await cubit.machineChanged('m-1');

    final filter = andon.asked.last.filter;
    expect(filter.status, DowntimeStatus.cancelled);
    expect(filter.machineId, 'm-1');
  });
}
