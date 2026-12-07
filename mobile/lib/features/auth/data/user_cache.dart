import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';

/// The signed-in user's profile as the server last returned it, kept on the device
/// so the app can start without a network (docs/adr/0002-offline-first.md).
abstract interface class UserCache {
  Future<CurrentUser?> read();

  Future<void> write(CurrentUser user);

  Future<void> clear();
}

/// [UserCache] in the same encrypted storage as the session.
@LazySingleton(as: UserCache)
class SecureUserCache implements UserCache {
  SecureUserCache(this._storage);

  static const String storageKey = 'auth.user';

  final FlutterSecureStorage _storage;

  @override
  Future<CurrentUser?> read() async {
    try {
      final raw = await _storage.read(key: storageKey);
      return raw == null ? null : CurrentUser.fromJson(jsonDecode(raw));
    } on FormatException {
      // Written by an older app version or damaged: as if nothing were kept.
      await clear();
      return null;
    } on PlatformException {
      // The encryption key is gone, e.g. after restoring a backup on a new phone.
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(CurrentUser user) {
    return _storage.write(key: storageKey, value: jsonEncode(user.toJson()));
  }

  @override
  Future<void> clear() => _storage.delete(key: storageKey);
}
