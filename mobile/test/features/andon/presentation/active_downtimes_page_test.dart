import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_page.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/fake_sync_status.dart';
import '../../../helpers/pump_app.dart';

class _MockActiveDowntimesCubit extends MockCubit<ActiveDowntimesState>
    implements ActiveDowntimesCubit {}

const _technician = CurrentUser(
  id: 'tech-1',
  userName: 'demo.technician',
  fullName: 'Demo Teknisyen',
  role: UserRole.technician,
  mustChangePassword: false,
  factoryId: 'f-1',
);

const _supervisor = CurrentUser(
  id: 'sup-1',
  userName: 'demo.supervisor',
  fullName: 'Demo Süpervizör',
  role: UserRole.supervisor,
  mustChangePassword: false,
  factoryId: 'f-1',
);
Downtime _downtime(
  String id,
  String machineId,
  DowntimeStatus status, {
  String? technicianId,
}) => Downtime(
  id: id,
  lineId: 'line-1',
  machineId: machineId,
  status: status,
  reason: DowntimeReason.electrical,
  reportedById: 'u-1',
  openedAt: DateTime.now().toUtc(),
  technicianId: technicianId,
);

void main() {
  late _MockActiveDowntimesCubit cubit;

  setUp(() {
    cubit = _MockActiveDowntimesCubit();
    when(() => cubit.load(any())).thenAnswer((_) async {});
    getIt
      ..registerFactory<ActiveDowntimesCubit>(() => cubit)
      ..registerFactory<SyncStatusCubit>(
        () => syncStatusCubitIn(SyncStatus.allSent),
      );
  });

  tearDown(getIt.reset);

  Future<void> pumpPage(
    WidgetTester tester,
    ActiveDowntimesState state, {
    CurrentUser user = _technician,
    String? highlightId,
  }) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    when(() => cubit.state).thenReturn(state);
    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(AuthSignedIn(user)),
        child: ActiveDowntimesPage(highlightId: highlightId),
      ),
    );
  }

  testWidgets('names each machine and tells who is on it', (tester) async {
    await pumpPage(
      tester,
      ActiveDowntimesState(
        status: ActiveDowntimesStatus.ready,
        downtimes: [
          _downtime('d-1', 'm-1', DowntimeStatus.open),
          _downtime(
            'd-2',
            'm-2',
            DowntimeStatus.inProgress,
            technicianId: 'tech-1',
          ),
          _downtime(
            'd-3',
            'm-3',
            DowntimeStatus.inProgress,
            technicianId: 'tech-2',
          ),
        ],
        machines: const {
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
        },
      ),
    );

    expect(find.text('Pres 1'), findsOneWidget);
    expect(find.text('Pres Hattı 1 · Elektrik'), findsNWidgets(2));
    expect(find.text('Bakımcı bekleniyor'), findsOneWidget);
    expect(find.text('Siz üstlendiniz'), findsOneWidget);
    expect(find.text('Başka bir teknisyen üstlendi'), findsOneWidget);
    // The plant tree did not name m-3.
    expect(find.text('Bilinmeyen makine'), findsOneWidget);
    verify(() => cubit.load('f-1')).called(1);

    // An open one can be taken, your own resolved, someone else's neither.
    expect(find.text('Üstlen'), findsOneWidget);
    expect(find.text('Çözüldü'), findsOneWidget);
  });

  testWidgets('says so when nothing is waiting', (tester) async {
    await pumpPage(
      tester,
      const ActiveDowntimesState(status: ActiveDowntimesStatus.ready),
    );

    expect(find.text('Şu an aktif duruş yok.'), findsOneWidget);
  });

  testWidgets('says the downtime is yours after taking it', (tester) async {
    when(() => cubit.take(any(), userId: any(named: 'userId')))
        .thenAnswer((_) async => const ActionDone());

    await pumpPage(
      tester,
      ActiveDowntimesState(
        status: ActiveDowntimesStatus.ready,
        downtimes: [_downtime('d-1', 'm-1', DowntimeStatus.open)],
      ),
    );
    await tester.tap(find.text('Üstlen'));
    await tester.pump();

    verify(() => cubit.take('d-1', userId: 'tech-1')).called(1);
    expect(find.text('Duruş size atandı.'), findsOneWidget);
  });

  testWidgets('lets a supervisor follow the list without acting on it', (
    tester,
  ) async {
    await pumpPage(
      tester,
      ActiveDowntimesState(
        status: ActiveDowntimesStatus.ready,
        downtimes: [
          _downtime('d-1', 'm-1', DowntimeStatus.open),
          _downtime(
            'd-2',
            'm-2',
            DowntimeStatus.inProgress,
            technicianId: 'tech-1',
          ),
        ],
      ),
      user: _supervisor,
    );

    expect(find.text('Bakımcı bekleniyor'), findsOneWidget);
    expect(find.text('Başka bir teknisyen üstlendi'), findsOneWidget);
    // Taking and resolving are for technicians.
    expect(find.text('Üstlen'), findsNothing);
    expect(find.text('Çözüldü'), findsNothing);
  });

  testWidgets('outlines the downtime a notification was about', (tester) async {
    await pumpPage(
      tester,
      ActiveDowntimesState(
        status: ActiveDowntimesStatus.ready,
        downtimes: [
          _downtime('d-1', 'm-1', DowntimeStatus.open),
          _downtime('d-2', 'm-2', DowntimeStatus.open),
        ],
        machines: const {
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
        },
      ),
      highlightId: 'd-2',
    );
    // Let the scroll to it finish.
    await tester.pump(const Duration(milliseconds: 400));

    Card cardOf(String machine) => tester.widget<Card>(
      find.ancestor(of: find.text(machine), matching: find.byType(Card)),
    );

    expect(cardOf('Pres 1').shape, isNull);
    final outline = cardOf('Pres 2').shape! as RoundedRectangleBorder;
    expect(outline.side.width, 3);
  });
}
