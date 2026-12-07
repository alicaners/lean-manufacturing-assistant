import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';

/// What happened to a queued operation on the server.
/// Features listen to [OutboxSender.outcomes] to update their local records.
sealed class OutboxOutcome {
  const OutboxOutcome(this.operation);

  final OutboxOperation operation;
}

/// The server accepted the operation; [response] is its answer as raw JSON.
final class OutboxAccepted extends OutboxOutcome {
  const OutboxAccepted(super.operation, this.response);

  final Object? response;
}

/// The server refused the operation; trying again would not help.
final class OutboxRejected extends OutboxOutcome {
  const OutboxRejected(super.operation, this.failure);

  final Failure failure;
}

/// Summary of one [OutboxSender.sendDue] call.
class OutboxRun {
  const OutboxRun({
    required this.sent,
    required this.rejected,
    required this.interrupted,
  });

  static const OutboxRun nothing = OutboxRun(
    sent: 0,
    rejected: 0,
    interrupted: false,
  );

  final int sent;
  final int rejected;

  /// Stopped by a failure worth retrying (e.g. no network); the queue waits.
  final bool interrupted;
}

/// Sends the outbox to the server, strictly in order.
///
/// Every operation carries its own id as the Idempotency-Key, so an operation
/// sent again after a lost answer is never applied twice by the server.
@lazySingleton
class OutboxSender {
  OutboxSender(this._outbox, this._api, this._now);

  @factoryMethod
  factory OutboxSender.withSystemClock(OutboxStore outbox, ApiClient api) =>
      OutboxSender(outbox, api, () => DateTime.now().toUtc());

  static const String idempotencyKeyHeader = 'Idempotency-Key';
  static const Duration maxRetryDelay = Duration(minutes: 5);

  final OutboxStore _outbox;
  final ApiClient _api;
  final DateTime Function() _now;
  final StreamController<OutboxOutcome> _outcomes =
      StreamController.broadcast();

  bool _sending = false;

  Stream<OutboxOutcome> get outcomes => _outcomes.stream;

  /// How long to wait before the next try, after the given number of failures:
  /// 2 s, 4 s, 8 s … at most 5 minutes.
  static Duration retryDelay(int failedAttempts) => Duration(
    seconds: min(pow(2, failedAttempts).toInt(), maxRetryDelay.inSeconds),
  );

  /// Sends the user's operations one by one until the queue is empty, its first
  /// operation must wait, or a failure worth retrying stops the run.
  /// A call while a run is going on does nothing: that run will reach new operations too.
  Future<OutboxRun> sendDue(String userId) async {
    if (_sending) {
      return OutboxRun.nothing;
    }

    _sending = true;
    var sent = 0;
    var rejected = 0;

    try {
      while (true) {
        final operation = await _outbox.nextDue(userId, _now());
        if (operation == null) {
          return OutboxRun(sent: sent, rejected: rejected, interrupted: false);
        }

        await _outbox.markSyncing(operation.sequence);
        final result = await _api.send(
          operation.method,
          operation.path,
          body: _decode(operation.body),
          headers: {idempotencyKeyHeader: operation.operationId},
        );

        switch (result) {
          case Ok(:final value):
            await _outbox.remove(operation.sequence);
            sent++;
            _outcomes.add(OutboxAccepted(operation, value));

          case Err(:final failure) when _isWorthRetrying(failure):
            await _outbox.markFailed(
              operation,
              error: failure.runtimeType.toString(),
              retryAt: _now().add(retryDelay(operation.attempts + 1)),
            );
            return OutboxRun(sent: sent, rejected: rejected, interrupted: true);

          case Err(:final failure):
            await _outbox.markRejected(
              operation.sequence,
              failure.runtimeType.toString(),
            );
            rejected++;
            _outcomes.add(OutboxRejected(operation, failure));
        }
      }
    } finally {
      _sending = false;
    }
  }

  /// Failures that may pass by themselves. The others mean the server has
  /// decided, and the same request would be refused again.
  static bool _isWorthRetrying(Failure failure) => switch (failure) {
    NetworkFailure() ||
    ServerFailure() ||
    RateLimitedFailure() ||
    UnauthorizedFailure() ||
    UnknownFailure() => true,
    ValidationFailure() ||
    ForbiddenFailure() ||
    NotFoundFailure() ||
    ConflictFailure() => false,
  };

  static Object? _decode(String? body) =>
      body == null ? null : jsonDecode(body);
}
