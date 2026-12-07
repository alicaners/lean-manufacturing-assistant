import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:injectable/injectable.dart';

/// Whether the phone has a network. Having one does not prove the server can be
/// reached (e.g. Wi-Fi without internet); the outbox finds that out when it sends.
abstract interface class ConnectivityStatus {
  Future<bool> isOnline();

  /// Emits when the phone gets or loses its network.
  Stream<bool> get changes;
}

/// [ConnectivityStatus] from the platform (connectivity_plus).
@LazySingleton(as: ConnectivityStatus)
class PlatformConnectivityStatus implements ConnectivityStatus {
  final Connectivity _connectivity = Connectivity();

  @override
  Future<bool> isOnline() async =>
      _hasNetwork(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get changes =>
      _connectivity.onConnectivityChanged.map(_hasNetwork).distinct();

  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}
