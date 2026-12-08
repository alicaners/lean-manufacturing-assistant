import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';

/// How badly a downtime needs a technician, for the colour of its card.
enum DowntimeUrgency { normal, warning, urgent }

/// Half of the plant's default escalation time: time to hurry.
const Duration warningAfter = Duration(minutes: 5);

/// The plant's default escalation time (backend: Factory.EscalationMinutes);
/// after it the supervisor is told as well.
const Duration urgentAfter = Duration(minutes: 10);

/// Only a downtime nobody has taken grows urgent; once a technician works
/// on it, waiting longer is not the question any more.
DowntimeUrgency urgencyOf(Downtime downtime, DateTime now) {
  if (downtime.status != DowntimeStatus.open) return DowntimeUrgency.normal;

  final waited = now.difference(downtime.openedAt);
  if (waited >= urgentAfter) return DowntimeUrgency.urgent;
  if (waited >= warningAfter) return DowntimeUrgency.warning;
  return DowntimeUrgency.normal;
}

/// "04:37" under an hour, "1 h 12 min" from one hour on.
String formatElapsed(Duration elapsed, AppLocalizations l10n) {
  // A phone clock a little ahead of the server must not show "-00:03".
  final value = elapsed.isNegative ? Duration.zero : elapsed;

  if (value.inHours >= 1) {
    return l10n.activeElapsedHours(
      value.inHours,
      value.inMinutes.remainder(60),
    );
  }

  final minutes = value.inMinutes.toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
