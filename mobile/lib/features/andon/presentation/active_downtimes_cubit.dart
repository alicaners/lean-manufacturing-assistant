import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_live_updates.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';

/// The plant's active downtimes, for the technicians, kept up to date live,
/// and taking and resolving them.
@injectable
class ActiveDowntimesCubit extends Cubit<ActiveDowntimesState> {
  ActiveDowntimesCubit(this._andon, this._live)
    : super(const ActiveDowntimesState());

  final AndonRepository _andon;
  final AndonLiveUpdates _live;

  StreamSubscription<void>? _changes;
  String? _factoryId;
  bool _refreshing = false;
  bool _refreshAgain = false;

  Future<void> load(String factoryId) async {
    _factoryId = factoryId;
    // Listening before loading: a change while the list loads is not missed.
    _changes ??= _live.changes.listen((_) => unawaited(_onChange()));

    // The first load starts in "loading" already; a retry goes back to it.
    if (state.status != ActiveDowntimesStatus.loading) {
      emit(const ActiveDowntimesState());
    }

    final (downtimes, machines) = await (
      _andon.activeDowntimes(),
      _andon.plantMachines(factoryId),
    ).wait;
    if (isClosed) return;

    // News that came while loading may have missed this answer.
    final missedNews = _refreshAgain;
    _refreshAgain = false;

    emit(switch (downtimes) {
      Ok(:final value) => ActiveDowntimesState(
        status: ActiveDowntimesStatus.ready,
        downtimes: value,
        // Without the names the cards still show the downtimes: they matter more.
        machines: switch (machines) {
          Ok(value: final names) => names,
          Err() => const {},
        },
      ),
      Err(:final failure) => ActiveDowntimesState(
        status: ActiveDowntimesStatus.failed,
        failure: failure,
      ),
    });

    if (missedNews && state.status == ActiveDowntimesStatus.ready) {
      await refresh();
    }
  }

  /// Fetches the list again. The current list stays on screen meanwhile,
  /// and also when the fetch fails: a list a moment old beats an empty screen.
  /// Calls while a fetch runs are folded into one more fetch after it.
  Future<void> refresh() async {
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }

    _refreshing = true;
    try {
      do {
        _refreshAgain = false;
        await _fetchActive();
      } while (_refreshAgain && !isClosed);
    } finally {
      _refreshing = false;
    }
  }

  /// The technician takes an open downtime.
  Future<DowntimeActionOutcome> take(
    String downtimeId, {
    required String userId,
  }) => _act(downtimeId, userId, () => _andon.take(downtimeId));

  /// The technician who took the downtime marks the machine running again.
  Future<DowntimeActionOutcome> resolve(
    String downtimeId, {
    required String userId,
    String? note,
  }) => _act(downtimeId, userId, () => _andon.resolve(downtimeId, note: note));

  Future<DowntimeActionOutcome> _act(
    String downtimeId,
    String userId,
    Future<Result<Downtime>> Function() action,
  ) async {
    if (state.busy.contains(downtimeId)) return const ActionIgnored();
    emit(_with(busy: {...state.busy, downtimeId}));

    final result = await action();
    if (isClosed) return const ActionIgnored();

    final busy = {...state.busy}..remove(downtimeId);
    switch (result) {
      case Ok(:final value):
        // Shown at once; the hub's news a moment later confirms it.
        emit(_with(downtimes: _withChanged(value), busy: busy));
        return const ActionDone();

      case Err(:final failure):
        emit(_with(busy: busy));
        // Someone else changed it: the list on screen is out of date.
        if (failure is ConflictFailure) unawaited(refresh());
        return _refusal(failure, userId);
    }
  }

  /// The list with [changed] in place of its old self, or without it once it has ended.
  List<Downtime> _withChanged(Downtime changed) {
    final stillActive =
        changed.status == DowntimeStatus.open ||
        changed.status == DowntimeStatus.inProgress;

    return [
      for (final downtime in state.downtimes)
        if (downtime.id != changed.id) downtime else if (stillActive) changed,
    ];
  }

  static DowntimeActionOutcome _refusal(Failure failure, String userId) {
    if (failure is! ConflictFailure) return ActionFailed(failure);

    return switch (Downtime.currentIn(failure)) {
      Downtime(technicianId: final technician?) when technician != userId =>
        const ActionTakenByOther(),
      _ => const ActionNoLongerPossible(),
    };
  }

  Future<void> _onChange() async {
    switch (state.status) {
      case ActiveDowntimesStatus.loading:
        // Still loading: refreshing now would race with it. The load
        // refreshes once it is done.
        _refreshAgain = true;
      case ActiveDowntimesStatus.failed:
        // The first load failed (e.g. no network); it may work now.
        final factoryId = _factoryId;
        if (factoryId != null) await load(factoryId);
      case ActiveDowntimesStatus.ready:
        await refresh();
    }
  }

  Future<void> _fetchActive() async {
    final result = await _andon.activeDowntimes();
    if (isClosed) return;

    if (result case Ok(:final value)) {
      emit(_with(downtimes: value));
    }
  }

  ActiveDowntimesState _with({List<Downtime>? downtimes, Set<String>? busy}) {
    return ActiveDowntimesState(
      status: state.status,
      downtimes: downtimes ?? state.downtimes,
      machines: state.machines,
      failure: state.failure,
      busy: busy ?? state.busy,
    );
  }

  @override
  Future<void> close() async {
    // The last listener leaving also closes the hub connection.
    await _changes?.cancel();
    return super.close();
  }
}
