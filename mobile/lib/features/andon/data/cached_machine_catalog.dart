import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/machine_catalog.dart';

/// [MachineCatalog] on the organization endpoints, with a copy on the phone
/// for when the server cannot be reached.
@LazySingleton(as: MachineCatalog)
class CachedMachineCatalog implements MachineCatalog {
  CachedMachineCatalog(this._api, this._database, this._now);

  @factoryMethod
  factory CachedMachineCatalog.withSystemClock(
    ApiClient api,
    AppDatabase database,
  ) => CachedMachineCatalog(api, database, () => DateTime.now().toUtc());

  final ApiClient _api;
  final AppDatabase _database;
  final DateTime Function() _now;

  @override
  Future<Result<List<LineMachine>>> lineMachines(String lineId) async {
    final result = await _api.get(
      '/api/lines/$lineId/machines',
      parse: _machineList,
    );

    switch (result) {
      case Ok(:final value):
        await _keep(lineId, value);
        return result;

      case Err(:final failure) when _isUnreachable(failure):
        final kept = await _kept(lineId);
        return kept.isEmpty ? result : Ok(kept);

      case Err():
        // The server answered "no" (e.g. the user was moved to another line):
        // the copy on the phone may be out of date, so it is not shown.
        return result;
    }
  }

  @override
  Future<Result<LineMachine>> findByQrCode(String qrCode) async {
    final kept =
        await (_database.select(_database.cachedMachines)
              ..where((machine) => machine.qrCode.equals(qrCode))
              ..limit(1))
            .getSingleOrNull();

    if (kept != null) {
      return Ok(_toDomain(kept));
    }

    return _api.get('/api/machines/by-qr/$qrCode', parse: LineMachine.fromJson);
  }

  /// Replaces the line's copy with the fresh list, all at once.
  Future<void> _keep(String lineId, List<LineMachine> machines) {
    final cachedAt = _now();

    return _database.transaction(() async {
      await (_database.delete(
        _database.cachedMachines,
      )..where((machine) => machine.lineId.equals(lineId))).go();
      await _database.batch(
        (batch) => batch.insertAllOnConflictUpdate(_database.cachedMachines, [
          for (final machine in machines)
            CachedMachinesCompanion.insert(
              id: machine.id,
              factoryId: machine.factoryId,
              lineId: machine.lineId,
              name: machine.name,
              code: machine.code,
              qrCode: machine.qrCode,
              cachedAt: cachedAt,
            ),
        ]),
      );
    });
  }

  Future<List<LineMachine>> _kept(String lineId) async {
    final rows =
        await (_database.select(_database.cachedMachines)
              ..where((machine) => machine.lineId.equals(lineId))
              ..orderBy([(machine) => OrderingTerm.asc(machine.name)]))
            .get();

    return rows.map(_toDomain).toList();
  }

  /// No answer from the server, or not a real one: a copy is better than nothing.
  static bool _isUnreachable(Failure failure) =>
      failure is NetworkFailure || failure is ServerFailure;

  static LineMachine _toDomain(CachedMachine row) => LineMachine(
    id: row.id,
    factoryId: row.factoryId,
    lineId: row.lineId,
    name: row.name,
    code: row.code,
    qrCode: row.qrCode,
  );

  static List<LineMachine> _machineList(Object? json) {
    if (json is List<Object?>) {
      return [for (final item in json) LineMachine.fromJson(item)];
    }
    throw const FormatException('Unexpected machine list.');
  }
}
