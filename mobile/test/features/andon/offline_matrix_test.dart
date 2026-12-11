import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/api_client.dart';
import 'package:lean_assistant/core/offline/app_database.dart';
import 'package:lean_assistant/core/offline/outbox_sender.dart';
import 'package:lean_assistant/core/offline/outbox_store.dart';
import 'package:lean_assistant/core/offline/outbox_sync.dart';
import 'package:lean_assistant/features/andon/data/downtime_outcome_recorder.dart';
import 'package:lean_assistant/features/andon/data/local_downtime_report_repository.dart';
import 'package:lean_assistant/features/andon/domain/andon_repository.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_rejection.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_cubit.dart';
import 'package:mocktail/mocktail.dart';

// The offline test matrix of the plan (docs/adr/0002-offline-first.md),
// one test per row, for reporting a downtime. The phone side is real: the
// local database (in memory), the outbox, its sender and the recorder of
// the answers. Only the server is a fake, and it keeps the same promise as
// the real one: a request it has seen before, by its Idempotency-Key, gets
// the first answer again and changes nothing.

/// A server that keeps the downtimes reported to it. The test can take it
/// off the network, lose its next answer, or have it hang after doing the
/// work, as if the phone died while waiting.
class _FakeServer implements ApiClient {
  final List<({String id, String machineId})> downtimes = [];
  final List<String> keysSeen = [];
  final Map<String, Result<Object?>> _answered = {};

  bool online = true;
  bool loseNextAnswer = false;
  bool hangAfterWork = false;

  /// A report that reached the server from another phone.
  void reportedElsewhere(String machineId) =>
      downtimes.add((id: 'd-${downtimes.length + 1}', machineId: machineId));

  @override
  Future<Result<Object?>> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    final key = headers?[OutboxSender.idempotencyKeyHeader];
    if (key == null) throw StateError('Every outbox request has a key.');
    keysSeen.add(key);

    if (!online) return const Err(NetworkFailure());

    final answer = _answered[key] ??= _report(body);

    if (hangAfterWork) return Completer<Result<Object?>>().future;
    if (loseNextAnswer) {
      loseNextAnswer = false;
      return const Err(NetworkFailure());
    }
    return answer;
  }

  /// One active downtime per machine, as on the real server.
  Result<Object?> _report(Object? body) {
    final machineId = (body! as Map<String, Object?>)['machineId']! as String;
    if (downtimes.any((downtime) => downtime.machineId == machineId)) {
      return const Err(ConflictFailure());
    }

    final id = 'd-${downtimes.length + 1}';
    downtimes.add((id: id, machineId: machineId));
    return Ok({'id': id, 'status': 'Open'});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

class _MockOutboxSync extends Mock implements OutboxSync {}

/// The report page needs no server of its own for what is tested here.
class _NoAndon implements AndonRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

const _press = LineMachine(
  id: 'm-1',
  factoryId: 'f-1',
  lineId: 'line-1',
  name: 'Pres 1',
  code: 'PRS-01',
  qrCode: 'abcdefghijklmnopqrstuv',
);

void main() {
  late AppDatabase database;
  late OutboxStore outbox;
  late OutboxSender sender;
  late LocalDowntimeReportRepository reports;
  late _FakeServer server;
  late DateTime now;
  late int lastId;

  /// The parts of the app that send the outbox and write down the answers.
  /// Made again after a restart, over the same database.
  void startApp() {
    outbox = OutboxStore(database);
    sender = OutboxSender(outbox, server, () => now);
    DowntimeOutcomeRecorder(database, sender).start();
    reports = LocalDowntimeReportRepository(
      database,
      outbox,
      () => now,
      () => 'local-${++lastId}',
    );
  }

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    server = _FakeServer();
    now = DateTime.utc(2026, 12, 11, 9);
    lastId = 0;
    startApp();
  });

  tearDown(() => database.close());

  Future<ReportedDowntime> report(String machineId, {String user = 'op-1'}) =>
      reports.report(
        userId: user,
        machineId: machineId,
        machineName: 'Makine $machineId',
        reason: DowntimeReason.mechanical,
      );

  /// Sends what is due, then lets the recorder write the answers down.
  Future<OutboxRun> send({String user = 'op-1'}) async {
    final run = await sender.sendDue(user);
    await pumpEventQueue();
    return run;
  }

  /// The user's reports as the phone shows them, newest first.
  Future<List<ReportedDowntime>> shown({String user = 'op-1'}) =>
      reports.watchReports(user).first;

  Future<int> waiting({String user = 'op-1'}) =>
      outbox.watchWaitingCount(user).first;

  test(
    'the network drops while sending: the report waits, then goes once',
    () async {
      await report('m-1');
      server.online = false;

      final run = await send();

      expect(run.interrupted, isTrue);
      // Kept on the phone, and not shown as passed on.
      expect((await shown()).single.syncState, DowntimeSyncState.pending);
      expect(await waiting(), 1);
      expect(server.downtimes, isEmpty);

      // The network is back and the retry delay has passed.
      server.online = true;
      now = now.add(const Duration(minutes: 1));
      await send();

      final reported = (await shown()).single;
      expect(reported.syncState, DowntimeSyncState.accepted);
      expect(reported.serverId, 'd-1');
      expect(server.downtimes, hasLength(1));
      expect(await waiting(), 0);
    },
  );

  test('the answer is lost after the server did it: the retry makes no second downtime', () async {
    await report('m-1');
    server.loseNextAnswer = true;

    await send();

    // The server has it; the phone does not know yet.
    expect(server.downtimes, hasLength(1));
    expect((await shown()).single.syncState, DowntimeSyncState.pending);

    now = now.add(const Duration(minutes: 1));
    await send();

    // The same request again, with the same key: the first answer, no new downtime.
    expect(server.keysSeen, hasLength(2));
    expect(server.keysSeen.toSet(), hasLength(1));
    expect(server.downtimes, hasLength(1));
    expect((await shown()).single.serverId, 'd-1');
  });

  test('a double tap on "report" puts one report in the queue', () async {
    final sync = _MockOutboxSync();
    when(() => sync.syncNow()).thenAnswer((_) async {});
    final cubit = ReportDowntimeCubit(reports, sync, _NoAndon())
      ..chooseMachine(_press)
      ..chooseReason(DowntimeReason.electrical);
    addTearDown(cubit.close);

    await (cubit.submit(userId: 'op-1'), cubit.submit(userId: 'op-1')).wait;

    expect(await waiting(), 1);
    await send();
    expect(server.downtimes, hasLength(1));
  });

  test('the app is closed while sending: after a restart it goes again, still once', () async {
    await report('m-1');
    server.hangAfterWork = true;

    // The request reaches the server, which does the work; the phone dies
    // before the answer comes, with the operation still marked as sending.
    unawaited(sender.sendDue('op-1'));
    await pumpEventQueue();
    expect(server.downtimes, hasLength(1));

    server.hangAfterWork = false;
    startApp();
    // What OutboxSync.start does when the user is signed in again.
    await outbox.resetInterrupted();
    await send();

    expect(server.keysSeen.toSet(), hasLength(1));
    expect(server.downtimes, hasLength(1));
    expect((await shown()).single.syncState, DowntimeSyncState.accepted);
    expect(await waiting(), 0);
  });

  test(
    'another phone reported the machine while this one was offline',
    () async {
      server.online = false;
      await report('m-1');
      await report('m-2');
      await send();

      // Meanwhile an operator on another phone reported the same machine.
      server
        ..reportedElsewhere('m-1')
        ..online = true;
      now = now.add(const Duration(minutes: 1));
      await send();

      final byMachine = {
        for (final reported in await shown()) reported.machineId: reported,
      };
      // Refused with the reason, kept for the user to see; not sent again.
      expect(byMachine['m-1']?.syncState, DowntimeSyncState.rejected);
      expect(byMachine['m-1']?.rejection, DowntimeRejection.alreadyActive);
      // The refusal does not hold up the report behind it.
      expect(byMachine['m-2']?.syncState, DowntimeSyncState.accepted);
      expect(server.downtimes, hasLength(2));
      expect(await waiting(), 0);
    },
  );

  test(
    'signing out with reports in the queue: the next user does not send them',
    () async {
      // Photos join this row with stage 7; the queue is the same.
      server.online = false;
      await report('m-1', user: 'op-1');
      await send(user: 'op-1');

      // op-1 signs out and op-2 signs in on the same phone, back online.
      server.online = true;
      now = now.add(const Duration(minutes: 1));
      await report('m-2', user: 'op-2');
      await send(user: 'op-2');

      expect(server.downtimes.map((downtime) => downtime.machineId), ['m-2']);
      expect(await waiting(user: 'op-1'), 1);

      // op-1 signs in again: their report goes, in their name.
      await send(user: 'op-1');
      expect(server.downtimes, hasLength(2));
      expect(
        (await shown(user: 'op-1')).single.syncState,
        DowntimeSyncState.accepted,
      );
    },
  );
}
