import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_event.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:lean_assistant/features/auth/presentation/profile_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/fake_sync_status.dart';
import '../../../helpers/pump_app.dart';

void main() {
  tearDown(getIt.reset);

  void givenSyncStatus(SyncStatus status) {
    getIt.registerFactory<SyncStatusCubit>(() => syncStatusCubitIn(status));
  }

  testWidgets('shows who is signed in', (tester) async {
    givenSyncStatus(SyncStatus.allSent);

    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(const AuthSignedIn(testUser)),
        child: const ProfilePage(),
      ),
    );

    expect(find.text('Demo Operatör'), findsOneWidget);
    expect(find.text('demo.operator · Operatör'), findsOneWidget);
  });

  testWidgets('signs out at once when everything has been sent', (
    tester,
  ) async {
    givenSyncStatus(SyncStatus.allSent);
    final authBloc = authBlocIn(const AuthSignedIn(testUser));

    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(value: authBloc, child: const ProfilePage()),
    );
    await tester.ensureVisible(find.text('Çıkış yap'));
    await tester.tap(find.text('Çıkış yap'));

    verify(() => authBloc.add(const AuthSignOutRequested())).called(1);
  });

  testWidgets('asks before signing out while writes are still waiting', (
    tester,
  ) async {
    givenSyncStatus(const SyncStatus(online: false, waiting: 2));
    final authBloc = authBlocIn(const AuthSignedIn(testUser));

    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(value: authBloc, child: const ProfilePage()),
    );
    await tester.ensureVisible(find.text('Çıkış yap'));
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();

    expect(find.text('Gönderilmemiş işlemler var'), findsOneWidget);

    // Changing one's mind keeps the user signed in.
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    verifyNever(() => authBloc.add(const AuthSignOutRequested()));

    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yine de çık'));
    await tester.pumpAndSettle();
    verify(() => authBloc.add(const AuthSignOutRequested())).called(1);
  });
}
