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
class _FakeCatalog implements MachineCatalog {
  @override
  Future<Result<List<LineMachine>>> lineMachines(String lineId) async =>
      const Ok([_press, _paint]);

  @override
  Future<Result<LineMachine>> findByQrCode(String qrCode) async =>
      switch (qrCode) {
        'abcdefghijklmnopqrstuv' => const Ok(_press),
        _ => const Err(NotFoundFailure()),
      };
}

void main() {
  late MachinePickerCubit cubit;

  setUp(() => cubit = MachinePickerCubit(_FakeCatalog()));

  tearDown(() => cubit.close());

  test('loads the machines of the line', () async {
    await cubit.load('line-1');

    expect(cubit.state.status, MachinePickerStatus.ready);
    expect(cubit.state.shown, [_press, _paint]);
  });

  test(
    'shows only the machines that match the search, by name or code',
    () async {
      await cubit.load('line-1');

      cubit.search('pres');
      expect(cubit.state.shown, [_press]);

      cubit.search('by-0');
      expect(cubit.state.shown, [_paint]);
    },
  );

  test('finds the machine of a scanned label', () async {
    final lookup = await cubit.lookUp(MachineQr.payloadOf(_press.qrCode));

    expect(lookup, isA<QrFound>());
    expect((lookup as QrFound).machine, _press);
  });

  test('tells a QR code that is not a machine label apart', () async {
    final lookup = await cubit.lookUp('https://example.com');

    expect(lookup, isA<QrNotALabel>());
  });
}
