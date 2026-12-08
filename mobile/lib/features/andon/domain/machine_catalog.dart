import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';

/// The machines a downtime can be reported for.
abstract interface class MachineCatalog {
  /// The machines of the line: fresh from the server when it can be reached,
  /// and kept on the phone; the ones kept last time when it cannot.
  Future<Result<List<LineMachine>>> lineMachines(String lineId);

  /// The machine whose label carries [qrCode]. Looked up on the phone first,
  /// so a label can be read without a network; the server is asked otherwise.
  Future<Result<LineMachine>> findByQrCode(String qrCode);
}
