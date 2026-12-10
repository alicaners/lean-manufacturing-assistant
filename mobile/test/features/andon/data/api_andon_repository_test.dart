import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/network/cursor_page.dart';
import 'package:lean_assistant/features/andon/data/api_andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/repair_time_summary.dart';

/// A server that answers the downtime list by status, and one downtime and
/// the actions by path; anything without an answer behaves like a server
/// that cannot be reached.
class _FakeApi implements ApiClient {
  final Map<String, Object?> byStatus = {};
  final Map<String, Object?> byPath = {};
  final List<({String path, Object? body, Map<String, String>? headers})>
  posted = [];
  final List<Map<String, Object?>?> queries = [];

  @override
  Future<Result<T>> get<T>(
    String path, {
    required JsonParser<T> parse,
    Map<String, Object?>? query,
  }) async {
    queries.add(query);
    if (byPath.containsKey(path)) return _answer(byPath[path], parse);

    final status = query?['status'];
    if (!byStatus.containsKey(status)) {
      return const Err(NetworkFailure());
    }
    return _answer(byStatus[status], parse);
  }

  @override
  Future<Result<T>> post<T>(
    String path, {
    required JsonParser<T> parse,
    Object? body,
    Map<String, String>? headers,
  }) async {
    posted.add((path: path, body: body, headers: headers));
    if (!byPath.containsKey(path)) {
      return const Err(NetworkFailure());
    }
    return _answer(byPath[path], parse);
  }

  static Result<T> _answer<T>(Object? answer, JsonParser<T> parse) =>
      answer is Failure ? Err(answer) : Ok(parse(answer));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

Map<String, Object?> _page(List<Map<String, Object?>> items) => {
  'items': items,
  'nextCursor': null,
};

Map<String, Object?> _downtime(
  String id,
  String status,
  String openedAt, {
  String? technicianId,
}) => {
  'id': id,
  'lineId': 'line-1',
  'machineId': 'm-$id',
  'status': status,
  'reason': 'Electrical',
  'reportedById': 'u-1',
  'openedAt': openedAt,
  'technicianId': technicianId,
};

void main() {
  late _FakeApi api;
  late ApiAndonRepository repository;

  setUp(() {
    api = _FakeApi();
    repository = ApiAndonRepository(api, () => 'key-1');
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

  test('takes a downtime with its own Idempotency-Key', () async {
    api.byPath['/api/downtimes/d-1/start'] = _downtime(
      'd-1',
      'InProgress',
      '2026-12-08T09:00:00Z',
      technicianId: 'tech-1',
    );

    final result = await repository.take('d-1');

    expect((result as Ok<Downtime>).value.status, DowntimeStatus.inProgress);
    expect(api.posted.single.headers, {'Idempotency-Key': 'key-1'});
  });

  test('sends the note with a resolve and the reason with a cancel', () async {
    await repository.resolve('d-1', note: 'Kalıp değişti');
    await repository.cancel('d-2', reason: 'Yanlışlıkla bildirildi');

    // Compared apart: a record compares the maps inside it by identity, not content.
    expect(api.posted.map((request) => request.path), [
      '/api/downtimes/d-1/resolve',
      '/api/downtimes/d-2/cancel',
    ]);
    expect(api.posted.map((request) => request.body), [
      {'note': 'Kalıp değişti'},
      {'reason': 'Yanlışlıkla bildirildi'},
    ]);
  });

  test('reads one downtime as it stands now', () async {
    api.byPath['/api/downtimes/d-1'] = _downtime(
      'd-1',
      'Resolved',
      '2026-12-08T09:00:00Z',
      technicianId: 'tech-1',
    );

    final result = await repository.downtime('d-1');

    expect((result as Ok<Downtime>).value.status, DowntimeStatus.resolved);
  });

  test('asks for one page of the history with the filters set', () async {
    api.byStatus['Resolved'] = {
      'items': [_downtime('d-1', 'Resolved', '2026-12-08T09:00:00Z')],
      'nextCursor': 'next',
    };

    final result = await repository.history(
      const DowntimeHistoryFilter(
        status: DowntimeStatus.resolved,
        machineId: 'm-1',
      ),
      since: DateTime.utc(2026, 12, 1),
      cursor: 'page-2',
    );

    final page = (result as Ok<CursorPage<Downtime>>).value;
    expect(page.items.single.id, 'd-1');
    expect(page.nextCursor, 'next');
    expect(api.queries.single, {
      'status': 'Resolved',
      'machineId': 'm-1',
      'from': '2026-12-01T00:00:00.000Z',
      'cursor': 'page-2',
      'limit': ApiAndonRepository.historyPageSize,
    });
  });

  test('leaves out the filters that are not set', () async {
    await repository.history(
      const DowntimeHistoryFilter(),
      since: DateTime.utc(2026, 12, 1),
    );

    expect(api.queries.single?.keys, ['from', 'limit']);
  });

  test('reads the MTTR of a machine for a period', () async {
    api.byPath['/api/downtimes/mttr'] = {
      'meanTimeToRepairSeconds': 900,
      'resolvedCount': 4,
    };

    final result = await repository.repairTimes(
      from: DateTime.utc(2026, 11, 10),
      to: DateTime.utc(2026, 12, 10),
      machineId: 'm-1',
    );

    final summary = (result as Ok<RepairTimeSummary>).value;
    expect(summary.meanTimeToRepair, const Duration(minutes: 15));
    expect(summary.resolvedCount, 4);
    expect(api.queries.single, {
      'from': '2026-11-10T00:00:00.000Z',
      'to': '2026-12-10T00:00:00.000Z',
      'machineId': 'm-1',
    });
  });

  test('has no MTTR when nothing was resolved', () async {
    api.byPath['/api/downtimes/mttr'] = {
      'meanTimeToRepairSeconds': null,
      'resolvedCount': 0,
    };

    final result = await repository.repairTimes(
      from: DateTime.utc(2026, 11, 10),
      to: DateTime.utc(2026, 12, 10),
    );

    expect((result as Ok<RepairTimeSummary>).value.meanTimeToRepair, isNull);
  });
}
