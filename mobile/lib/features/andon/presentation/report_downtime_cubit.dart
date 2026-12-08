import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/forms/submit_state.dart';
import 'package:lean_assistant/core/offline/outbox_sync.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_state.dart';

/// The report form, and the user's latest reports with their state.
@injectable
class ReportDowntimeCubit extends Cubit<ReportDowntimeState> {
  ReportDowntimeCubit(this._reports, this._sync)
    : super(const ReportDowntimeState());

  final DowntimeReportRepository _reports;
  final OutboxSync _sync;
  StreamSubscription<List<ReportedDowntime>>? _subscription;

  /// Follows the user's reports: the list changes as they reach the server.
  void watch(String userId) {
    _subscription ??= _reports.watchReports(userId).listen((reports) {
      if (!isClosed) emit(_with(reports: reports));
    });
  }

  void chooseMachine(LineMachine machine) =>
      emit(_with(machine: machine, submit: const SubmitIdle()));

  void chooseReason(DowntimeReason reason) =>
      emit(_with(reason: reason, submit: const SubmitIdle()));

  Future<void> submit({required String userId, String? description}) async {
    final machine = state.machine;
    final reason = state.reason;
    if (machine == null || reason == null || state.submit is SubmitInProgress) {
      return;
    }

    emit(_with(submit: const SubmitInProgress()));

    final note = description?.trim();
    try {
      await _reports.report(
        userId: userId,
        machineId: machine.id,
        machineName: machine.name,
        reason: reason,
        description: note == null || note.isEmpty ? null : note,
      );
    } on Exception catch (error) {
      // Only the phone's own storage can fail here: the network is not involved yet.
      if (!isClosed) {
        emit(_with(submit: SubmitFailed(UnknownFailure(error: error))));
      }
      return;
    }

    // Sent at once when there is a network; otherwise the outbox waits for one.
    unawaited(_sync.syncNow());

    // A clean form for the next downtime; the list keeps the one just reported.
    if (!isClosed) {
      emit(
        ReportDowntimeState(
          reports: state.reports,
          submit: const SubmitSucceeded(),
        ),
      );
    }
  }

  ReportDowntimeState _with({
    LineMachine? machine,
    DowntimeReason? reason,
    SubmitState? submit,
    List<ReportedDowntime>? reports,
  }) {
    return ReportDowntimeState(
      machine: machine ?? state.machine,
      reason: reason ?? state.reason,
      submit: submit ?? state.submit,
      reports: reports ?? state.reports,
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
