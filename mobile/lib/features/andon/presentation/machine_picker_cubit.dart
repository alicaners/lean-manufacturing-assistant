import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/admin/domain/machine_qr.dart';
import 'package:lean_assistant/features/andon/domain/machine_catalog.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_state.dart';

/// The machines of the user's line, the search over them, and reading a label.
@injectable
class MachinePickerCubit extends Cubit<MachinePickerState> {
  MachinePickerCubit(this._catalog) : super(const MachinePickerState());

  final MachineCatalog _catalog;

  Future<void> load(String lineId) async {
    // The first load starts in "loading" already; a retry goes back to it.
    if (state.status != MachinePickerStatus.loading) {
      emit(MachinePickerState(query: state.query));
    }

    final result = await _catalog.lineMachines(lineId);
    if (isClosed) return;

    emit(switch (result) {
      Ok(:final value) => MachinePickerState(
        status: MachinePickerStatus.ready,
        machines: value,
        query: state.query,
      ),
      Err(:final failure) => MachinePickerState(
        status: MachinePickerStatus.failed,
        failure: failure,
        query: state.query,
      ),
    });
  }

  void search(String query) {
    emit(
      MachinePickerState(
        status: state.status,
        machines: state.machines,
        query: query,
        failure: state.failure,
      ),
    );
  }

  /// The machine of a scanned QR code. Works without a network for the
  /// machines of the user's line, which are kept on the phone.
  Future<QrLookup> lookUp(String scanned) async {
    final qrCode = MachineQr.qrCodeFrom(scanned);
    if (qrCode == null) return const QrNotALabel();

    return switch (await _catalog.findByQrCode(qrCode)) {
      Ok(:final value) => QrFound(value),
      Err(:final failure) => QrFailed(failure),
    };
  }
}
