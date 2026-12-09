import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/app/push/notification_route.dart';
import 'package:lean_assistant/app/router/app_router.dart';

import '../../helpers/fake_auth.dart';

const opened = {
  'type': 'downtime',
  'downtimeId': '01a20849-dcda-7c39-b403-0662bf5fe2bd',
  'machineId': '01a20849-dcda-7c39-b403-0662bf5fe2bc',
  'status': 'Open',
};

void main() {
  test('opens the active downtimes for a technician', () {
    expect(
      notificationRoute(testTechnician, opened),
      AppRoutes.activeDowntimes,
    );
  });

  test('opens the reports for the operator whose downtime was resolved', () {
    final resolved = {...opened, 'status': 'Resolved'};

    expect(notificationRoute(testUser, resolved), AppRoutes.report);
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

    expect(
      notificationRoute(testSupervisor, escalation),
      AppRoutes.activeDowntimes,
    );
    expect(
      notificationRoute(testManager, escalation),
      AppRoutes.activeDowntimes,
    );
  });
}
