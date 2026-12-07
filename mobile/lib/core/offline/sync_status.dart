/// What the user sees of the outbox: is there a network, and how many writes
/// have not reached the server yet.
class SyncStatus {
  const SyncStatus({required this.online, required this.waiting});

  static const SyncStatus allSent = SyncStatus(online: true, waiting: 0);

  final bool online;
  final int waiting;

  /// Nothing to tell when the phone is online and everything has been sent.
  bool get isVisible => !online || waiting > 0;

  SyncStatus copyWith({bool? online, int? waiting}) => SyncStatus(
    online: online ?? this.online,
    waiting: waiting ?? this.waiting,
  );

  @override
  bool operator ==(Object other) =>
      other is SyncStatus && other.online == online && other.waiting == waiting;

  @override
  int get hashCode => Object.hash(online, waiting);
}
