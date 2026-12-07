import 'package:drift/drift.dart';
import 'package:lean_assistant/core/offline/outbox_operations.dart';

part 'app_database.g.dart';

/// The app's local SQLite database: the outbox now, and the offline copies
/// of records (downtimes first) as the features need them.
@DriftDatabase(tables: [OutboxOperations])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Raised with every change to the tables, together with a migration step.
  @override
  int get schemaVersion => 1;
}
