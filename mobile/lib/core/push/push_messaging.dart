import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

/// What the app needs from Firebase Cloud Messaging, behind an interface
/// so the code that uses it can be tested without Firebase.
abstract interface class PushMessaging {
  /// Asks to show notifications (Android 13+ asks once). True when allowed.
  Future<bool> requestPermission();

  /// This phone's token, or null when Firebase cannot give one (e.g. offline).
  Future<String?> token();

  /// A new token when Firebase renews this phone's token.
  Stream<String> get tokenRefreshes;

  /// Drops this phone's token: pushes sent to it no longer arrive.
  Future<void> deleteToken();
}

/// [PushMessaging] on the firebase_messaging plugin.
@LazySingleton(as: PushMessaging)
class FirebasePushMessaging implements PushMessaging {
  // Read when used, not when built: tests that never push need no Firebase.
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Future<void> deleteToken() => _messaging.deleteToken();
}
