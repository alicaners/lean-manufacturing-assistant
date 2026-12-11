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

/// A report made at 11:00 on the phone's own clock. A local time shows the
/// same on every machine, whatever its time zone, so the image does too.
ReportedDowntime _report(
  String machineName,
  DowntimeSyncState syncState, {
  String? serverId,
  DowntimeStatus status = DowntimeStatus.open,
  DowntimeRejection? rejection,
}) => ReportedDowntime(
  localId: machineName,
  serverId: serverId,
  machineId: 'm-1',
  machineName: machineName,
  reason: DowntimeReason.mechanical,
  status: status,
  syncState: syncState,
  openedAt: DateTime(2026, 12, 8, 11),
  rejection: rejection,
);

void main() {
  late _MockReportDowntimeCubit cubit;
  late SyncStatus syncStatus;

  setUp(() {
    cubit = _MockReportDowntimeCubit();
    syncStatus = SyncStatus.allSent;
    getIt
      ..registerFactory<ReportDowntimeCubit>(() => cubit)
      ..registerFactory<SyncStatusCubit>(() => syncStatusCubitIn(syncStatus));
  });

  tearDown(getIt.reset);

  /// The report page on a phone-sized screen, in the given state.
  Future<void> pumpPage(WidgetTester tester, ReportDowntimeState state) async {
    tester.view
      // Taller than a phone, so the whole page fits in the picture: a golden
      // keeps only what is on screen, not what is scrolled away.
      ..physicalSize = const Size(780, 2800)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    when(() => cubit.state).thenReturn(state);
    await tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(const AuthSignedIn(testUser)),
        child: const ReportDowntimePage(),
      ),
    );
  }

  testWidgets('report page with the form filled in', (tester) async {
    await pumpPage(
      tester,
      const ReportDowntimeState(
        machine: _press,
        reason: DowntimeReason.electrical,
      ),
    );

    await expectLater(
      find.byType(ReportDowntimePage),
      matchesGoldenFile('goldens/report_downtime_filled.png'),
    );
  });

  testWidgets('report page offline, with reports in every state', (
    tester,
  ) async {
    syncStatus = const SyncStatus(online: false, waiting: 1);

    await pumpPage(
      tester,
      ReportDowntimeState(
        reports: [
          // Kept on the phone until the network is back.
          _report('Pres 3', DowntimeSyncState.pending),
          _report(
            'Pres 2',
            DowntimeSyncState.accepted,
            serverId: 'd-2',
            status: DowntimeStatus.inProgress,
          ),
          _report(
            'Pres 1',
            DowntimeSyncState.rejected,
            rejection: DowntimeRejection.alreadyActive,
          ),
        ],
      ),
    );

    await expectLater(
      find.byType(ReportDowntimePage),
      matchesGoldenFile('goldens/report_downtime_offline.png'),
    );
  });
}
