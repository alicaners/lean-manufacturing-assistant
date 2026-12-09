import 'dart:async';

import 'package:lean_assistant/core/push/push_messaging.dart';
import 'package:lean_assistant/core/push/push_notice.dart';

/// Firebase as the test sets it up: one token, renewed by hand.
class FakePushMessaging implements PushMessaging {
  FakePushMessaging({this.currentToken = 'token-1'});

  String? currentToken;
  bool permissionAsked = false;
  bool tokenDeleted = false;
  final StreamController<String> renewals =
      StreamController<String>.broadcast();
  final StreamController<PushNotice> notices =
      StreamController<PushNotice>.broadcast();
  final StreamController<Map<String, String>> taps =
      StreamController<Map<String, String>>.broadcast();

  /// What the notification that started the app was about, if one did.
  Map<String, String>? startedBy;

  @override
  Future<bool> requestPermission() async {
    permissionAsked = true;
    return true;
  }

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenRefreshes => renewals.stream;

  @override
  Future<void> deleteToken() async {
    tokenDeleted = true;
    currentToken = null;
  }

  @override
  Stream<PushNotice> get foregroundNotices => notices.stream;

  @override
  Stream<Map<String, String>> get openedNotices => taps.stream;

  @override
  Future<Map<String, String>?> initialNotice() async => startedBy;
}
