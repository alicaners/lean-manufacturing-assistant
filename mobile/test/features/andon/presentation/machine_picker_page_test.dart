import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_page.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_state.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/pump_app.dart';

class _MockMachinePickerCubit extends MockCubit<MachinePickerState>
    implements MachinePickerCubit {}

const _operatorOnLine = CurrentUser(
  id: 'u-1',
  userName: 'demo.operator',
  fullName: 'Demo Operatör',
  role: UserRole.operator,
  mustChangePassword: false,
  factoryId: 'f-1',
  lineId: 'line-1',
);

void main() {
  late _MockMachinePickerCubit cubit;

  setUp(() {
    cubit = _MockMachinePickerCubit();
    when(() => cubit.load(any())).thenAnswer((_) async {});
    when(() => cubit.state).thenReturn(
      const MachinePickerState(
        status: MachinePickerStatus.ready,
        machines: [
          LineMachine(
            id: 'm-1',
            factoryId: 'f-1',
            lineId: 'line-1',
            name: 'Pres 4',
            code: 'PR-04',
            qrCode: 'abcdefghijklmnopqrstuv',
          ),
        ],
      ),
    );
    getIt.registerFactory<MachinePickerCubit>(() => cubit);
  });

  tearDown(getIt.reset);

  Future<void> pumpPicker(WidgetTester tester, CurrentUser user) {
    return tester.pumpApp(
      BlocProvider<AuthBloc>.value(
        value: authBlocIn(AuthSignedIn(user)),
        child: const MachinePickerPage(),
      ),
    );
  }

  testWidgets('lists the machines of the line under the scan button', (
    tester,
  ) async {
    await pumpPicker(tester, _operatorOnLine);

    expect(find.text('QR etiketini okut'), findsOneWidget);
    expect(find.text('Pres 4'), findsOneWidget);
    expect(find.text('PR-04'), findsOneWidget);
    verify(() => cubit.load('line-1')).called(1);
  });

  testWidgets('asks a user without a line to scan', (tester) async {
    // testUser has no line.
    await pumpPicker(tester, testUser);

    expect(
      find.text('Size bir hat atanmamış. Makinenin QR etiketini okutun.'),
      findsOneWidget,
    );
    expect(find.text('Pres 4'), findsNothing);
    verifyNever(() => cubit.load(any()));
  });
}
