import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/push/device_registration.dart';
import 'package:lean_assistant/features/auth/data/session_refresher.dart';
import 'package:lean_assistant/features/auth/data/session_store.dart';
import 'package:lean_assistant/features/auth/domain/auth_repository.dart';
import 'package:lean_assistant/features/auth/domain/auth_session.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/data/user_cache.dart';

/// [AuthRepository] backed by the API's `/api/auth` endpoints.
@LazySingleton(as: AuthRepository)
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(
    this._api,
    this._store,
    this._refresher,
    this._userCache,
    this._devices,
  );

  final ApiClient _api;
  final SessionStore _store;
  final SessionRefresher _refresher;
  final UserCache _userCache;
  final DeviceRegistration _devices;

  @override
  Future<Result<AuthSession>> signIn({
    required String userName,
    required String password,
  }) async {
    final result = await _api.post(
      '/api/auth/login',
      body: {'userName': userName, 'password': password},
      parse: AuthSession.fromJson,
    );

    if (result case Ok(:final value)) {
      await _store.write(value);
    }

    return result;
  }

  @override
  Future<AuthSession?> currentSession() => _store.read();

  /// Shares the refresher with the interceptor, so an explicit refresh
  /// and an automatic one can never run at the same time.
  @override
  Future<Result<AuthSession>> refresh() => _refresher.refresh();

  @override
  Stream<void> get sessionExpired => _refresher.sessionExpired;

  @override
  Future<Result<CurrentUser>> me() async {
    final result = await _api.get('/api/auth/me', parse: CurrentUser.fromJson);

    // Kept for starting the app without a network next time.
    if (result case Ok(:final value)) {
      await _userCache.write(value);
    }

    return result;
  }

  @override
  Future<CurrentUser?> lastKnownUser() => _userCache.read();

  @override
  Future<Result<AuthSession>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final result = await _api.post(
      '/api/auth/change-password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
      parse: AuthSession.fromJson,
    );

    // The old session is closed on the server; only the new one works now.
    if (result case Ok(:final value)) {
      await _store.write(value);
    }

    return result;
  }

  @override
  Future<void> signOut() async {
    // First, while the session still works: the server must know who asks.
    await _devices.stop();

    final session = await _store.read();

    // Forget it on the device first, so signing out works even offline.
    await _store.clear();
    await _userCache.clear();

    if (session != null) {
      // Best effort: if the server cannot be reached, the token simply expires.
      await _api.post<void>(
        '/api/auth/logout',
        body: {'refreshToken': session.refreshToken},
        parse: (_) {},
      );
    }
  }
}
