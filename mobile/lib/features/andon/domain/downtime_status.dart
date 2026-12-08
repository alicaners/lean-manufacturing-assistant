/// Where a downtime is in its life. Mirrors the backend's `DowntimeStatus`:
/// open → inProgress → resolved, or open → cancelled.
enum DowntimeStatus {
  /// Reported, waiting for a technician.
  open,

  /// A technician has taken it.
  inProgress,

  /// The machine runs again. Final.
  resolved,

  /// Reported by mistake, closed before anyone took it. Final.
  cancelled;

  static DowntimeStatus parse(Object? value) => switch (value) {
    'Open' => DowntimeStatus.open,
    'InProgress' => DowntimeStatus.inProgress,
    'Resolved' => DowntimeStatus.resolved,
    'Cancelled' => DowntimeStatus.cancelled,
    _ => throw FormatException('Unknown downtime status: $value'),
  };

  String get apiName => switch (this) {
    DowntimeStatus.open => 'Open',
    DowntimeStatus.inProgress => 'InProgress',
    DowntimeStatus.resolved => 'Resolved',
    DowntimeStatus.cancelled => 'Cancelled',
  };
}
