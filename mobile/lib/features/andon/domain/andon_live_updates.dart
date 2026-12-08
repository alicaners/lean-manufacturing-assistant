/// News that the active downtimes may have changed, while somebody listens.
abstract interface class AndonLiveUpdates {
  /// Emits when one of the plant's downtimes changed, and when the connection
  /// came back after a gap in which changes may have been missed.
  /// Connects while listened to; disconnects when the last listener leaves.
  Stream<void> get changes;
}
