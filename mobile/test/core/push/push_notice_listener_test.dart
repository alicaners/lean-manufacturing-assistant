import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/push/push_notice.dart';
import 'package:lean_assistant/core/push/push_notice_listener.dart';

import '../../helpers/pump_app.dart';

void main() {
  late StreamController<PushNotice> notices;

  setUp(() => notices = StreamController<PushNotice>());
  tearDown(() => notices.close());

  /// Sends [notice] and waits for its bar to slide in.
  Future<void> arrive(WidgetTester tester, PushNotice notice) async {
    notices.add(notice);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('shows a notification that arrives while the app is open', (
    tester,
  ) async {
    await tester.pumpApp(
      PushNoticeListener(notices: notices.stream, child: const Scaffold()),
    );

    await arrive(
      tester,
      const PushNotice(
        title: 'Yeni duruş',
        body: 'Mekanik kaynaklı bir duruş bildirildi. Müdahale bekleniyor.',
      ),
    );

    expect(find.text('Yeni duruş'), findsOneWidget);
    expect(
      find.text('Mekanik kaynaklı bir duruş bildirildi. Müdahale bekleniyor.'),
      findsOneWidget,
    );
    // Nothing to open without openerFor.
    expect(find.text('Aç'), findsNothing);
  });

  testWidgets('opens the page of the notification from its button', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpApp(
      PushNoticeListener(
        notices: notices.stream,
        openerFor: (notice) => notice.data.isEmpty
            ? null
            : () {
                opened++;
              },
        child: const Scaffold(),
      ),
    );

    await arrive(
      tester,
      const PushNotice(
        title: 'Yeni duruş',
        body: '',
        data: {'type': 'downtime'},
      ),
    );
    await tester.tap(find.text('Aç'));
    await tester.pump();

    expect(opened, 1);
  });
}
