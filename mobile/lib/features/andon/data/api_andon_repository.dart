import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/network/cursor_page.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:uuid/uuid.dart';

/// [AndonRepository] on the downtime and organization endpoints.
@LazySingleton(as: AndonRepository)
class ApiAndonRepository implements AndonRepository {
  ApiAndonRepository(this._api, this._newKey);

  @factoryMethod
  factory ApiAndonRepository.withRandomKeys(ApiClient api) =>
      ApiAndonRepository(api, const Uuid().v4);

  /// The API's largest page. A plant with more active downtimes than this
  /// at the same time has a bigger problem than this list.
  static const int pageLimit = 100;

  final ApiClient _api;
  final String Function() _newKey;

  @override
  Future<Result<List<Downtime>>> activeDowntimes() async {
    // Both at the same time: the list waits for the slower one, not for both in turn.
    final (open, inProgress) = await (
      _withStatus(DowntimeStatus.open),
      _withStatus(DowntimeStatus.inProgress),
    ).wait;

    return switch ((open, inProgress)) {
      (Ok(value: final waiting), Ok(value: final working)) => Ok(
        [...waiting, ...working]
          ..sort((a, b) => a.openedAt.compareTo(b.openedAt)),
      ),
      (Err(:final failure), _) || (_, Err(:final failure)) => Err(failure),
    };
  }

  @override
  Future<Result<Downtime>> downtime(String downtimeId) {
    return _api.get('/api/downtimes/$downtimeId', parse: Downtime.fromJson);
  }

  @override
  Future<Result<Map<String, PlantMachine>>> plantMachines(String factoryId) {
    return _api.get(
      '/api/factories/$factoryId/tree',
      parse: PlantMachine.mapFromTree,
    );
  }

  @override
  Future<Result<Downtime>> take(String downtimeId) => _act(downtimeId, 'start');

  @override
  Future<Result<Downtime>> resolve(String downtimeId, {String? note}) =>
      _act(downtimeId, 'resolve', {'note': note});

  @override
  Future<Result<Downtime>> cancel(
    String downtimeId, {
    required String reason,
  }) => _act(downtimeId, 'cancel', {'reason': reason});

  Future<Result<List<Downtime>>> _withStatus(DowntimeStatus status) {
    return _api.get(
      '/api/downtimes',
      query: {'status': status.apiName, 'limit': pageLimit},
      parse: (json) => CursorPage.fromJson(json, Downtime.fromJson).items,
    );
  }

  Future<Result<Downtime>> _act(
    String downtimeId,
    String action, [
    Map<String, Object?>? body,
  ]) {
    return _api.post(
      '/api/downtimes/$downtimeId/$action',
      body: body,
      // One key per tap: if the request is sent again (e.g. after the token
      // was renewed), the server applies it once and answers the same.
      headers: {OutboxSender.idempotencyKeyHeader: _newKey()},
      parse: Downtime.fromJson,
    );
  }
}
