import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/auth/data/access_token_provider.dart';
import 'package:lean_assistant/features/auth/data/session_refresher.dart';
import 'package:lean_assistant/features/auth/domain/auth_session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_session_store.dart';

class _MockSessionRefresher extends Mock implements SessionRefresher {}

final _now = DateTime.utc(2026, 12, 8, 14);

AuthSession _session(String accessToken, {required Duration expiresIn}) =>
    AuthSession(
      accessToken: accessToken,
      accessTokenExpiresAt: _now.add(expiresIn),
      refreshToken: 'refresh',
      refreshTokenExpiresAt: _now.add(const Duration(days: 7)),
      mustChangePassword: false,
    );

void main() {
  late _MockSessionRefresher refresher;

  setUp(() => refresher = _MockSessionRefresher());

  AccessTokenProvider providerWith(AuthSession? session) =>
      AccessTokenProvider(FakeSessionStore(session), refresher, () => _now);

  test('gives the stored token while it is still good', () async {
    final tokens = providerWith(
      _session('good', expiresIn: const Duration(minutes: 10)),
    );

    expect(await tokens.current(), 'good');
    verifyNever(() => refresher.refresh());
  });

  test('renews a token that is about to end', () async {
    when(() => refresher.refresh()).thenAnswer(
      (_) async =>
          Ok(_session('fresh', expiresIn: const Duration(minutes: 15))),
    );
    final tokens = providerWith(
      _session('old', expiresIn: const Duration(seconds: 30)),
    );

    expect(await tokens.current(), 'fresh');
  });

  test(
    'gives nothing when the session cannot be renewed or there is none',
    () async {
      when(() => refresher.refresh())
          .thenAnswer((_) async => const Err(UnauthorizedFailure()));

      expect(
        await providerWith(_session('old', expiresIn: Duration.zero)).current(),
        isNull,
      );
      expect(await providerWith(null).current(), isNull);
    },
  );
}
