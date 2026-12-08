import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/offline/sync_banner.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';

import '../../helpers/fake_sync_status.dart';
import '../../helpers/pump_app.dart';

void main() {
  tearDown(getIt.reset);

  Future<void> pumpBanner(WidgetTester tester, SyncStatus status) async {
    getIt.registerFactory<SyncStatusCubit>(() => syncStatusCubitIn(status));
    await tester.pumpApp(const SyncBanner(userId: 'user-1'));
  }

  testWidgets('is hidden when everything has reached the server', (
    tester,
  ) async {
    await pumpBanner(tester, SyncStatus.allSent);

    expect(find.textContaining('Çevrimdışı'), findsNothing);
    expect(find.textContaining('gönderiliyor'), findsNothing);
  });

  testWidgets('tells how many writes wait while offline', (tester) async {
    await pumpBanner(tester, const SyncStatus(online: false, waiting: 2));

    expect(
      find.text(
        'Çevrimdışı. 2 işlem gönderilmeyi bekliyor; bağlantı gelince otomatik gönderilecek.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tells that waiting writes are being sent once online', (
    tester,
  ) async {
    await pumpBanner(tester, const SyncStatus(online: true, waiting: 3));

    expect(find.text('3 işlem gönderiliyor…'), findsOneWidget);
  });

  testWidgets("uses the page's own words when offline", (tester) async {
    getIt.registerFactory<SyncStatusCubit>(
      () => syncStatusCubitIn(const SyncStatus(online: false, waiting: 0)),
    );
    await tester.pumpApp(
      const SyncBanner(userId: 'user-1', offlineMessage: 'Bağlantı gerekiyor.'),
    );

    expect(find.text('Bağlantı gerekiyor.'), findsOneWidget);
  });
}
