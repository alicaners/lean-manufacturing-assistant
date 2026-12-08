import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/network/connectivity_status.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_operations.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/core/offline/outbox_sync.dart';
import 'package:mocktail/mocktail.dart';

class _MockOutboxSender extends Mock implements OutboxSender {}

/// The network state, switched by the test.
class _FakeConnectivity implements ConnectivityStatus {
  _FakeConnectivity(this.changes);

  @override
  final Stream<bool> changes;

  @override
  Future<bool> isOnline() async => true;
}

void main() {
  // AppLifecycleListener needs Flutter's bindings.
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late OutboxStore outbox;
  late _MockOutboxSender sender;
  late StreamController<bool> network;
  late OutboxSync sync;
  final now = DateTime.utc(2026, 12, 7, 10);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(database);
    sender = _MockOutboxSender();
    network = StreamController<bool>.broadcast();
    when(() => sender.sendDue(any()))
        .thenAnswer((_) async => OutboxRun.nothing);
    sync = OutboxSync(
      outbox,
      sender,
      _FakeConnectivity(network.stream),
      () => now,
    );
  });

  tearDown(() async {
    await sync.stop();
    await network.close();
    await database.close();
  });

  Future<void> enqueue(String operationId, DateTime at) {
    return outbox.enqueue(
      operationId: operationId,
      userId: 'user-1',
      method: 'POST',
      path: '/api/downtimes',
      now: at,
    );
  }

  test(
    'signing in puts back operations cut off mid-send, then sends',
    () async {
      await enqueue('interrupted', now);
      final operation = (await outbox.nextDue('user-1', now))!;
      await outbox.markSyncing(operation.sequence);

      await sync.start('user-1');

      verify(() => sender.sendDue('user-1')).called(1);
      expect(
        (await outbox.nextDue('user-1', now))?.status,
        OutboxStatus.pending,
      );
    },
  );

  test('the network coming back sends again; losing it does not', () async {
    await sync.start('user-1');
    clearInteractions(sender);

    network.add(false);
    await pumpEventQueue();
    verifyNever(() => sender.sendDue(any()));

    network.add(true);
    await pumpEventQueue();
    verify(() => sender.sendDue('user-1')).called(1);
  });

  test('the network coming back ends the wait after a failure', () async {
    await enqueue('waiting', now);
    final operation = (await outbox.nextDue('user-1', now))!;
    await outbox.markFailed(
      operation,
      error: 'NetworkFailure',
      retryAt: now.add(const Duration(minutes: 5)),
    );
    await sync.start('user-1');
    clearInteractions(sender);

    network.add(true);
    await pumpEventQueue();

    // Due now, not in five minutes, and sent.
    expect(await outbox.nextDue('user-1', now), isNotNull);
    verify(() => sender.sendDue('user-1')).called(1);
  });

  test('after signing out nothing is sent', () async {
    await sync.start('user-1');
    await sync.stop();
    clearInteractions(sender);

    network.add(true);
    await pumpEventQueue();
    await sync.syncNow();

    verifyNever(() => sender.sendDue(any()));
  });

  test(
    'an operation waiting after a failure is sent when its time comes',
    () async {
      // A real clock: the test waits for the retry to happen.
      DateTime clock() => DateTime.now().toUtc();
      final realSync = OutboxSync(
        outbox,
        sender,
        _FakeConnectivity(network.stream),
        clock,
      );
      await enqueue('waiting', clock());
      final operation = (await outbox.nextDue('user-1', clock()))!;
      await outbox.markFailed(
        operation,
        error: 'No connection',
        retryAt: clock().add(const Duration(seconds: 1)),
      );

      await realSync.start('user-1');
      verify(() => sender.sendDue('user-1')).called(1);

      await Future<void>.delayed(const Duration(seconds: 2));
      verify(() => sender.sendDue('user-1')).called(1);

      await realSync.stop();
    },
  );
}
