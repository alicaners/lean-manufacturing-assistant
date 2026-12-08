import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/features/andon/data/api_andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';

/// A server that answers the downtime list by status; a status without an
/// answer behaves like a server that cannot be reached.
class _FakeApi implements ApiClient {
  final Map<String, Object?> byStatus = {};

  @override
  Future<Result<T>> get<T>(
    String path, {
    required JsonParser<T> parse,
    Map<String, Object?>? query,
  }) async {
    final status = query?['status'];
    if (!byStatus.containsKey(status)) {
      return const Err(NetworkFailure());
    }

    final answer = byStatus[status];
    return answer is Failure ? Err(answer) : Ok(parse(answer));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

Map<String, Object?> _page(List<Map<String, Object?>> items) => {
  'items': items,
  'nextCursor': null,
};

Map<String, Object?> _downtime(String id, String status, String openedAt) => {
  'id': id,
  'lineId': 'line-1',
  'machineId': 'm-$id',
  'status': status,
  'reason': 'Electrical',
  'reportedById': 'u-1',
  'openedAt': openedAt,
};

void main() {
  late _FakeApi api;
  late ApiAndonRepository repository;

  setUp(() {
    api = _FakeApi();
    repository = ApiAndonRepository(api);
  });

  test(
    'lists open and in-progress downtimes together, the oldest first',
    () async {
      api.byStatus['Open'] = _page([
        _downtime('newest', 'Open', '2026-12-08T09:30:00Z'),
      ]);
      api.byStatus['InProgress'] = _page([
        _downtime('oldest', 'InProgress', '2026-12-08T09:00:00Z'),
      ]);

      final result = await repository.activeDowntimes();

      final ids = (result as Ok<List<Downtime>>).value.map(
        (downtime) => downtime.id,
      );
      expect(ids, ['oldest', 'newest']);
    },
  );

  test('fails rather than show half of the active downtimes', () async {
    api.byStatus['Open'] = _page([
      _downtime('waiting', 'Open', '2026-12-08T09:30:00Z'),
    ]);
    api.byStatus['InProgress'] = const ServerFailure();

    final result = await repository.activeDowntimes();

    expect((result as Err).failure, isA<ServerFailure>());
  });
}
