import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_live_updates.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';

/// The plant's active downtimes, for the technicians, kept up to date live.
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

  Future<void> _onChange() async {
    switch (state.status) {
      case ActiveDowntimesStatus.loading:
        // Still loading: refreshing now would race with it.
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
      emit(
        ActiveDowntimesState(
          status: ActiveDowntimesStatus.ready,
          downtimes: value,
          machines: state.machines,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    // The last listener leaving also closes the hub connection.
    await _changes?.cancel();
    return super.close();
  }
}
