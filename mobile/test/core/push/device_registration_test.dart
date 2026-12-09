import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/push/device_registration.dart';

import '../../helpers/fake_push_messaging.dart';

/// A server that accepts everything and remembers what it was asked.
class _FakeApi implements ApiClient {
  final List<String> calls = [];

  @override
  Future<Result<T>> post<T>(
    String path, {
    required JsonParser<T> parse,
    Object? body,
    Map<String, String>? headers,
  }) async {
    calls.add('POST $path ${(body! as Map)['token']}');
    return Ok(parse(null));
  }

  @override
  Future<Result<Object?>> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    calls.add('$method $path');
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

void main() {
  late FakePushMessaging push;
  late _FakeApi api;
  late DeviceRegistration devices;

  setUp(() {
    push = FakePushMessaging();
    api = _FakeApi();
    devices = DeviceRegistration(push, api);
  });

  test('asks to show notifications and registers this phone', () async {
    await devices.start();

    expect(push.permissionAsked, isTrue);
    expect(api.calls, ['POST /api/devices token-1']);
  });

  test('registers the token Firebase renews', () async {
    await devices.start();

    push.renewals.add('token-2');
    await pumpEventQueue();

    expect(api.calls.last, 'POST /api/devices token-2');
  });

  test('takes the phone back and drops its token on signing out', () async {
    await devices.start();

    await devices.stop();

    expect(api.calls.last, 'DELETE /api/devices/token-1');
    expect(push.tokenDeleted, isTrue);
  });
}
