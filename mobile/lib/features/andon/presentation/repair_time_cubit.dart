import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/repair_time_summary.dart';

/// Where the MTTR of a machine stands.
sealed class RepairTimeState {
  const RepairTimeState();
}

final class RepairTimeLoading extends RepairTimeState {
  const RepairTimeLoading();
}

final class RepairTimeReady extends RepairTimeState {
  const RepairTimeReady(this.summary);

  final RepairTimeSummary summary;
}

final class RepairTimeFailed extends RepairTimeState {
  const RepairTimeFailed(this.failure);

  final Failure failure;
}

/// The MTTR of one machine over a period, for supervisors and managers.
@injectable
class RepairTimeCubit extends Cubit<RepairTimeState> {
  RepairTimeCubit(this._andon) : super(const RepairTimeLoading());

  final AndonRepository _andon;

  /// Tells the time; tests set a fixed clock.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  /// Grows with every request: the answer for a period chosen before the
  /// last one is thrown away.
  int _request = 0;

  /// Loads the MTTR of [machineId] over the [period] up to now.
  Future<void> load(String machineId, HistoryPeriod period) async {
    final request = ++_request;
    emit(const RepairTimeLoading());

    final to = now().toUtc();
    final result = await _andon.repairTimes(
      from: to.subtract(period.length),
      to: to,
      machineId: machineId,
    );

    if (isClosed || request != _request) return;

    emit(switch (result) {
      Ok(:final value) => RepairTimeReady(value),
      Err(:final failure) => RepairTimeFailed(failure),
    });
  }
}
