import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/network/connectivity_status.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';

/// The network state, switched by the test.
class _FakeConnectivity implements ConnectivityStatus {
  _FakeConnectivity({required this.online});

  bool online;
  final StreamController<bool> _changes = StreamController.broadcast();

  void change({required bool online}) {
    this.online = online;
    _changes.add(online);
  }

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get changes => _changes.stream;
}

void main() {
  late AppDatabase database;
  late OutboxStore outbox;
  final now = DateTime.utc(2026, 12, 7, 11);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    outbox = OutboxStore(database);
  });

  tearDown(() => database.close());

  Future<void> enqueue(String operationId) {
    return outbox.enqueue(
      operationId: operationId,
      userId: 'user-1',
      method: 'POST',
      path: '/api/downtimes',
      now: now,
    );
  }

  test(
    'shows that the phone is offline and how many writes are waiting',
    () async {
      await enqueue('first');
      await enqueue('second');
      final cubit = SyncStatusCubit(outbox, _FakeConnectivity(online: false))
        ..watch('user-1');

      await expectLater(
        cubit.stream,
        emitsThrough(const SyncStatus(online: false, waiting: 2)),
      );
      await cubit.close();
    },
  );

  test('follows the network coming back', () async {
    final connectivity = _FakeConnectivity(online: false);
    final cubit = SyncStatusCubit(outbox, connectivity)..watch('user-1');
    await expectLater(
      cubit.stream,
      emitsThrough(const SyncStatus(online: false, waiting: 0)),
    );

    final back = expectLater(cubit.stream, emitsThrough(SyncStatus.allSent));
    connectivity.change(online: true);
    await back;

    await cubit.close();
  });
}
