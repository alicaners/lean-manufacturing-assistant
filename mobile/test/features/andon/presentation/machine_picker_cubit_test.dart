import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/admin/domain/machine_qr.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/machine_catalog.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_state.dart';

const _press = LineMachine(
  id: 'm-1',
  factoryId: 'f-1',
  lineId: 'line-1',
  name: 'Pres 4',
  code: 'PR-04',
  qrCode: 'abcdefghijklmnopqrstuv',
);

const _paint = LineMachine(
  id: 'm-2',
  factoryId: 'f-1',
  lineId: 'line-1',
  name: 'Boya 1',
  code: 'BY-01',
  qrCode: 'vutsrqponmlkjihgfedcba',
);

/// A catalog with the two machines above, answering every QR code it knows.
/// The test may make the line's machines fail to load.
class _FakeCatalog implements MachineCatalog {
  Result<List<LineMachine>> machines = const Ok([_press, _paint]);

  @override
  Future<Result<List<LineMachine>>> lineMachines(String lineId) async =>
      machines;

  @override
  Future<Result<LineMachine>> findByQrCode(String qrCode) async =>
      switch (qrCode) {
        'abcdefghijklmnopqrstuv' => const Ok(_press),
        _ => const Err(NotFoundFailure()),
      };
}

void main() {
  late _FakeCatalog catalog;

  setUp(() => catalog = _FakeCatalog());

  blocTest<MachinePickerCubit, MachinePickerState>(
    'loads the machines of the line',
    build: () => MachinePickerCubit(catalog),
    act: (cubit) => cubit.load('line-1'),
    // The page opens in "loading" already, so the first state is the answer.
    expect: () => [
      isA<MachinePickerState>()
          .having((state) => state.status, 'status', MachinePickerStatus.ready)
          .having((state) => state.machines, 'machines', [_press, _paint]),
    ],
  );

  blocTest<MachinePickerCubit, MachinePickerState>(
    'tells why the machines could not be loaded',
    setUp: () => catalog.machines = const Err(NetworkFailure()),
    build: () => MachinePickerCubit(catalog),
    act: (cubit) => cubit.load('line-1'),
    expect: () => [
      isA<MachinePickerState>()
          .having((state) => state.status, 'status', MachinePickerStatus.failed)
          .having((state) => state.failure, 'failure', isA<NetworkFailure>()),
    ],
  );

  blocTest<MachinePickerCubit, MachinePickerState>(
    'goes back to loading on a retry and keeps what was typed',
    build: () => MachinePickerCubit(catalog),
    seed: () => const MachinePickerState(
      status: MachinePickerStatus.failed,
      failure: NetworkFailure(),
      query: 'pres',
    ),
    act: (cubit) => cubit.load('line-1'),
    expect: () => [
      isA<MachinePickerState>()
          .having(
            (state) => state.status,
            'status',
            MachinePickerStatus.loading,
          )
          .having((state) => state.query, 'query', 'pres'),
      isA<MachinePickerState>()
          .having((state) => state.status, 'status', MachinePickerStatus.ready)
          .having((state) => state.shown, 'shown', [_press]),
    ],
  );

  blocTest<MachinePickerCubit, MachinePickerState>(
    'shows only the machines that match the search, by name or code',
    build: () => MachinePickerCubit(catalog),
    seed: () => const MachinePickerState(
      status: MachinePickerStatus.ready,
      machines: [_press, _paint],
    ),
    act: (cubit) => cubit
      ..search('pres')
      ..search('by-0'),
    expect: () => [
      isA<MachinePickerState>().having((state) => state.shown, 'shown', [
        _press,
      ]),
      isA<MachinePickerState>().having((state) => state.shown, 'shown', [
        _paint,
      ]),
    ],
  );

  // Reading a label answers the page directly; it changes no state.
  test('finds the machine of a scanned label', () async {
    final cubit = MachinePickerCubit(catalog);
    addTearDown(cubit.close);

    final lookup = await cubit.lookUp(MachineQr.payloadOf(_press.qrCode));

    expect(lookup, isA<QrFound>());
    expect((lookup as QrFound).machine, _press);
  });

  test('tells a QR code that is not a machine label apart', () async {
    final cubit = MachinePickerCubit(catalog);
    addTearDown(cubit.close);

    final lookup = await cubit.lookUp('https://example.com');

    expect(lookup, isA<QrNotALabel>());
  });
}
