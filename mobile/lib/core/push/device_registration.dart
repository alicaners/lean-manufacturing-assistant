import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/push/push_messaging.dart';

/// Tells the server which phone gets the signed-in user's push notifications,
/// and takes it back on signing out.
@lazySingleton
class DeviceRegistration {
  DeviceRegistration(this._push, this._api);

  /// Signing out waits at most this long for each step: it must work offline too.
  static const Duration signOutWait = Duration(seconds: 3);

  final PushMessaging _push;
  final ApiClient _api;

  StreamSubscription<String>? _renewals;
  String? _registered;

  /// After signing in: asks to show notifications and registers this phone's
  /// token, now and whenever Firebase renews it.
  Future<void> start() async {
    _renewals ??= _push.tokenRefreshes.listen(
      (token) => unawaited(_register(token)),
    );

    // Asked once; the answer changes nothing else. Without it the active
    // downtimes screen still works, only nothing pops up.
    await _push.requestPermission();

    final token = await _push.token();
    if (token != null) await _register(token);
  }

  /// Before signing out, while the session still works: this phone stops
  /// getting the user's notifications.
  Future<void> stop() async {
    await _renewals?.cancel();
    _renewals = null;

    final token = _registered;
    _registered = null;
    if (token != null) {
      await _briefly(
        _api.send('DELETE', '/api/devices/${Uri.encodeComponent(token)}'),
      );
    }

    // Whatever the server heard: once the token is dropped, pushes for the
    // old user no longer reach this phone, which may be the next shift's.
    await _briefly(_push.deleteToken());
  }

  Future<void> _register(String token) async {
    final result = await _api.post<void>(
      '/api/devices',
      body: {'token': token},
      parse: (_) {},
    );
    // On failure (e.g. offline) the next sign-in or app start tries again.
    if (result is Ok) _registered = token;
  }

  static Future<void> _briefly(Future<Object?> work) async {
    try {
      await work.timeout(signOutWait);
    } on Object {
      // Best effort: signing out goes on regardless.
    }
  }
}
