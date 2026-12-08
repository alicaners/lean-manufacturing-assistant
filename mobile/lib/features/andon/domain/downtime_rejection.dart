/// Why the server refused a downtime reported on this phone.
/// Kept by name in the local record, so the screen can explain it in the user's language.
enum DowntimeRejection {
  /// The machine already had an active downtime (409).
  alreadyActive,

  /// The user may not report for this machine, e.g. it is on another line (403).
  notAllowed,

  /// The machine is no longer in the plant (404).
  machineNotFound,

  /// The server did not accept the content (400, 422).
  invalid,
}
