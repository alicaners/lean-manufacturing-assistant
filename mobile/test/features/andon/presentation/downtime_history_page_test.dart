import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/theme/app_theme.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_page.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_state.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/pump_app.dart';

class _MockDowntimeHistoryCubit extends MockCubit<DowntimeHistoryState>
    implements DowntimeHistoryCubit {}

const _technician = CurrentUser(
  id: 'tech-1',
  userName: 'demo.technician',
  fullName: 'Demo Teknisyen',
  role: UserRole.technician,
  mustChangePassword: false,
  factoryId: 'f-1',
);

const _machines = {
  'm-1': PlantMachine(
    id: 'm-1',
    name: 'Pres 1',
    code: 'PRS-01',
    lineName: 'Pres Hattı 1',
  ),
  'm-2': PlantMachine(
    id: 'm-2',
    name: 'Pres 2',
    code: 'PRS-02',
    lineName: 'Pres Hattı 1',
  ),
};

Downtime _downtime(
  String id,
  String machineId,
  DowntimeStatus status, {
  Duration? total,
  DateTime? openedAt,
}) => Downtime(
  id: id,
  lineId: 'line-1',
  machineId: machineId,
  status: status,
  reason: DowntimeReason.mechanical,
  reportedById: 'u-1',
  openedAt: openedAt ?? DateTime.utc(2026, 12, 9, 10),
  totalDowntime: total,
);

void main() {
  late _MockDowntimeHistoryCubit cubit;

  setUp(() {
    cubit = _MockDowntimeHistoryCubit();
    when(() => cubit.start(any())).thenAnswer((_) async {});
    when(() => cubit.loadMore()).thenAnswer((_) async {});
    when(() => cubit.periodChanged(any())).thenAnswer((_) async {});
    when(() => cubit.machineChanged(any())).thenAnswer((_) async {});
    getIt.registerFactory<DowntimeHistoryCubit>(() => cubit);
  });

  setUpAll(() => registerFallbackValue(HistoryPeriod.lastWeek));

  tearDown(getIt.reset);

  Future<void> pumpPage(WidgetTester tester, DowntimeHistoryState state) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    when(() => cubit.state).thenReturn(state);
    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(const AuthSignedIn(_technician)),
        child: const DowntimeHistoryPage(),
      ),
    );
  }

  testWidgets('shows how each downtime ended and how long it took', (
    tester,
  ) async {
    await pumpPage(
      tester,
      DowntimeHistoryState(
        status: DowntimeHistoryStatus.ready,
        machines: _machines,
        downtimes: [
          _downtime(
            'd-1',
            'm-1',
            DowntimeStatus.resolved,
            total: const Duration(minutes: 12, seconds: 34),
          ),
          _downtime('d-2', 'm-2', DowntimeStatus.cancelled),
          _downtime('d-3', 'm-2', DowntimeStatus.open),
        ],
      ),
    );

    expect(find.text('Pres 1'), findsOneWidget);
    // The time comes first; it depends on the phone's time zone.
    expect(find.textContaining('Pres Hattı 1 · Mekanik'), findsNWidgets(3));
    expect(find.text('Çözüldü'), findsOneWidget);
    expect(find.text('12 dk 34 sn'), findsOneWidget);
    // Neither a cancelled nor an active downtime has a length.
    expect(find.text('İptal edildi'), findsOneWidget);
    expect(find.text('Bekliyor'), findsOneWidget);
  });

  testWidgets('puts a heading over each day', (tester) async {
    final now = DateTime.now().toUtc();
    await pumpPage(
      tester,
      DowntimeHistoryState(
        status: DowntimeHistoryStatus.ready,
        machines: _machines,
        downtimes: [
          _downtime('d-1', 'm-1', DowntimeStatus.open, openedAt: now),
          _downtime(
            'd-2',
            'm-1',
            DowntimeStatus.open,
            openedAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
    );

    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('Dün'), findsOneWidget);
  });

  testWidgets('says so when nothing matches the filters', (tester) async {
    await pumpPage(
      tester,
      const DowntimeHistoryState(status: DowntimeHistoryStatus.ready),
    );

    expect(find.text('Bu filtrelere uyan duruş yok.'), findsOneWidget);
  });

  testWidgets('loads the downtimes of the chosen period', (tester) async {
    await pumpPage(
      tester,
      const DowntimeHistoryState(status: DowntimeHistoryStatus.ready),
    );

    await tester.tap(find.text('Son 7 gün'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Son 30 gün'));
    await tester.pumpAndSettle();

    verify(() => cubit.periodChanged(HistoryPeriod.lastMonth)).called(1);
  });

  testWidgets("finds a machine by name and opens that machine's page", (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(
      const DowntimeHistoryState(
        status: DowntimeHistoryStatus.ready,
        machines: _machines,
      ),
    );
    // Just the two pages: the history and, behind it, a machine's address.
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider<AuthBloc>.value(
            value: authBlocIn(const AuthSignedIn(_technician)),
            child: const DowntimeHistoryPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.machineDetail,
          builder: (context, state) =>
              Text('machine ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('tr'),
      ),
    );

    await tester.tap(find.text('Makine seç'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pres 2');
    await tester.pumpAndSettle();

    expect(find.text('Pres 1'), findsNothing);
    await tester.tap(find.text('Pres 2'));
    await tester.pumpAndSettle();

    expect(find.text('machine m-2'), findsOneWidget);
    verifyNever(() => cubit.machineChanged(any()));
  });

  testWidgets('asks for the next page at the end of the list', (tester) async {
    await pumpPage(
      tester,
      DowntimeHistoryState(
        status: DowntimeHistoryStatus.ready,
        machines: _machines,
        downtimes: [_downtime('d-1', 'm-1', DowntimeStatus.resolved)],
        nextCursor: 'next',
      ),
    );
    await tester.pump();

    verify(() => cubit.loadMore()).called(greaterThanOrEqualTo(1));
  });

  test('tells how long a downtime lasted in words', () {
    final l10n = lookupAppLocalizations(const Locale('tr'));

    expect(formatLasted(const Duration(seconds: 45), l10n), '45 sn');
    expect(formatLasted(const Duration(minutes: 3), l10n), '3 dk');
    expect(
      formatLasted(const Duration(minutes: 3, seconds: 21), l10n),
      '3 dk 21 sn',
    );
    expect(
      formatLasted(const Duration(hours: 1, minutes: 13), l10n),
      '1 sa 13 dk',
    );
  });
}
