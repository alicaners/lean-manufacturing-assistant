import 'package:drift/drift.dart';

/// Where an operation is in the queue.
enum OutboxStatus {
  /// Waiting to be sent, for the first time or again after a failure.
  pending,

  /// Being sent right now.
  syncing,

  /// The server refused it (e.g. someone else had already taken the downtime).
  /// It stays for the user to see, out of the way of the operations after it.
  rejected,
}

/// Writes waiting to be sent to the server, in the order they were made
/// (docs/adr/0002-offline-first.md).
@DataClassName('OutboxOperation')
class OutboxOperations extends Table {
  /// Position in the queue: operations are sent strictly in this order.
  IntColumn get sequence => integer().autoIncrement()();

  /// Given when the operation is made and sent as the Idempotency-Key,
  /// so sending it again never applies it twice.
  TextColumn get operationId => text().unique()();

  /// The queue belongs to the user who made the operations.
  TextColumn get userId => text()();

  TextColumn get method => text()();

  TextColumn get path => text()();

  /// The request body as JSON, if there is one.
  TextColumn get body => text().nullable()();

  /// The local record the operation is about, so its status can be updated after sending.
  TextColumn get entityId => text().nullable()();

  TextColumn get status => textEnum<OutboxStatus>().withDefault(
    Constant(OutboxStatus.pending.name),
  )();

  /// How many times sending has failed.
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Not sent before this time; moved later after every failure.
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();

  TextColumn get lastError => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
}
