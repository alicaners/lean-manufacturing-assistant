/// How far a downtime reported on this phone has got
/// (the local record states of docs/adr/0002-offline-first.md).
enum DowntimeSyncState {
  /// Saved on the phone and waiting in the outbox (LocalSaved, SyncPending).
  /// The record and its outbox entry are written together, so there is no
  /// moment when one exists without the other.
  pending,

  /// The server has it (ServerAccepted).
  accepted,

  /// The server refused it (Conflict / Rejected); the reason is kept for the user.
  rejected,
}
