import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/forms/submit_state.dart';
import 'package:lean_assistant/core/offline/outbox_sync.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_state.dart';

/// The report form, the user's latest reports with their state,
/// and cancelling one reported by mistake.
@injectable
class ReportDowntimeCubit extends Cubit<ReportDowntimeState> {
  ReportDowntimeCubit(this._reports, this._sync, this._andon)
    : super(const ReportDowntimeState());

  final DowntimeReportRepository _reports;
  final OutboxSync _sync;
  final AndonRepository _andon;
  StreamSubscription<List<ReportedDowntime>>? _subscription;

  /// Whether the server has been asked about the reports since the page opened.
  bool _refreshed = false;

  /// Follows the user's reports: the list changes as they reach the server.
  /// The first time, it also asks the server where the unfinished ones stand:
  /// a technician may have taken or resolved them since.
  void watch(String userId) {
    _subscription ??= _reports.watchReports(userId).listen((reports) {
      if (isClosed) return;
      emit(_with(reports: reports));

      if (!_refreshed) {
        _refreshed = true;
        unawaited(_refreshStatuses(reports));
      }
    });
  }

  /// Asks the server about every report it accepted that is not finished yet,
  /// all at once. One that cannot be asked (e.g. no network) stays as it is.
  Future<void> _refreshStatuses(List<ReportedDowntime> reports) async {
    await Future.wait([
      for (final report in reports)
        if (_mayHaveMoved(report)) _refreshStatus(report),
    ]);
  }

  /// On the server, and nobody has finished with it yet.
  static bool _mayHaveMoved(ReportedDowntime report) =>
      report.serverId != null &&
      report.syncState == DowntimeSyncState.accepted &&
      (report.status == DowntimeStatus.open ||
          report.status == DowntimeStatus.inProgress);

  Future<void> _refreshStatus(ReportedDowntime report) async {
    final serverId = report.serverId;
    if (serverId == null) return;

    final result = await _andon.downtime(serverId);
    // The phone's copy changes, and the list with it, through watchReports.
    if (result case Ok(:final value) when value.status != report.status) {
      await _reports.recordStatus(report.localId, value.status);
    }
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
          cancelling: state.cancelling,
          submit: const SubmitSucceeded(),
        ),
      );
    }
  }

  /// Cancels a report that reached the server while nobody has taken it yet.
  /// Needs the network: a cancel kept for later could arrive after a technician
  /// is already on the way.
  Future<DowntimeActionOutcome> cancel(
    ReportedDowntime report, {
    required String reason,
  }) async {
    final serverId = report.serverId;
    if (serverId == null || state.cancelling.contains(report.localId)) {
      return const ActionIgnored();
    }

    emit(_with(cancelling: {...state.cancelling, report.localId}));

    final result = await _andon.cancel(serverId, reason: reason);

    // Either way the phone's copy learns where the downtime stands now.
    final current = switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => Downtime.currentIn(failure),
    };
    if (current != null) {
      await _reports.recordStatus(report.localId, current.status);
    }

    if (!isClosed) {
      emit(_with(cancelling: {...state.cancelling}..remove(report.localId)));
    }

    return switch (result) {
      Ok() => const ActionDone(),
      Err(failure: ConflictFailure()) => const ActionNoLongerPossible(),
      Err(:final failure) => ActionFailed(failure),
    };
  }

  ReportDowntimeState _with({
    LineMachine? machine,
    DowntimeReason? reason,
    SubmitState? submit,
    List<ReportedDowntime>? reports,
    Set<String>? cancelling,
  }) {
    return ReportDowntimeState(
      machine: machine ?? state.machine,
      reason: reason ?? state.reason,
      submit: submit ?? state.submit,
      reports: reports ?? state.reports,
      cancelling: cancelling ?? state.cancelling,
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
