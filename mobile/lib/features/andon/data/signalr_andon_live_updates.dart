import 'dart:async';
import 'dart:math';

import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/config/app_config.dart';
import 'package:lean_assistant/features/andon/domain/andon_live_updates.dart';
import 'package:lean_assistant/features/auth/data/access_token_provider.dart';
import 'package:signalr_netcore/signalr_client.dart';

/// [AndonLiveUpdates] on the backend's Andon hub (`/hubs/andon`).
@LazySingleton(as: AndonLiveUpdates)
class SignalRAndonLiveUpdates implements AndonLiveUpdates {
  SignalRAndonLiveUpdates(this._config, this._tokens);

  static const String hubPath = '/hubs/andon';

  /// The hub's only message (backend: IAndonClient.DowntimeChanged).
  static const String changedMethod = 'DowntimeChanged';

  /// SignalR's own reconnecting, in milliseconds, after a connection that was up.
  static const List<int> reconnectDelays = [0, 2000, 5000, 10000, 30000];

  /// Our own retries, after a start that failed or a reconnecting that gave up.
  static const List<Duration> restartDelays = [
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 30),
  ];

  final AppConfig _config;
  final AccessTokenProvider _tokens;

  late final StreamController<void> _changes = StreamController<void>.broadcast(
    onListen: () => unawaited(_start()),
    onCancel: () => unawaited(_stop()),
  );

  HubConnection? _connection;
  Timer? _restart;
  int _failedStarts = 0;

  @override
  Stream<void> get changes => _changes.stream;

  Future<void> _start() async {
    final connection = HubConnectionBuilder()
        .withUrl(
          '${_config.apiBaseUrl}$hubPath',
          options: HttpConnectionOptions(
            // Asked again at every (re)connection, so an old token is renewed first.
            accessTokenFactory: () async => await _tokens.current() ?? '',
          ),
        )
        .withAutomaticReconnect(retryDelays: reconnectDelays)
        .build();

    connection
      ..on(changedMethod, (_) => _notify())
      // Back after a gap: whatever changed meanwhile was not heard.
      ..onreconnected(({connectionId}) => _notify())
      // Closed for good: the token ended, or reconnecting gave up.
      ..onclose(({error}) {
        if (identical(_connection, connection)) _scheduleRestart();
      });

    _connection = connection;

    try {
      await connection.start();
      // Connected only after failing: changes may have been missed meanwhile.
      if (_failedStarts > 0) _notify();
      _failedStarts = 0;
    } on Exception {
      if (identical(_connection, connection)) _scheduleRestart();
    }
  }

  Future<void> _stop() async {
    _restart?.cancel();
    _restart = null;
    _failedStarts = 0;

    final connection = _connection;
    _connection = null;
    await connection?.stop();
  }

  void _scheduleRestart() {
    if (!_changes.hasListener) return;

    final delay = restartDelays[min(_failedStarts, restartDelays.length - 1)];
    _failedStarts++;

    _restart?.cancel();
    _restart = Timer(delay, () {
      if (_changes.hasListener) unawaited(_start());
    });
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }
}
