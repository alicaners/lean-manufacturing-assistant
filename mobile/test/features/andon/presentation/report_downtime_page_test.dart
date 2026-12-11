import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_page.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_state.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/fake_sync_status.dart';
import '../../../helpers/pump_app.dart';

class _MockReportDowntimeCubit extends MockCubit<ReportDowntimeState>
    implements ReportDowntimeCubit {}

const _press = LineMachine(
  id: 'm-1',
  factoryId: 'f-1',
  lineId: 'line-1',
  name: 'Pres 1',
  code: 'PRS-01',
  qrCode: 'abcdefghijklmnopqrstuv',
);

ReportedDowntime _report(
  String machineName,
  DowntimeSyncState syncState, {
  DowntimeRejection? rejection,
  String? serverId,
  DowntimeStatus status = DowntimeStatus.open,
}) => ReportedDowntime(
  localId: machineName,
  serverId: serverId,
  machineId: 'm-1',
  machineName: machineName,
  reason: DowntimeReason.mechanical,
  status: status,
  syncState: syncState,
  openedAt: DateTime.utc(2026, 12, 8, 11),
  rejection: rejection,
);

void main() {
  late _MockReportDowntimeCubit cubit;

  setUp(() {
    cubit = _MockReportDowntimeCubit();
    when(
      () => cubit.submit(
        userId: any(named: 'userId'),
        description: any(named: 'description'),
      ),
    ).thenAnswer((_) async {});
    getIt
      ..registerFactory<ReportDowntimeCubit>(() => cubit)
      ..registerFactory<SyncStatusCubit>(
        () => syncStatusCubitIn(SyncStatus.allSent),
      );
  });

  tearDown(getIt.reset);

  Future<void> pumpPage(
    WidgetTester tester,
    ReportDowntimeState state, {
    String? highlightId,
  }) async {
    // A phone-sized screen, so the whole page is laid out.
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    when(() => cubit.state).thenReturn(state);
    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(const AuthSignedIn(testUser)),
        child: ReportDowntimePage(highlightId: highlightId),
      ),
    );
  }

  testWidgets('asks for a machine and a reason before reporting', (
    tester,
  ) async {
    await pumpPage(tester, const ReportDowntimeState());

    expect(find.text('Makine seç'), findsOneWidget);
    for (final reason in ['Mekanik', 'Elektrik', 'Malzeme', 'Kalite']) {
      expect(find.text(reason), findsOneWidget);
    }

    final submit = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Duruşu bildir'),
    );
    expect(submit.onPressed, isNull);
  });

  testWidgets('reports with the note the user wrote', (tester) async {
    await pumpPage(
      tester,
      const ReportDowntimeState(
        machine: _press,
        reason: DowntimeReason.mechanical,
      ),
    );

    expect(find.text('Pres 1'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Kalıp sıkıştı');
    await tester.tap(find.text('Duruşu bildir'));

    verify(
      () => cubit.submit(userId: testUser.id, description: 'Kalıp sıkıştı'),
    ).called(1);
  });

  testWidgets('shows how far each report has got', (tester) async {
    await pumpPage(
      tester,
      ReportDowntimeState(
        reports: [
          _report('Pres 2', DowntimeSyncState.accepted),
          _report(
            'Pres 3',
            DowntimeSyncState.rejected,
            rejection: DowntimeRejection.alreadyActive,
          ),
        ],
      ),
    );

    expect(find.text('Bakım ekibine iletildi'), findsOneWidget);
    expect(find.text('İletilmedi'), findsOneWidget);
    expect(find.text('Bu makinede zaten açık bir duruş var.'), findsOneWidget);
  });

  testWidgets(
    'does not say a report reached the team before the server took it',
    (tester) async {
      await pumpPage(
        tester,
        ReportDowntimeState(
          reports: [_report('Pres 3', DowntimeSyncState.pending)],
        ),
      );

      expect(find.text('Gönderilmeyi bekliyor'), findsOneWidget);
      expect(find.text('Bakım ekibine iletildi'), findsNothing);
    },
  );

  testWidgets(
    'offers to cancel only a report that reached the server and waits',
    (tester) async {
      await pumpPage(
        tester,
        ReportDowntimeState(
          reports: [
            ReportedDowntime(
              localId: 'local-1',
              serverId: 'd-1',
              machineId: 'm-1',
              machineName: 'Pres 2',
              reason: DowntimeReason.mechanical,
              status: DowntimeStatus.open,
              syncState: DowntimeSyncState.accepted,
              openedAt: DateTime.utc(2026, 12, 8, 11),
            ),
            _report('Pres 3', DowntimeSyncState.pending),
          ],
        ),
      );

      // Pres 2 reached the server and is open; Pres 3 has not been sent yet.
      expect(find.text('İptal et'), findsOneWidget);
    },
  );

  testWidgets('points out the report a notification was about', (tester) async {
    await pumpPage(
      tester,
      ReportDowntimeState(
        reports: [
          _report('Pres 2', DowntimeSyncState.accepted, serverId: 'd-2'),
          _report('Pres 3', DowntimeSyncState.accepted, serverId: 'd-3'),
        ],
      ),
      highlightId: 'd-3',
    );
    // Let the scroll to it finish.
    await tester.pump(const Duration(milliseconds: 400));

    ListTile tileOf(String machine) => tester.widget<ListTile>(
      find.ancestor(of: find.text(machine), matching: find.byType(ListTile)),
    );

    expect(tileOf('Pres 2').selected, isFalse);
    expect(tileOf('Pres 3').selected, isTrue);
  });

  testWidgets('says where an accepted report stands on the server', (
    tester,
  ) async {
    await pumpPage(
      tester,
      ReportDowntimeState(
        reports: [
          _report(
            'Pres 2',
            DowntimeSyncState.accepted,
            serverId: 'd-2',
            status: DowntimeStatus.inProgress,
          ),
          _report(
            'Pres 3',
            DowntimeSyncState.accepted,
            serverId: 'd-3',
            status: DowntimeStatus.resolved,
          ),
        ],
      ),
    );

    expect(find.text('Bakım teknisyeni müdahale ediyor'), findsOneWidget);
    expect(find.text('Çözüldü, makine çalışıyor'), findsOneWidget);
    // Neither is open any more: nothing left to cancel.
    expect(find.text('İptal et'), findsNothing);
  });
}
