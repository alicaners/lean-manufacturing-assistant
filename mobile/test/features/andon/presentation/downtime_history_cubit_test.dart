import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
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

typedef _Page = Result<CursorPage<Downtime>>;

Downtime _downtime(String id) => Downtime(
  id: id,
  lineId: 'line-1',
  machineId: 'm-1',
  status: DowntimeStatus.resolved,
  reason: DowntimeReason.mechanical,
  reportedById: 'u-1',
  openedAt: DateTime.utc(2026, 12, 9, 10),
);

_Page _page(List<String> ids, {String? nextCursor}) => Ok(
  CursorPage(
    items: [for (final id in ids) _downtime(id)],
    nextCursor: nextCursor,
  ),
);

/// Answers each history request with the next answer the test queued,
/// and remembers what was asked. A held answer waits until the test gives it.
class _FakeAndon implements AndonRepository {
  final List<Future<_Page>> _answers = [];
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

  /// The next request gets [page] at once.
  void answer(_Page page) => _answers.add(Future.value(page));

  /// The next request waits until the test completes the returned completer.
  Completer<_Page> hold() {
    final completer = Completer<_Page>();
    _answers.add(completer.future);
    return completer;
  }

  @override
  Future<_Page> history(
    DowntimeHistoryFilter filter, {
    required DateTime since,
    String? cursor,
  }) {
    asked.add((filter: filter, since: since, cursor: cursor));
    return _answers.removeAt(0);
  }

  @override
  Future<Result<Map<String, PlantMachine>>> plantMachines(
    String factoryId,
  ) async => machines;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

/// A state with the given status that shows the given downtimes, in order.
TypeMatcher<DowntimeHistoryState> _shows(
  DowntimeHistoryStatus status, [
  List<String> ids = const [],
]) => isA<DowntimeHistoryState>()
    .having((state) => state.status, 'status', status)
    .having(
      (state) => [for (final downtime in state.downtimes) downtime.id],
      'downtimes',
      ids,
    );

const _loading = DowntimeHistoryStatus.loading;
const _ready = DowntimeHistoryStatus.ready;
const _failed = DowntimeHistoryStatus.failed;

void main() {
  late _FakeAndon andon;

  setUp(() => andon = _FakeAndon());

  DowntimeHistoryCubit build() => DowntimeHistoryCubit(andon)..now = () => _now;

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'loads the last week and names the machines',
    setUp: () => andon.answer(_page(['d-1', 'd-2'])),
    build: build,
    act: (cubit) => cubit.start('f-1'),
    expect: () => [
      _shows(_loading),
      _shows(_ready, ['d-1', 'd-2']),
      // The names come after the list: the list does not wait for them.
      _shows(_ready, ['d-1', 'd-2']).having(
        (state) => state.machines['m-1']?.name,
        'machine name',
        'Pres 1',
      ),
    ],
    verify: (_) {
      expect(andon.asked.single.since, _now.subtract(const Duration(days: 7)));
      expect(andon.asked.single.cursor, isNull);
    },
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'keeps the list to one machine for its own page',
    setUp: () => andon.answer(_page(['d-1'])),
    build: build,
    act: (cubit) => cubit.start('f-1', machineId: 'm-1'),
    verify: (_) => expect(andon.asked.single.filter.machineId, 'm-1'),
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'still shows the list when the machine names cannot be read',
    setUp: () => andon
      ..machines = const Err(NetworkFailure())
      ..answer(_page(['d-1'])),
    build: build,
    act: (cubit) => cubit.start('f-1'),
    expect: () => [
      _shows(_loading),
      _shows(_ready, [
        'd-1',
      ]).having((state) => state.machines, 'machines', isEmpty),
    ],
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'says why the first page could not be loaded',
    setUp: () => andon.answer(const Err(NetworkFailure())),
    build: build,
    act: (cubit) => cubit.start('f-1'),
    expect: () => [
      _shows(_loading),
      _shows(_failed)
          .having((state) => state.failure, 'failure', isA<NetworkFailure>()),
      // The machine names still arrive, for the retry.
      _shows(_failed),
    ],
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'adds the next page where the list ended',
    setUp: () => andon
      ..answer(_page(['d-1'], nextCursor: 'next'))
      ..answer(_page(['d-2'])),
    build: build,
    act: (cubit) async {
      await cubit.start('f-1');
      await cubit.loadMore();
    },
    // The first three states are those of start, checked above.
    skip: 3,
    expect: () => [
      _shows(_ready, [
        'd-1',
      ]).having((state) => state.isLoadingMore, 'isLoadingMore', isTrue),
      _shows(_ready, [
        'd-1',
        'd-2',
      ]).having((state) => state.hasMore, 'hasMore', isFalse),
    ],
    verify: (_) {
      // The same list: from where it ended, over the same period.
      expect(andon.asked.last.cursor, 'next');
      expect(andon.asked.last.since, andon.asked.first.since);
    },
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'keeps the list when the next page fails, and tries again on request',
    setUp: () => andon
      ..answer(_page(['d-1'], nextCursor: 'next'))
      ..answer(const Err(NetworkFailure()))
      ..answer(_page(['d-2'])),
    build: build,
    act: (cubit) async {
      await cubit.start('f-1');
      await cubit.loadMore();
      // Not again by itself: scrolling would ask over and over.
      await cubit.loadMore();
      await cubit.retryLoadMore();
    },
    skip: 3,
    expect: () => [
      _shows(_ready, [
        'd-1',
      ]).having((state) => state.isLoadingMore, 'isLoadingMore', isTrue),
      _shows(_ready, ['d-1']).having(
        (state) => state.loadMoreFailure,
        'loadMoreFailure',
        isA<NetworkFailure>(),
      ),
      // The retry clears the failure, then loads the page.
      _shows(_ready, [
        'd-1',
      ]).having((state) => state.loadMoreFailure, 'loadMoreFailure', isNull),
      _shows(_ready, [
        'd-1',
      ]).having((state) => state.isLoadingMore, 'isLoadingMore', isTrue),
      _shows(_ready, ['d-1', 'd-2']),
    ],
    verify: (_) => expect(andon.asked, hasLength(3)),
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'starts over when the filter changes, keeping the old list meanwhile',
    setUp: () => andon
      ..answer(_page(['d-1'], nextCursor: 'next'))
      ..answer(_page(['d-9'])),
    build: build,
    act: (cubit) async {
      await cubit.start('f-1');
      await cubit.periodChanged(HistoryPeriod.lastMonth);
    },
    skip: 3,
    expect: () => [
      _shows(_loading, ['d-1']).having(
        (state) => state.filter.period,
        'period',
        HistoryPeriod.lastMonth,
      ),
      _shows(_ready, ['d-9']),
    ],
    verify: (_) {
      expect(andon.asked.last.since, _now.subtract(const Duration(days: 30)));
      expect(andon.asked.last.cursor, isNull);
    },
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'narrows the list down to a state and a machine',
    setUp: () => andon
      ..answer(_page(['d-1']))
      ..answer(_page(['d-2']))
      ..answer(_page(['d-3'])),
    build: build,
    act: (cubit) async {
      await cubit.start('f-1');
      await cubit.statusChanged(DowntimeStatus.cancelled);
      await cubit.machineChanged('m-1');
    },
    verify: (_) {
      final filter = andon.asked.last.filter;
      expect(filter.status, DowntimeStatus.cancelled);
      expect(filter.machineId, 'm-1');
    },
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'shows only the answer for the last filter chosen',
    build: build,
    act: (cubit) async {
      final week = andon.hold();
      final month = andon.hold();

      // The user switches to the last month before the last week has loaded;
      // the week's answer then comes in last.
      final first = cubit.load();
      final second = cubit.periodChanged(HistoryPeriod.lastMonth);
      month.complete(_page(['d-30']));
      await second;
      week.complete(_page(['d-7']));
      await first;
    },
    expect: () => [
      _shows(_loading),
      _shows(_loading),
      _shows(_ready, ['d-30']),
    ],
  );

  blocTest<DowntimeHistoryCubit, DowntimeHistoryState>(
    'drops a next page that belongs to the filter before',
    build: build,
    act: (cubit) async {
      andon.answer(_page(['d-1'], nextCursor: 'next'));
      final nextPage = andon.hold();
      andon.answer(_page(['d-9']));

      await cubit.start('f-1');
      final loadingMore = cubit.loadMore();
      await cubit.periodChanged(HistoryPeriod.lastMonth);
      nextPage.complete(_page(['d-2']));
      await loadingMore;
    },
    skip: 3,
    expect: () => [
      _shows(_ready, [
        'd-1',
      ]).having((state) => state.isLoadingMore, 'isLoadingMore', isTrue),
      _shows(_loading, ['d-1']),
      // d-2 never joins the new list.
      _shows(_ready, ['d-9']),
    ],
  );
}
