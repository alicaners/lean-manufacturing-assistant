import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/core/error/failure.dart';

/// A downtime as the server keeps it (`GET /api/downtimes`), whoever reported it.
class Downtime {
  const Downtime({
    required this.id,
    required this.lineId,
    required this.machineId,
    required this.status,
    required this.reason,
    required this.reportedById,
    required this.openedAt,
    this.description,
    this.technicianId,
    this.startedAt,
    this.totalDowntime,
  });

  /// Throws [FormatException] if a required field is missing or has the wrong type.
  factory Downtime.fromJson(Object? json) {
    if (json case final Map<String, Object?> map) {
      if (map case {
        'id': final String id,
        'lineId': final String lineId,
        'machineId': final String machineId,
        'status': final String status,
        'reason': final String reason,
        'reportedById': final String reportedById,
        'openedAt': final String openedAt,
      }) {
        return Downtime(
          id: id,
          lineId: lineId,
          machineId: machineId,
          status: DowntimeStatus.parse(status),
          reason: DowntimeReason.parse(reason),
          reportedById: reportedById,
          openedAt: DateTime.parse(openedAt).toUtc(),
          description: _optionalText(map['description']),
          technicianId: _optionalText(map['technicianId']),
          startedAt: _optionalTime(map['startedAt']),
          totalDowntime: _optionalSeconds(map['totalDowntimeSeconds']),
        );
      }
    }

    throw const FormatException('Unexpected downtime response.');
  }

  /// The downtime as it is now, sent along with a 409 when someone else
  /// changed it first (backend: ConflictWithCurrent). Null for any other failure.
  static Downtime? currentIn(Failure failure) {
    if (failure case ConflictFailure(:final problem)) {
      try {
        return Downtime.fromJson(problem['downtime']);
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  final String id;
  final String lineId;
  final String machineId;
  final DowntimeStatus status;
  final DowntimeReason reason;
  final String reportedById;
  final DateTime openedAt;
  final String? description;

  /// Who took it; empty while it is open.
  final String? technicianId;

  /// When the technician took it; empty while it is open.
  final DateTime? startedAt;

  /// How long the machine stood, from the report until it was resolved;
  /// empty while the downtime is still active, and for a cancelled one
  /// (reported by mistake, so the machine did not stand for it).
  final Duration? totalDowntime;

  static String? _optionalText(Object? value) => value is String ? value : null;

  static DateTime? _optionalTime(Object? value) =>
      value is String ? DateTime.parse(value).toUtc() : null;

  static Duration? _optionalSeconds(Object? value) =>
      value is int ? Duration(seconds: value) : null;
}
