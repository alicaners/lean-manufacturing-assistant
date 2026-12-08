import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';

enum MachinePickerStatus { loading, ready, failed }

class MachinePickerState {
  const MachinePickerState({
    this.status = MachinePickerStatus.loading,
    this.machines = const [],
    this.query = '',
    this.failure,
  });

  final MachinePickerStatus status;

  /// Every machine of the line.
  final List<LineMachine> machines;

  /// What the user typed into the search box.
  final String query;

  /// Why the machines could not be loaded.
  final Failure? failure;

  /// The machines that match the search.
  List<LineMachine> get shown => [
    for (final machine in machines)
      if (machine.matches(query)) machine,
  ];
}

/// What a scanned QR code turned out to be.
sealed class QrLookup {
  const QrLookup();
}

/// One of our labels, and its machine.
final class QrFound extends QrLookup {
  const QrFound(this.machine);

  final LineMachine machine;
}

/// Some other QR code: a web address, a product, a label of another app.
final class QrNotALabel extends QrLookup {
  const QrNotALabel();
}

/// One of our labels, but its machine could not be found.
final class QrFailed extends QrLookup {
  const QrFailed(this.failure);

  final Failure failure;
}
