import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';

enum DowntimeHistoryStatus {
  /// The first page for the current filter is on its way.
  loading,

  /// The list is shown; more pages may follow.
  ready,

  /// The first page could not be loaded.
  failed,
}

/// Everything the downtime history shows.
class DowntimeHistoryState {
  const DowntimeHistoryState({
    this.filter = const DowntimeHistoryFilter(),
    this.status = DowntimeHistoryStatus.loading,
    this.downtimes = const [],
    this.machines = const {},
    this.nextCursor,
    this.failure,
    this.isLoadingMore = false,
    this.loadMoreFailure,
  });

  final DowntimeHistoryFilter filter;
  final DowntimeHistoryStatus status;

  /// Every page loaded so far, the newest first. While a new filter loads,
  /// the previous list stays visible.
  final List<Downtime> downtimes;

  /// The plant's machines by id, to name them and to choose one in the filter.
  final Map<String, PlantMachine> machines;

  /// Where the next page starts; null when there is none.
  final String? nextCursor;

  /// Why the first page could not be loaded.
  final Failure? failure;

  final bool isLoadingMore;

  /// Why the next page could not be loaded; the list stays as it is.
  final Failure? loadMoreFailure;

  bool get hasMore => nextCursor != null;

  /// The same state with the machines' names.
  DowntimeHistoryState withMachines(Map<String, PlantMachine> machines) {
    return DowntimeHistoryState(
      filter: filter,
      status: status,
      downtimes: downtimes,
      machines: machines,
      nextCursor: nextCursor,
      failure: failure,
      isLoadingMore: isLoadingMore,
      loadMoreFailure: loadMoreFailure,
    );
  }
}
