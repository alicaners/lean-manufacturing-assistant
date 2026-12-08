import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';

/// Downtimes as the server keeps them, for the people who handle them.
abstract interface class AndonRepository {
  /// The plant's open and in-progress downtimes, the oldest first:
  /// the one that has waited longest needs help first.
  Future<Result<List<Downtime>>> activeDowntimes();

  /// The plant's machines by id, with the names of their lines.
  Future<Result<Map<String, PlantMachine>>> plantMachines(String factoryId);
}
