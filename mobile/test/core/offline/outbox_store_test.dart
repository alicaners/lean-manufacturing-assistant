import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_operations.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';

void main() {
  late AppDatabase database;
  late OutboxStore outbox;
  final now = DateTime.utc(2026, 12, 7, 10);

  setUp(() {
    // A fresh database in memory for every test: fast, and nothing is left behind.
    database = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(database);
  });

  tearDown(() => database.close());

  Future<void> enqueue(String operationId, {String userId = 'user-1'}) {
    return outbox.enqueue(
      operationId: operationId,
      userId: userId,
      method: 'POST',
      path: '/api/downtimes',
      body: '{"machineId":"m-1"}',
      now: now,
    );
  }

  test('operations come out in the order they were made', () async {
    await enqueue('first');
    await enqueue('second');

    final first = await outbox.nextDue('user-1', now);
    expect(first?.operationId, 'first');

    await outbox.remove(first!.sequence);
    expect((await outbox.nextDue('user-1', now))?.operationId, 'second');
  });

  test('each user sees only their own queue', () async {
    await enqueue('mine');
    await enqueue('theirs', userId: 'user-2');

    expect((await outbox.nextDue('user-1', now))?.operationId, 'mine');
    expect((await outbox.nextDue('user-2', now))?.operationId, 'theirs');
  });

  test('a failed operation waits, and the ones behind it wait too', () async {
    await enqueue('first');
    await enqueue('second');
    final first = (await outbox.nextDue('user-1', now))!;

    await outbox.markFailed(
      first,
      error: 'No connection',
      retryAt: now.add(const Duration(seconds: 30)),
    );

    expect(await outbox.nextDue('user-1', now), isNull);

    final retried = await outbox.nextDue(
      'user-1',
      now.add(const Duration(seconds: 31)),
    );
    expect(retried?.operationId, 'first');
    expect(retried?.attempts, 1);
    expect(retried?.lastError, 'No connection');
  });

  test(
    'a rejected operation stays but no longer holds up the others',
    () async {
      await enqueue('refused');
      await enqueue('next');
      final refused = (await outbox.nextDue('user-1', now))!;

      await outbox.markRejected(
        refused.sequence,
        'Someone else took the downtime.',
      );

      expect((await outbox.nextDue('user-1', now))?.operationId, 'next');
      final kept = await database.select(database.outboxOperations).get();
      expect(
        kept.map((operation) => operation.status),
        contains(OutboxStatus.rejected),
      );
    },
  );

  test(
    'operations cut off while sending go back to the queue after a restart',
    () async {
      await enqueue('interrupted');
      final operation = (await outbox.nextDue('user-1', now))!;
      await outbox.markSyncing(operation.sequence);

      expect(await outbox.resetInterrupted(), 1);

      final again = await outbox.nextDue('user-1', now);
      expect(again?.operationId, 'interrupted');
      expect(again?.status, OutboxStatus.pending);
    },
  );

  test(
    'the operation is saved together with the local change, or not at all',
    () async {
      final crash = database.transaction(() async {
        await enqueue('lost');
        throw StateError('The local record could not be saved.');
      });

      await expectLater(crash, throwsStateError);
      expect(await outbox.nextDue('user-1', now), isNull);
    },
  );

  test('the waiting count leaves out rejected operations', () async {
    await enqueue('first');
    await enqueue('second');
    final first = (await outbox.nextDue('user-1', now))!;
    await outbox.markRejected(first.sequence, 'Refused');

    expect(await outbox.watchWaitingCount('user-1').first, 1);
  });

  test('a waiting operation is due again once its wait is cleared', () async {
    await enqueue('waiting');
    final operation = (await outbox.nextDue('user-1', now))!;
    await outbox.markFailed(
      operation,
      error: 'NetworkFailure',
      retryAt: now.add(const Duration(minutes: 5)),
    );
    expect(await outbox.nextDue('user-1', now), isNull);

    await outbox.clearWaits('user-1');

    final due = await outbox.nextDue('user-1', now);
    expect(due?.operationId, 'waiting');
    // The failure is still counted: the next pause carries on from there.
    expect(due?.attempts, 1);
  });
}
