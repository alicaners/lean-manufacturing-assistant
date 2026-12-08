import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/l10n/generated/app_localizations_tr.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_urgency.dart';

final _openedAt = DateTime.utc(2026, 12, 8, 9);

Downtime _downtime(DowntimeStatus status) => Downtime(
  id: 'd-1',
  lineId: 'line-1',
  machineId: 'm-1',
  status: status,
  reason: DowntimeReason.mechanical,
  reportedById: 'u-1',
  openedAt: _openedAt,
);

void main() {
  test('an open downtime grows urgent as it waits', () {
    final open = _downtime(DowntimeStatus.open);
    DowntimeUrgency after(int minutes) =>
        urgencyOf(open, _openedAt.add(Duration(minutes: minutes)));

    expect(after(4), DowntimeUrgency.normal);
    expect(after(5), DowntimeUrgency.warning);
    expect(after(10), DowntimeUrgency.urgent);
  });

  test('a downtime someone works on is not urgent, however long it takes', () {
    final taken = _downtime(DowntimeStatus.inProgress);

    expect(
      urgencyOf(taken, _openedAt.add(const Duration(hours: 2))),
      DowntimeUrgency.normal,
    );
  });

  test('writes minutes and seconds under an hour, hours and minutes after', () {
    final l10n = AppLocalizationsTr();

    expect(
      formatElapsed(const Duration(minutes: 4, seconds: 7), l10n),
      '04:07',
    );
    expect(
      formatElapsed(const Duration(hours: 1, minutes: 12, seconds: 30), l10n),
      '1 sa 12 dk',
    );
    // A phone clock a little ahead of the server.
    expect(formatElapsed(const Duration(seconds: -3), l10n), '00:00');
  });
}
