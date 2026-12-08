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
  });

  final ActiveDowntimesStatus status;

  /// Open and in-progress downtimes, the oldest first.
  final List<Downtime> downtimes;

  /// The plant's machines by id, to name them on the cards.
  final Map<String, PlantMachine> machines;

  /// Why the list could not be loaded.
  final Failure? failure;
}
