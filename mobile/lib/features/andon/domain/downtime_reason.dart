/// Why the machine stopped. Decides which maintenance team is called.
/// Mirrors the backend's `DowntimeReason`.
enum DowntimeReason {
  mechanical,
  electrical,
  material,
  quality;

  /// The API writes reasons as text, e.g. "Mechanical".
  static DowntimeReason parse(Object? value) => switch (value) {
    'Mechanical' => DowntimeReason.mechanical,
    'Electrical' => DowntimeReason.electrical,
    'Material' => DowntimeReason.material,
    'Quality' => DowntimeReason.quality,
    _ => throw FormatException('Unknown downtime reason: $value'),
  };

  /// How the API writes the reason; the opposite of [parse].
  String get apiName => switch (this) {
    DowntimeReason.mechanical => 'Mechanical',
    DowntimeReason.electrical => 'Electrical',
    DowntimeReason.material => 'Material',
    DowntimeReason.quality => 'Quality',
  };
}
