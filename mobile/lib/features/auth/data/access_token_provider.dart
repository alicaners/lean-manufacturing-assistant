import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/auth/data/session_refresher.dart';
import 'package:lean_assistant/features/auth/data/session_store.dart';

/// An access token that is still good, for connections that do not go through
/// Dio and its AuthInterceptor (the SignalR hub).
@lazySingleton
class AccessTokenProvider {
  AccessTokenProvider(this._store, this._refresher, this._now);

  @factoryMethod
  factory AccessTokenProvider.withSystemClock(
    SessionStore store,
    SessionRefresher refresher,
  ) => AccessTokenProvider(store, refresher, () => DateTime.now().toUtc());

  /// A token that ends within this time is renewed first, so a connection
  /// is not opened with a token the server is about to refuse.
  static const Duration margin = Duration(minutes: 1);

  final SessionStore _store;
  final SessionRefresher _refresher;
  final DateTime Function() _now;

  /// Null when nobody is signed in or the session could not be renewed.
  Future<String?> current() async {
    final session = await _store.read();
    if (session == null) return null;

    if (session.accessTokenExpiresAt.isAfter(_now().add(margin))) {
      return session.accessToken;
    }

    return switch (await _refresher.refresh()) {
      Ok(:final value) => value.accessToken,
      Err() => null,
    };
  }
}
