import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/push/push_notice.dart';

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

  /// Notifications that arrive while the app is open. Android shows the
  /// others itself, but not these.
  Stream<PushNotice> get foregroundNotices;

  /// What a notification was about, when it is tapped while the app is in
  /// the background.
  Stream<Map<String, String>> get openedNotices;

  /// What the notification that started a closed app was about, or null
  /// when the app was started some other way.
  Future<Map<String, String>?> initialNotice();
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

  @override
  Stream<PushNotice> get foregroundNotices => FirebaseMessaging.onMessage
      .map(_noticeOf)
      .where((notice) => notice != null)
      .cast<PushNotice>();

  @override
  Stream<Map<String, String>> get openedNotices =>
      FirebaseMessaging.onMessageOpenedApp.map(_dataOf);

  @override
  Future<Map<String, String>?> initialNotice() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _dataOf(message);
  }

  /// Null for a data-only message: there is nothing to show.
  static PushNotice? _noticeOf(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return null;

    return PushNotice(
      title: notification.title ?? '',
      body: notification.body ?? '',
      data: _dataOf(message),
    );
  }

  /// The message's data as text: Firebase types its values loosely.
  static Map<String, String> _dataOf(RemoteMessage message) => {
    for (final MapEntry(:key, :value) in message.data.entries) key: '$value',
  };
}
