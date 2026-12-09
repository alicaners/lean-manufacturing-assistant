/// A push notification as the app sees it, without Firebase's types.
class PushNotice {
  const PushNotice({
    required this.title,
    required this.body,
    this.data = const {},
  });

  final String title;
  final String body;

  /// What the notification is about, e.g. `type: downtime, downtimeId: …`.
  final Map<String, String> data;
}
