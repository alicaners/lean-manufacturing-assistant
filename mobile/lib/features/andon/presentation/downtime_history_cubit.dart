import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_state.dart';

/// Loads the downtime history page by page and reloads it when the filter
/// changes. Also the list on a machine's own page, kept to that machine.
@injectable
class DowntimeHistoryCubit extends Cubit<DowntimeHistoryState> {
  DowntimeHistoryCubit(this._andon) : super(const DowntimeHistoryState());

  final AndonRepository _andon;

  /// Tells the time; tests set a fixed clock.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  /// Grows with every first-page request. An answer that arrives after a newer
  /// request has started belongs to an old filter and is thrown away.
  int _request = 0;

  /// Where the current list starts. Set with its first page, so the pages
  /// after it continue the same list even though the clock has moved on.
  DateTime? _since;

  /// Loads the first page and the names of the plant's machines.
  /// [machineId] keeps the list to that machine, for the machine's own page.
  Future<void> start(String factoryId, {String? machineId}) async {
    // Both at the same time: the list does not wait for the names.
    final machines = _andon.plantMachines(factoryId);
    await load(filter: DowntimeHistoryFilter(machineId: machineId));

    // Without the names the list still shows the downtimes: they matter more.
    if (await machines case Ok(:final value) when !isClosed) {
      emit(state.withMachines(value));
    }
  }

  /// Loads the first page for [filter] (or the current one).
  /// Also used by pull-to-refresh and the retry button.
  Future<void> load({DowntimeHistoryFilter? filter}) async {
    final request = ++_request;
    final current = filter ?? state.filter;
    final since = now().toUtc().subtract(current.period.length);
    _since = since;

    // The old list stays visible until the new one arrives.
    emit(
      DowntimeHistoryState(
        filter: current,
        downtimes: state.downtimes,
        machines: state.machines,
      ),
    );

    final result = await _andon.history(current, since: since);

    if (isClosed || request != _request) return;

    emit(switch (result) {
      Ok(:final value) => DowntimeHistoryState(
        filter: current,
        status: DowntimeHistoryStatus.ready,
        downtimes: value.items,
        machines: state.machines,
        nextCursor: value.nextCursor,
      ),
      Err(:final failure) => DowntimeHistoryState(
        filter: current,
        status: DowntimeHistoryStatus.failed,
        machines: state.machines,
        failure: failure,
      ),
    });
  }

  Future<void> statusChanged(DowntimeStatus? status) =>
      load(filter: state.filter.withStatus(status));

  Future<void> machineChanged(String? machineId) =>
      load(filter: state.filter.withMachine(machineId));

  Future<void> periodChanged(HistoryPeriod period) =>
      load(filter: state.filter.withPeriod(period));

  /// Loads the page after the last one, unless one is already on its way,
  /// there is none, or the last attempt failed (see [retryLoadMore]).
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    final since = _since;
    if (isClosed ||
        state.status != DowntimeHistoryStatus.ready ||
        cursor == null ||
        since == null ||
        state.isLoadingMore ||
        state.loadMoreFailure != null) {
      return;
    }

    final request = _request;
    final filter = state.filter;
    final downtimes = state.downtimes;

    emit(
      DowntimeHistoryState(
        filter: filter,
        status: DowntimeHistoryStatus.ready,
        downtimes: downtimes,
        machines: state.machines,
        nextCursor: cursor,
        isLoadingMore: true,
      ),
    );

    final result = await _andon.history(filter, since: since, cursor: cursor);

    // The filter changed while this page was loading: it is not wanted any more.
    if (isClosed || request != _request) return;

    emit(switch (result) {
      Ok(:final value) => DowntimeHistoryState(
        filter: filter,
        status: DowntimeHistoryStatus.ready,
        downtimes: [...downtimes, ...value.items],
        machines: state.machines,
        nextCursor: value.nextCursor,
      ),
      Err(:final failure) => DowntimeHistoryState(
        filter: filter,
        status: DowntimeHistoryStatus.ready,
        downtimes: downtimes,
        machines: state.machines,
        nextCursor: cursor,
        loadMoreFailure: failure,
      ),
    });
  }

  Future<void> retryLoadMore() {
    emit(
      DowntimeHistoryState(
        filter: state.filter,
        status: DowntimeHistoryStatus.ready,
        downtimes: state.downtimes,
        machines: state.machines,
        nextCursor: state.nextCursor,
      ),
    );
    return loadMore();
  }
}
