import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/network/connectivity_status.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';

/// Follows the network and the user's waiting writes, for the banner and the
/// sign-out warning. A new one for every screen that shows them.
@injectable
class SyncStatusCubit extends Cubit<SyncStatus> {
  SyncStatusCubit(this._outbox, this._connectivity) : super(SyncStatus.allSent);

  final OutboxStore _outbox;
  final ConnectivityStatus _connectivity;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  /// Starts following; stops when the cubit is closed.
  void watch(String userId) {
    unawaited(_connectivity.isOnline().then(_setOnline));
    _subscriptions
      ..add(_connectivity.changes.listen(_setOnline))
      ..add(_outbox.watchWaitingCount(userId).listen(_setWaiting));
  }

  void _setOnline(bool online) {
    if (!isClosed) emit(state.copyWith(online: online));
  }

  void _setWaiting(int waiting) {
    if (!isClosed) emit(state.copyWith(waiting: waiting));
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
