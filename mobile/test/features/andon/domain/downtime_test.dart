import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/core/error/failure.dart';

Map<String, Object?> _openDowntime() => {
  'id': 'd-1',
  'factoryId': 'f-1',
  'lineId': 'line-1',
  'machineId': 'm-1',
  'status': 'Open',
  'reason': 'Mechanical',
  'description': null,
  'reportedById': 'u-1',
  'openedAt': '2026-12-08T11:28:00+03:00',
  'technicianId': null,
  'startedAt': null,
};

void main() {
  test('reads an open downtime, in UTC', () {
    final downtime = Downtime.fromJson(_openDowntime());

    expect(downtime.status, DowntimeStatus.open);
    expect(downtime.reason, DowntimeReason.mechanical);
    expect(downtime.openedAt, DateTime.utc(2026, 12, 8, 8, 28));
    expect(downtime.technicianId, isNull);
    expect(downtime.startedAt, isNull);
  });

  test('reads who took a downtime and when', () {
    final downtime = Downtime.fromJson({
      ..._openDowntime(),
      'status': 'InProgress',
      'technicianId': 'tech-1',
      'startedAt': '2026-12-08T08:31:00Z',
    });

    expect(downtime.status, DowntimeStatus.inProgress);
    expect(downtime.technicianId, 'tech-1');
    expect(downtime.startedAt, DateTime.utc(2026, 12, 8, 8, 31));
  });

  test('reads how long a finished downtime lasted', () {
    final downtime = Downtime.fromJson({
      ..._openDowntime(),
      'status': 'Resolved',
      'totalDowntimeSeconds': 754,
    });

    expect(downtime.totalDowntime, const Duration(minutes: 12, seconds: 34));
    // Still going: the server has no total yet.
    expect(Downtime.fromJson(_openDowntime()).totalDowntime, isNull);
  });
  test('names every machine of the plant with its line', () {
    final machines = PlantMachine.mapFromTree({
      'id': 'f-1',
      'name': 'Fabrika',
      'code': 'F1',
      'departments': [
        {
          'id': 'dep-1',
          'name': 'Pres',
          'lines': [
            {
              'id': 'line-1',
              'name': 'Pres Hattı 1',
              'machines': [
                {'id': 'm-1', 'name': 'Pres 1', 'code': 'PRS-01'},
                {'id': 'm-2', 'name': 'Pres 2', 'code': 'PRS-02'},
              ],
            },
          ],
        },
      ],
    });

    expect(machines.keys, ['m-1', 'm-2']);
    expect(machines['m-1']?.name, 'Pres 1');
    expect(machines['m-1']?.lineName, 'Pres Hattı 1');
  });

  test('tells who took a downtime from the conflict the server answered', () {
    final conflict = ConflictFailure(
      problem: {
        'title': 'Only an open downtime can be taken or cancelled.',
        'downtime': {
          ..._openDowntime(),
          'status': 'InProgress',
          'technicianId': 'tech-2',
          'startedAt': '2026-12-08T08:31:00Z',
        },
      },
    );

    expect(Downtime.currentIn(conflict)?.technicianId, 'tech-2');
    expect(Downtime.currentIn(const NetworkFailure()), isNull);
  });
}
