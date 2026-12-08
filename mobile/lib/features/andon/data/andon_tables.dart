import 'package:drift/drift.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';

/// Downtimes reported on this phone. Each is written together with its outbox
/// entry, so a report is never kept here without being on its way to the server.
@DataClassName('LocalDowntime')
class LocalDowntimes extends Table {
  /// Made on the phone when the downtime is reported. Also the operationId of
  /// the report, so the result of sending finds its record.
  TextColumn get localId => text()();

  /// The id the server gave; empty until the report is accepted.
  TextColumn get serverId => text().nullable()();

  /// Who reported it: another user signing in on this phone never sees it.
  TextColumn get userId => text()();

  TextColumn get machineId => text()();

  /// Kept so the list can name the machine without a network.
  TextColumn get machineName => text()();

  TextColumn get reason => textEnum<DowntimeReason>()();

  TextColumn get description => text().nullable()();

  TextColumn get status => textEnum<DowntimeStatus>().withDefault(
    Constant(DowntimeStatus.open.name),
  )();

  TextColumn get syncState => textEnum<DowntimeSyncState>().withDefault(
    Constant(DowntimeSyncState.pending.name),
  )();

  /// Why the server refused it, to show the user.
  TextColumn get rejectionReason => text().nullable()();

  DateTimeColumn get openedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {localId};
}

/// The machines of the user's line, kept so a QR label can be read without a network.
/// Replaced as a whole every time the line is fetched again.
@DataClassName('CachedMachine')
class CachedMachines extends Table {
  TextColumn get id => text()();

  TextColumn get factoryId => text()();

  TextColumn get lineId => text()();

  TextColumn get name => text()();

  /// Short code printed on the machine, e.g. "PR-01".
  TextColumn get code => text()();

  /// The code on the machine's QR label.
  TextColumn get qrCode => text()();

  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
