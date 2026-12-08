import 'package:drift/drift.dart';
import 'package:lean_assistant/core/offline/outbox_operations.dart';
import 'package:lean_assistant/features/andon/data/andon_tables.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';

part 'app_database.g.dart';

/// The app's local SQLite database: the outbox, and the offline copies of
/// records as the features need them.
@DriftDatabase(tables: [OutboxOperations, LocalDowntimes, CachedMachines])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Raised with every change to the tables, together with a step in [migration].
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Version 2: downtimes reported on this phone and the machines of the user's line.
      // The outbox from version 1 stays as it is, with anything still waiting in it.
      if (from < 2) {
        await m.createTable(localDowntimes);
        await m.createTable(cachedMachines);
      }
    },
  );
}
