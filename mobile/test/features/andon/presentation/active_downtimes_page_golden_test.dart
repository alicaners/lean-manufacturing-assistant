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
  'm-3': PlantMachine(
    id: 'm-3',
    name: 'Boya Kabini 1',
    code: 'BYK-01',
    lineName: 'Boya Hattı 1',
  ),
};

/// A downtime that has waited [waited]. The cards show the waiting time to
/// the second under an hour, so every one here has waited over an hour, half
/// a minute into it: the picture stays the same while the test runs.
Downtime _downtime(
  String id,
  String machineId,
  DowntimeStatus status,
  Duration waited, {
  String? technicianId,
}) => Downtime(
  id: id,
  lineId: 'line-1',
  machineId: machineId,
  status: status,
  reason: DowntimeReason.electrical,
  reportedById: 'u-1',
  openedAt: DateTime.now().toUtc().subtract(waited),
  technicianId: technicianId,
);

/// Nobody has taken Pres 1 for over an hour: the card is urgent. Pres 2 is
/// the technician's own; someone else is on the paint booth.
ActiveDowntimesState _plant() => ActiveDowntimesState(
  status: ActiveDowntimesStatus.ready,
  downtimes: [
    _downtime(
      'd-1',
      'm-1',
      DowntimeStatus.open,
      const Duration(hours: 1, minutes: 12, seconds: 30),
    ),
    _downtime(
      'd-2',
      'm-2',
      DowntimeStatus.inProgress,
      const Duration(hours: 1, minutes: 30, seconds: 30),
      technicianId: 'tech-1',
    ),
    _downtime(
      'd-3',
      'm-3',
      DowntimeStatus.inProgress,
      const Duration(hours: 2, minutes: 5, seconds: 30),
      technicianId: 'tech-2',
    ),
  ],
  machines: _machines,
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

  /// The active downtimes on a phone-sized screen, as [user] sees them.
  Future<void> pumpPage(WidgetTester tester, CurrentUser user) async {
    tester.view
      // Taller than a phone, so the whole page fits in the picture: a golden
      // keeps only what is on screen, not what is scrolled away.
      ..physicalSize = const Size(780, 2800)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    when(() => cubit.state).thenReturn(_plant());
    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(AuthSignedIn(user)),
        child: const ActiveDowntimesPage(),
      ),
    );
  }

  testWidgets('active downtimes as a technician sees them', (tester) async {
    await pumpPage(tester, _technician);

    await expectLater(
      find.byType(ActiveDowntimesPage),
      matchesGoldenFile('goldens/active_downtimes_technician.png'),
    );
  });

  testWidgets('active downtimes as a supervisor follows them', (tester) async {
    await pumpPage(tester, _supervisor);

    await expectLater(
      find.byType(ActiveDowntimesPage),
      matchesGoldenFile('goldens/active_downtimes_supervisor.png'),
    );
  });
}
