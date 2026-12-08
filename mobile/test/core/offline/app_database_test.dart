import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';

void main() {
  final openedAt = DateTime.utc(2026, 12, 8, 9);

  LocalDowntimesCompanion report(String localId) =>
      LocalDowntimesCompanion.insert(
        localId: localId,
        userId: 'user-1',
        machineId: 'machine-1',
        machineName: 'Pres 4',
        reason: DowntimeReason.mechanical,
        openedAt: openedAt,
      );

  CachedMachinesCompanion machine() => CachedMachinesCompanion.insert(
    id: 'machine-1',
    factoryId: 'factory-1',
    lineId: 'line-1',
    name: 'Pres 4',
    code: 'PR-04',
    qrCode: 'qr-pres-4',
    cachedAt: openedAt,
  );

  test('a new database has the downtime and machine tables', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await database.into(database.localDowntimes).insert(report('local-1'));
    final saved = await database.select(database.localDowntimes).getSingle();

    // A new report starts open and waiting to be sent, without a server id.
    expect(saved.status, DowntimeStatus.open);
    expect(saved.syncState, DowntimeSyncState.pending);
    expect(saved.serverId, isNull);
  });

  test('upgrading from version 1 keeps the waiting outbox and adds the new tables', () async {
    final database = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // The database as version 1 of the app left it: only the outbox,
          // with one operation still waiting.
          raw
            ..execute('''
              CREATE TABLE outbox_operations (
                sequence INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                operation_id TEXT NOT NULL UNIQUE,
                user_id TEXT NOT NULL,
                method TEXT NOT NULL,
                path TEXT NOT NULL,
                body TEXT NULL,
                entity_id TEXT NULL,
                status TEXT NOT NULL DEFAULT 'pending',
                attempts INTEGER NOT NULL DEFAULT 0,
                next_attempt_at INTEGER NULL,
                last_error TEXT NULL,
                created_at INTEGER NOT NULL
              )
            ''')
            ..execute(
              'INSERT INTO outbox_operations (operation_id, user_id, method, path, created_at) '
              "VALUES ('op-1', 'user-1', 'POST', '/api/downtimes', 1796720000)",
            )
            ..execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(database.close);

    final kept = await database.select(database.outboxOperations).getSingle();
    expect(kept.operationId, 'op-1');

    await database.into(database.localDowntimes).insert(report('local-1'));
    await database.into(database.cachedMachines).insert(machine());
    expect(await database.select(database.localDowntimes).get(), hasLength(1));
    expect(await database.select(database.cachedMachines).get(), hasLength(1));
  });
}
