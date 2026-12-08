import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';

void main() {
  test('writes each reason the way the API reads it', () {
    for (final reason in DowntimeReason.values) {
      expect(DowntimeReason.parse(reason.apiName), reason);
    }
  });

  test('writes each status the way the API reads it', () {
    for (final status in DowntimeStatus.values) {
      expect(DowntimeStatus.parse(status.apiName), status);
    }
  });

  test('rejects a reason or status the app does not know', () {
    expect(() => DowntimeReason.parse('Hydraulic'), throwsFormatException);
    expect(() => DowntimeStatus.parse('Paused'), throwsFormatException);
  });
}
