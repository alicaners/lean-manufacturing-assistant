import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/push/notification_route.dart';
import 'package:lean_assistant/app/router/app_router.dart';

import '../../helpers/fake_auth.dart';

const downtimeId = '01a20849-dcda-7c39-b403-0662bf5fe2bd';

const opened = {
  'type': 'downtime',
  'downtimeId': downtimeId,
  'machineId': '01a20849-dcda-7c39-b403-0662bf5fe2bc',
  'status': 'Open',
};

/// The active downtimes, pointing out the notification's downtime.
const activePointingAt =
    '${AppRoutes.activeDowntimes}?${AppRoutes.highlight}=$downtimeId';

void main() {
  test('opens the active downtimes for a technician', () {
    expect(notificationRoute(testTechnician, opened), activePointingAt);
  });

  test('opens the reports for the operator whose downtime was resolved', () {
    final resolved = {...opened, 'status': 'Resolved'};

    expect(
      notificationRoute(testUser, resolved),
      '${AppRoutes.report}?${AppRoutes.highlight}=$downtimeId',
    );
  });

  test('opens the page alone when no downtime is named', () {
    final unnamed = {...opened}..remove('downtimeId');

    expect(
      notificationRoute(testTechnician, unnamed),
      AppRoutes.activeDowntimes,
    );
  });

  test('opens nothing the user may not see', () {
    // An operator cannot open the technicians' list.
    expect(notificationRoute(testUser, opened), isNull);
  });

  test('opens nothing for a notification it does not know', () {
    expect(notificationRoute(testTechnician, {'type': 'suggestion'}), isNull);
    expect(notificationRoute(testTechnician, {}), isNull);
  });

  test('opens the active downtimes for an escalation', () {
    const escalation = {...opened, 'escalation': 'Supervisor'};

    expect(notificationRoute(testSupervisor, escalation), activePointingAt);
    expect(notificationRoute(testManager, escalation), activePointingAt);
  });
}
