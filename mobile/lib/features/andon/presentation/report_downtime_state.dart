import 'package:lean_assistant/core/forms/submit_state.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';

class ReportDowntimeState {
  const ReportDowntimeState({
    this.machine,
    this.reason,
    this.submit = const SubmitIdle(),
    this.reports = const [],
    this.cancelling = const {},
  });

  /// The chosen machine; empty until the user picks one.
  final LineMachine? machine;

  /// The chosen reason; empty until the user picks one.
  final DowntimeReason? reason;

  final SubmitState submit;

  /// The user's latest reports on this phone, newest first.
  final List<ReportedDowntime> reports;

  /// Reports with a cancel on its way, by local id: their button waits.
  final Set<String> cancelling;

  /// A machine and a reason are all a report needs; the note is optional.
  bool get canSubmit =>
      machine != null && reason != null && submit is! SubmitInProgress;
}
