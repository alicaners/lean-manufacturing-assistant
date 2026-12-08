import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/network/connectivity_status.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';

/// Decides when the outbox is sent, for the signed-in user only: when they sign in
/// (after putting back operations cut off mid-send), when the network comes back
/// (without waiting out the retry delay), when the app returns to the foreground,
/// when a waiting operation's time has come, and when a feature has just added
/// an operation ([syncNow]).
@lazySingleton
class OutboxSync {
  OutboxSync(this._outbox, this._sender, this._connectivity, this._now);

  @factoryMethod
  factory OutboxSync.withSystemClock(
    OutboxStore outbox,
    OutboxSender sender,
    ConnectivityStatus connectivity,
  ) => OutboxSync(outbox, sender, connectivity, () => DateTime.now().toUtc());

  final OutboxStore _outbox;
  final OutboxSender _sender;
  final ConnectivityStatus _connectivity;
  final DateTime Function() _now;

  String? _userId;
  StreamSubscription<bool>? _connectivitySubscription;
  AppLifecycleListener? _lifecycleListener;
  Timer? _retryTimer;

  /// Starts sending for [userId]. Signing in as someone else stops the previous user's queue.
  Future<void> start(String userId) async {
    if (_userId == userId) {
      await syncNow();
      return;
    }

    await stop();
    _userId = userId;

    await _outbox.resetInterrupted();
    _connectivitySubscription = _connectivity.changes.listen((online) {
      if (online) unawaited(_sendAfterReconnect());
    });
    _lifecycleListener = AppLifecycleListener(
      onResume: () => unawaited(syncNow()),
    );

    await syncNow();
  }

  /// Stops sending: nobody is signed in, so nothing may be sent in anyone's name.
  Future<void> stop() async {
    _userId = null;
    _retryTimer?.cancel();
    _retryTimer = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  /// The connection is back: what waited for it goes now, not when its retry delay ends.
  Future<void> _sendAfterReconnect() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    await _outbox.clearWaits(userId);
    await syncNow();
  }

  /// Sends what is due now, then plans the next try if the queue has to wait.
  Future<void> syncNow() async {
    final userId = _userId;
    if (userId == null) {
      return;
    }

    _retryTimer?.cancel();
    await _sender.sendDue(userId);

    // Signed out (or someone else signed in) while sending: plan nothing for them.
    if (_userId != userId) {
      return;
    }

    final retryAt = await _outbox.nextRetryAt(userId);
    if (retryAt == null || _userId != userId || !retryAt.isAfter(_now())) {
      return;
    }

    _retryTimer?.cancel();
    _retryTimer = Timer(retryAt.difference(_now()), () => unawaited(syncNow()));
  }
}
