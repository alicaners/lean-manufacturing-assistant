import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/network/cursor_page.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';

/// [AndonRepository] on the downtime and organization endpoints.
@LazySingleton(as: AndonRepository)
class ApiAndonRepository implements AndonRepository {
  ApiAndonRepository(this._api);

  /// The API's largest page. A plant with more active downtimes than this
  /// at the same time has a bigger problem than this list.
  static const int pageLimit = 100;

  final ApiClient _api;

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
  Future<Result<Map<String, PlantMachine>>> plantMachines(String factoryId) {
    return _api.get(
      '/api/factories/$factoryId/tree',
      parse: PlantMachine.mapFromTree,
    );
  }

  Future<Result<List<Downtime>>> _withStatus(DowntimeStatus status) {
    return _api.get(
      '/api/downtimes',
      query: {'status': status.apiName, 'limit': pageLimit},
      parse: (json) => CursorPage.fromJson(json, Downtime.fromJson).items,
    );
  }
}
