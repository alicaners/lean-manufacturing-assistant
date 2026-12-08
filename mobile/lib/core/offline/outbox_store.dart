import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_operations.dart';

/// The outbox: writes waiting to be sent, strictly in the order they were made.
///
/// Call [enqueue] inside the same `database.transaction` that saves the local
/// record, so the record and its operation are both kept or neither.
@lazySingleton
class OutboxStore {
  OutboxStore(this._database);

  final AppDatabase _database;

  $OutboxOperationsTable get _operations => _database.outboxOperations;

  /// Adds a write to the end of the user's queue.
  Future<void> enqueue({
    required String operationId,
    required String userId,
    required String method,
    required String path,
    required DateTime now,
    String? body,
    String? entityId,
  }) {
    return _database
        .into(_operations)
        .insert(
          OutboxOperationsCompanion.insert(
            operationId: operationId,
            userId: userId,
            method: method,
            path: path,
            body: Value(body),
            entityId: Value(entityId),
            createdAt: now,
          ),
        );
  }

  /// The operation to send next, or null when the queue is empty or its first
  /// operation must still wait after a failure. The ones behind it wait too:
  /// a later operation may depend on it (e.g. "take" after "report").
  Future<OutboxOperation?> nextDue(String userId, DateTime now) async {
    final first = await _first(userId);

    final waitUntil = first?.nextAttemptAt;
    if (waitUntil != null && waitUntil.isAfter(now)) {
      return null;
    }
    return first;
  }

  /// When the user's first operation may be tried again, if it is waiting after a failure.
  Future<DateTime?> nextRetryAt(String userId) async =>
      (await _first(userId))?.nextAttemptAt;

  /// The user's first operation that has not been refused.
  Future<OutboxOperation?> _first(String userId) {
    return (_database.select(_operations)
          ..where(
            (operation) =>
                operation.userId.equals(userId) &
                operation.status.equalsValue(OutboxStatus.rejected).not(),
          )
          ..orderBy([(operation) => OrderingTerm.asc(operation.sequence)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> markSyncing(int sequence) => _update(
    sequence,
    const OutboxOperationsCompanion(status: Value(OutboxStatus.syncing)),
  );

  /// The server accepted it: it leaves the queue.
  Future<void> remove(int sequence) {
    return (_database.delete(
      _operations,
    )..where((operation) => operation.sequence.equals(sequence))).go();
  }

  /// Sending failed for a reason worth retrying (no network, server error):
  /// it waits until [retryAt], then is sent again.
  Future<void> markFailed(
    OutboxOperation operation, {
    required String error,
    required DateTime retryAt,
  }) {
    return _update(
      operation.sequence,
      OutboxOperationsCompanion(
        status: const Value(OutboxStatus.pending),
        attempts: Value(operation.attempts + 1),
        lastError: Value(error),
        nextAttemptAt: Value(retryAt),
      ),
    );
  }

  /// The server refused it: it stays for the user to see, and stops blocking the others.
  Future<void> markRejected(int sequence, String error) => _update(
    sequence,
    OutboxOperationsCompanion(
      status: const Value(OutboxStatus.rejected),
      lastError: Value(error),
    ),
  );

  /// After the app restarts, operations left "syncing" were cut off mid-send.
  /// They go back to the queue; sending them again is safe thanks to the Idempotency-Key.
  Future<int> resetInterrupted() {
    return (_database.update(_operations)..where(
          (operation) => operation.status.equalsValue(OutboxStatus.syncing),
        ))
        .write(
          const OutboxOperationsCompanion(status: Value(OutboxStatus.pending)),
        );
  }

  /// The connection is back: the user's operations stop waiting out their retry
  /// delay and may be sent at once. Their failed attempts are kept, so a server
  /// that is really down still gets longer and longer pauses.
  Future<int> clearWaits(String userId) {
    return (_database.update(_operations)..where(
          (operation) =>
              operation.userId.equals(userId) &
              operation.status.equalsValue(OutboxStatus.pending),
        ))
        .write(const OutboxOperationsCompanion(nextAttemptAt: Value(null)));
  }

  /// How many of the user's writes are still waiting to reach the server, live.
  Stream<int> watchWaitingCount(String userId) {
    final count = _operations.sequence.count();
    final query = _database.selectOnly(_operations)
      ..addColumns([count])
      ..where(
        _operations.userId.equals(userId) &
            _operations.status.equalsValue(OutboxStatus.rejected).not(),
      );
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<void> _update(int sequence, OutboxOperationsCompanion changes) {
    return (_database.update(_operations)
          ..where((operation) => operation.sequence.equals(sequence)))
        .write(changes);
  }
}
