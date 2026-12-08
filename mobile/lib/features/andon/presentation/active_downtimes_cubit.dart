import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';

/// The plant's active downtimes, for the technicians.
@injectable
class ActiveDowntimesCubit extends Cubit<ActiveDowntimesState> {
  ActiveDowntimesCubit(this._andon) : super(const ActiveDowntimesState());

  final AndonRepository _andon;

  Future<void> load(String factoryId) async {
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
  Future<void> refresh() async {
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
}
