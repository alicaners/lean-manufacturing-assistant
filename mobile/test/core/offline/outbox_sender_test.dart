import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late AppDatabase database;
  late OutboxStore outbox;
  late _MockApiClient api;
  late OutboxSender sender;
  late DateTime now;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(database);
    api = _MockApiClient();
    now = DateTime.utc(2026, 12, 7, 10);
    sender = OutboxSender(outbox, api, () => now);
  });

  tearDown(() => database.close());

  Future<void> enqueue(String operationId, {String path = '/api/downtimes'}) {
    return outbox.enqueue(
      operationId: operationId,
      userId: 'user-1',
      method: 'POST',
      path: path,
      body: '{"machineId":"m-1"}',
      now: now,
    );
  }

  When<Future<Result<Object?>>> whenSent({String? path}) {
    return when(
      () => api.send(
        any(),
        path ?? any(),
        body: any(named: 'body'),
        headers: any(named: 'headers'),
      ),
    );
  }

  test('sends the queue in order, each with its own Idempotency-Key, and empties it', () async {
    await enqueue('first');
    await enqueue('second');
    whenSent().thenAnswer((_) async => const Ok<Object?>({'id': 'd-1'}));
    final accepted = <String>[];
    final subscription = sender.outcomes.listen(
      (outcome) => accepted.add(outcome.operation.operationId),
    );

    final run = await sender.sendDue('user-1');
    await pumpEventQueue();

    expect(run.sent, 2);
    final headers = verify(
      () => api.send(
        'POST',
        '/api/downtimes',
        body: any(named: 'body', that: equals({'machineId': 'm-1'})),
        headers: captureAny(named: 'headers'),
      ),
    ).captured;
    expect(
      headers.map(
        (sent) =>
            (sent as Map<String, String>)[OutboxSender.idempotencyKeyHeader],
      ),
      ['first', 'second'],
    );
    expect(accepted, ['first', 'second']);
    expect(await outbox.nextDue('user-1', now), isNull);
    await subscription.cancel();
  });

  test(
    'a network failure keeps the operation for later and stops the run',
    () async {
      await enqueue('first');
      await enqueue('second');
      whenSent().thenAnswer((_) async => const Err<Object?>(NetworkFailure()));

      final run = await sender.sendDue('user-1');

      expect(run.interrupted, isTrue);
      expect(run.sent, 0);
      verify(
        () => api.send(
          any(),
          any(),
          body: any(named: 'body'),
          headers: any(named: 'headers'),
        ),
      ).called(1);

      // The first failure waits 2 seconds.
      expect(await outbox.nextDue('user-1', now), isNull);
      final retried = await outbox.nextDue(
        'user-1',
        now.add(const Duration(seconds: 3)),
      );
      expect(retried?.operationId, 'first');
      expect(retried?.attempts, 1);
    },
  );

  test(
    'an operation the server refuses is set aside, and the rest go on',
    () async {
      await enqueue('refused', path: '/api/downtimes/d-1/start');
      await enqueue('next');
      whenSent(path: '/api/downtimes/d-1/start').thenAnswer(
        (_) async => const Err<Object?>(
          ConflictFailure(
            problem: {
              'downtime': {'status': 'InProgress'},
            },
          ),
        ),
      );
      whenSent(path: '/api/downtimes')
          .thenAnswer((_) async => const Ok<Object?>(null));
      final outcomes = <OutboxOutcome>[];
      final subscription = sender.outcomes.listen(outcomes.add);

      final run = await sender.sendDue('user-1');
      await pumpEventQueue();

      expect(run.rejected, 1);
      expect(run.sent, 1);
      final rejection = outcomes.whereType<OutboxRejected>().single;
      expect(rejection.operation.operationId, 'refused');
      expect(
        (rejection.failure as ConflictFailure).problem['downtime'],
        isNotNull,
      );
      await subscription.cancel();
    },
  );

  test('a second run while one is sending sends nothing twice', () async {
    await enqueue('only');
    final answer = Completer<Result<Object?>>();
    whenSent().thenAnswer((_) => answer.future);

    final first = sender.sendDue('user-1');
    final second = await sender.sendDue('user-1');
    answer.complete(const Ok<Object?>(null));

    expect(second.sent, 0);
    expect((await first).sent, 1);
    verify(
      () => api.send(
        any(),
        any(),
        body: any(named: 'body'),
        headers: any(named: 'headers'),
      ),
    ).called(1);
  });

  test('the wait doubles after every failure, up to five minutes', () {
    expect(OutboxSender.retryDelay(1), const Duration(seconds: 2));
    expect(OutboxSender.retryDelay(3), const Duration(seconds: 8));
    expect(OutboxSender.retryDelay(9), const Duration(minutes: 5));
  });
}
