import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/domain/repair_time_summary.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_state.dart';
import 'package:lean_assistant/features/andon/presentation/machine_detail_page.dart';
import 'package:lean_assistant/features/andon/presentation/repair_time_cubit.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/pump_app.dart';

class _MockDowntimeHistoryCubit extends MockCubit<DowntimeHistoryState>
    implements DowntimeHistoryCubit {}

class _MockRepairTimeCubit extends MockCubit<RepairTimeState>
    implements RepairTimeCubit {}

CurrentUser _user(UserRole role) => CurrentUser(
  id: 'u-1',
  userName: 'demo.user',
  fullName: 'Demo',
  role: role,
  mustChangePassword: false,
  factoryId: 'f-1',
);

const _history = DowntimeHistoryState(
  status: DowntimeHistoryStatus.ready,
  machines: {
    'm-1': PlantMachine(
      id: 'm-1',
      name: 'Pres 1',
      code: 'PRS-01',
      lineName: 'Pres Hattı 1',
    ),
  },
);

void main() {
  late _MockDowntimeHistoryCubit history;
  late _MockRepairTimeCubit repairTimes;

  setUpAll(() => registerFallbackValue(HistoryPeriod.lastWeek));

  setUp(() {
    history = _MockDowntimeHistoryCubit();
    repairTimes = _MockRepairTimeCubit();
    when(() => history.start(any(), machineId: any(named: 'machineId')))
        .thenAnswer((_) async {});
    when(() => repairTimes.load(any(), any())).thenAnswer((_) async {});
    when(() => history.state).thenReturn(_history);
    getIt
      ..registerFactory<DowntimeHistoryCubit>(() => history)
      ..registerFactory<RepairTimeCubit>(() => repairTimes);
  });

  tearDown(getIt.reset);

  Future<void> pumpPage(WidgetTester tester, UserRole role) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(AuthSignedIn(_user(role))),
        child: const MachineDetailPage(machineId: 'm-1'),
      ),
    );
  }

  testWidgets('shows the machine and its MTTR to a supervisor', (tester) async {
    when(() => repairTimes.state).thenReturn(
      const RepairTimeReady(
        RepairTimeSummary(
          resolvedCount: 4,
          meanTimeToRepair: Duration(minutes: 15),
        ),
      ),
    );

    await pumpPage(tester, UserRole.supervisor);

    expect(find.text('Pres 1'), findsOneWidget);
    expect(find.text('Pres Hattı 1 · PRS-01'), findsOneWidget);
    expect(find.text('15 dk'), findsOneWidget);
    expect(find.text('Son 7 gün · 4 çözülen duruş'), findsOneWidget);
    // The list is this machine's own: no machine to choose.
    expect(find.text('Makine seç'), findsNothing);
    verify(() => history.start('f-1', machineId: 'm-1')).called(1);
  });

  testWidgets('says so when nothing was resolved in the period', (
    tester,
  ) async {
    when(() => repairTimes.state)
        .thenReturn(const RepairTimeReady(RepairTimeSummary(resolvedCount: 0)));

    await pumpPage(tester, UserRole.manager);

    expect(find.text('Bu dönemde çözülen duruş yok.'), findsOneWidget);
  });

  testWidgets('shows a technician the downtimes without the MTTR', (
    tester,
  ) async {
    await pumpPage(tester, UserRole.technician);

    expect(find.text('Pres 1'), findsOneWidget);
    expect(find.text('Ortalama onarım süresi (MTTR)'), findsNothing);
    verifyNever(() => repairTimes.load(any(), any()));
  });
}
