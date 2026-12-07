import 'package:lean_assistant/features/auth/data/session_store.dart';
import 'package:lean_assistant/features/auth/data/user_cache.dart';
import 'package:lean_assistant/features/auth/domain/auth_session.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';

/// Keeps the session in memory instead of the phone's encrypted storage.
class FakeSessionStore implements SessionStore {
  FakeSessionStore([this.session]);

  AuthSession? session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> write(AuthSession value) async {
    session = value;
  }

  @override
  Future<void> clear() async {
    session = null;
  }
}

/// Keeps the profile in memory instead of the phone's encrypted storage.
class FakeUserCache implements UserCache {
  FakeUserCache([this.user]);

  CurrentUser? user;

  @override
  Future<CurrentUser?> read() async => user;

  @override
  Future<void> write(CurrentUser value) async {
    user = value;
  }

  @override
  Future<void> clear() async {
    user = null;
  }
}
