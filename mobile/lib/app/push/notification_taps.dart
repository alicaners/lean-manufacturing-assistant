import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/push/notification_route.dart';
import 'package:lean_assistant/core/push/push_messaging.dart';
import 'package:lean_assistant/core/push/push_notice.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// Opens the right page when a notification is tapped: in the background,
/// from a closed app, or from the bar shown while the app is open.
class NotificationTaps {
  NotificationTaps(this._push, this._auth, this._open);

  final PushMessaging _push;
  final AuthBloc _auth;
  final void Function(String location) _open;

  final List<StreamSubscription<Object?>> _subscriptions = [];

  /// A tapped notification waiting until we know who is signed in.
  Map<String, String>? _pending;

  /// Starts listening, and handles the notification that started the app.
  Future<void> start() async {
    _subscriptions
      ..add(_push.openedNotices.listen(_tapped))
      ..add(_auth.stream.listen(_openIfReady));

    final initial = await _push.initialNotice();
    if (initial != null) _tapped(initial);
  }

  /// Stops listening.
  Future<void> stop() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }

  /// What the "open" button of a notice shown in the app does, or null when
  /// the notice has no page to open for this user (then there is no button).
  VoidCallback? openerFor(PushNotice notice) {
    final route = _routeFor(_auth.state, notice.data);
    if (route == null) return null;
    return () => _open(route);
  }

  void _tapped(Map<String, String> data) {
    _pending = data;
    _openIfReady(_auth.state);
  }

  void _openIfReady(AuthState auth) {
    final data = _pending;
    if (data == null) return;

    switch (auth) {
      case AuthSignedIn():
        _pending = null;
        final route = _routeFor(auth, data);
        if (route != null) _open(route);
      case AuthSignedOut():
        // The notification was for a session that has ended.
        _pending = null;
      case AuthUnknown() || AuthUnavailable():
        // A closed app is still checking the stored session: wait for it.
        break;
    }
  }

  static String? _routeFor(AuthState auth, Map<String, String> data) =>
      switch (auth) {
        AuthSignedIn(:final user) => notificationRoute(user, data),
        _ => null,
      };
}

/// Opens [location] on top of the page on screen, so Back returns to it.
/// When that page is already on screen, it is opened again in its place,
/// to point out the new notification's downtime.
/// Waits a frame first: right after signing in, the router is still moving
/// from the splash page to the home page.
void Function(String location) openOnTop(GoRouter router) {
  return (location) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final current = router.routerDelegate.currentConfiguration.uri.path;
        if (current == Uri.parse(location).path) {
          unawaited(router.pushReplacement(location));
        } else {
          unawaited(router.push(location));
        }
      })
      // A frame may not be on its way while the app is waking up.
      ..scheduleFrame();
  };
}
