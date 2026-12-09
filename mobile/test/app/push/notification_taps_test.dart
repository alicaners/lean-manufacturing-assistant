import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/push/notification_taps.dart';
import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/core/push/push_notice.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_push_messaging.dart';

const opened = {
  'type': 'downtime',
  'downtimeId': '01a20849-dcda-7c39-b403-0662bf5fe2bd',
  'machineId': '01a20849-dcda-7c39-b403-0662bf5fe2bc',
  'status': 'Open',
};

/// Where a tap on [opened] takes a technician.
const pointedAt =
    '${AppRoutes.activeDowntimes}?${AppRoutes.highlight}='
    '01a20849-dcda-7c39-b403-0662bf5fe2bd';

void main() {
  late FakePushMessaging push;
  late StreamController<AuthState> authStates;
  late MockAuthBloc auth;
  late List<String> openedPages;
  late NotificationTaps taps;

  void startIn(AuthState state) {
    whenListen(auth, authStates.stream, initialState: state);
    taps = NotificationTaps(push, auth, openedPages.add);
  }

  setUp(() {
    push = FakePushMessaging();
    authStates = StreamController<AuthState>.broadcast();
    auth = MockAuthBloc();
    openedPages = [];
  });

  tearDown(() async {
    await taps.stop();
    await authStates.close();
  });

  test('opens the page of a notification tapped in the background', () async {
    startIn(const AuthSignedIn(testTechnician));
    await taps.start();

    push.taps.add(opened);
    await pumpEventQueue();

    expect(openedPages, [pointedAt]);
  });

  test('waits for the session check when the tap started the app', () async {
    push.startedBy = opened;
    startIn(const AuthUnknown());
    await taps.start();
    expect(openedPages, isEmpty);

    authStates.add(const AuthSignedIn(testTechnician));
    await pumpEventQueue();

    expect(openedPages, [pointedAt]);
  });

  test('opens nothing when the session has ended', () async {
    push.startedBy = opened;
    startIn(const AuthUnknown());
    await taps.start();

    authStates
      ..add(const AuthSignedOut())
      // Whoever signs in next starts on the home page as usual.
      ..add(const AuthSignedIn(testTechnician));
    await pumpEventQueue();

    expect(openedPages, isEmpty);
  });

  test('gives an open button only to a notice with a page to open', () async {
    startIn(const AuthSignedIn(testTechnician));

    final withPage = taps.openerFor(
      const PushNotice(title: 'Yeni duruş', body: '', data: opened),
    );
    final withoutPage = taps.openerFor(
      const PushNotice(title: 'Duyuru', body: ''),
    );

    expect(withoutPage, isNull);
    withPage!();
    expect(openedPages, [pointedAt]);
  });
}
