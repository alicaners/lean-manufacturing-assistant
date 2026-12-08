import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/features/andon/data/cached_machine_catalog.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';

/// A server that answers each path with the JSON or the failure the test sets.
/// A path without an answer behaves like a server that cannot be reached.
class _FakeApi implements ApiClient {
  final Map<String, Object?> answers = {};
  final List<String> requested = [];

  @override
  Future<Result<T>> get<T>(
    String path, {
    required JsonParser<T> parse,
    Map<String, Object?>? query,
  }) async {
    requested.add(path);
    if (!answers.containsKey(path)) {
      return const Err(NetworkFailure());
    }

    final answer = answers[path];
    return answer is Failure ? Err(answer) : Ok(parse(answer));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

Map<String, Object?> _machine(String id, String name, String qrCode) => {
  'id': id,
  'factoryId': 'factory-1',
  'lineId': 'line-1',
  'name': name,
  'code': 'PR-$id',
  'qrCode': qrCode,
};

void main() {
  const linePath = '/api/lines/line-1/machines';

  late AppDatabase database;
  late _FakeApi api;
  late CachedMachineCatalog catalog;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    api = _FakeApi();
    catalog = CachedMachineCatalog(
      api,
      database,
      () => DateTime.utc(2026, 12, 8, 10),
    );
  });

  tearDown(() => database.close());

  List<String> namesIn(Result<List<LineMachine>> result) => switch (result) {
    Ok(:final value) => value.map((machine) => machine.name).toList(),
    Err(:final failure) => fail('Expected machines, got $failure'),
  };

  test('keeps the machines of the line and gives them back when the server cannot be reached', () async {
    api.answers[linePath] = [
      _machine('1', 'Pres 4', 'qr-pres-4'),
      _machine('2', 'Boya 1', 'qr-boya-1'),
    ];
    expect(namesIn(await catalog.lineMachines('line-1')), ['Pres 4', 'Boya 1']);

    api.answers.remove(linePath);

    // Without a network: the copy on the phone, by name.
    expect(namesIn(await catalog.lineMachines('line-1')), ['Boya 1', 'Pres 4']);
  });

  test('tells that there is no connection when nothing is kept', () async {
    final result = await catalog.lineMachines('line-1');

    expect(result, isA<Err<List<LineMachine>>>());
    expect((result as Err).failure, isA<NetworkFailure>());
  });

  test(
    'does not show the kept copy when the server refuses the line',
    () async {
      api.answers[linePath] = [_machine('1', 'Pres 4', 'qr-pres-4')];
      await catalog.lineMachines('line-1');

      api.answers[linePath] = const ForbiddenFailure();
      final result = await catalog.lineMachines('line-1');

      expect((result as Err).failure, isA<ForbiddenFailure>());
    },
  );

  test(
    'finds a kept machine by its QR code without asking the server',
    () async {
      api.answers[linePath] = [_machine('1', 'Pres 4', 'qr-pres-4')];
      await catalog.lineMachines('line-1');
      api.requested.clear();

      final result = await catalog.findByQrCode('qr-pres-4');

      expect((result as Ok<LineMachine>).value.name, 'Pres 4');
      expect(api.requested, isEmpty);
    },
  );

  test('asks the server for a machine that is not kept', () async {
    api.answers['/api/machines/by-qr/qr-boya-1'] = _machine(
      '2',
      'Boya 1',
      'qr-boya-1',
    );

    final result = await catalog.findByQrCode('qr-boya-1');

    expect((result as Ok<LineMachine>).value.name, 'Boya 1');
  });
}
