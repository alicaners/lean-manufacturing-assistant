import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';

/// Downtimes as the server keeps them, for the people who handle them.
abstract interface class AndonRepository {
  /// The plant's open and in-progress downtimes, the oldest first:
  /// the one that has waited longest needs help first.
  Future<Result<List<Downtime>>> activeDowntimes();

  /// One downtime as it stands on the server now.
  Future<Result<Downtime>> downtime(String downtimeId);

  /// The plant's machines by id, with the names of their lines.
  Future<Result<Map<String, PlantMachine>>> plantMachines(String factoryId);

  /// A technician takes an open downtime. Fails with a ConflictFailure when
  /// someone took or cancelled it first; [Downtime.currentIn] tells who.
  Future<Result<Downtime>> take(String downtimeId);

  /// The technician who took the downtime marks the machine running again.
  Future<Result<Downtime>> resolve(String downtimeId, {String? note});

  /// The reporter (or a supervisor) closes an open downtime reported by mistake.
  Future<Result<Downtime>> cancel(String downtimeId, {required String reason});
}
