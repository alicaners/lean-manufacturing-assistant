import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/push/push_notice.dart';
import 'package:lean_assistant/core/push/push_notice_listener.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('shows a notification that arrives while the app is open', (
    tester,
  ) async {
    final notices = StreamController<PushNotice>();
    addTearDown(notices.close);

    await tester.pumpApp(
      PushNoticeListener(notices: notices.stream, child: const Scaffold()),
    );

    notices.add(
      const PushNotice(
        title: 'Yeni duruş',
        body: 'Mekanik kaynaklı bir duruş bildirildi. Müdahale bekleniyor.',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Yeni duruş'), findsOneWidget);
    expect(
      find.text('Mekanik kaynaklı bir duruş bildirildi. Müdahale bekleniyor.'),
      findsOneWidget,
    );
  });
}
