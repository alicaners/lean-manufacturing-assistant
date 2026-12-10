/// MTTR (mean time to repair) of a period: how long a repair took on
/// average, from a technician taking a downtime to resolving it.
/// Read from `GET /api/downtimes/mttr`.
class RepairTimeSummary {
  const RepairTimeSummary({required this.resolvedCount, this.meanTimeToRepair});

  /// Throws [FormatException] if the answer does not have the expected shape.
  factory RepairTimeSummary.fromJson(Object? json) {
    if (json case {'resolvedCount': final int resolvedCount}) {
      return RepairTimeSummary(
        resolvedCount: resolvedCount,
        meanTimeToRepair: switch (json['meanTimeToRepairSeconds']) {
          final int seconds => Duration(seconds: seconds),
          _ => null,
        },
      );
    }

    throw const FormatException('Unexpected MTTR response.');
  }

  /// Empty when nothing was resolved in the period.
  final Duration? meanTimeToRepair;

  /// How many resolved downtimes the figure is based on.
  final int resolvedCount;
}
