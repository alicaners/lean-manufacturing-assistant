import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';

enum ActiveDowntimesStatus { loading, ready, failed }

class ActiveDowntimesState {
  const ActiveDowntimesState({
    this.status = ActiveDowntimesStatus.loading,
    this.downtimes = const [],
    this.machines = const {},
    this.failure,
    this.busy = const {},
  });

  final ActiveDowntimesStatus status;

  /// Open and in-progress downtimes, the oldest first.
  final List<Downtime> downtimes;

  /// The plant's machines by id, to name them on the cards.
  final Map<String, PlantMachine> machines;

  /// Why the list could not be loaded.
  final Failure? failure;

  /// Downtimes with a take or resolve on its way: their button waits.
  final Set<String> busy;
}

/// What came of tapping "Take it" or "Resolved".
sealed class DowntimeActionOutcome {
  const DowntimeActionOutcome();
}

/// The server did it.
final class ActionDone extends DowntimeActionOutcome {
  const ActionDone();
}

/// Another technician took the downtime first.
final class ActionTakenByOther extends DowntimeActionOutcome {
  const ActionTakenByOther();
}

/// The downtime changed meanwhile in another way, e.g. it was cancelled.
final class ActionNoLongerPossible extends DowntimeActionOutcome {
  const ActionNoLongerPossible();
}

/// It did not reach the server, or the server refused it for another reason.
final class ActionFailed extends DowntimeActionOutcome {
  const ActionFailed(this.failure);

  final Failure failure;
}

/// A tap while the same downtime already had a request on its way.
final class ActionIgnored extends DowntimeActionOutcome {
  const ActionIgnored();
}
