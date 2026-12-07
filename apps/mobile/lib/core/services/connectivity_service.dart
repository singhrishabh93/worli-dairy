import 'package:connectivity_plus/connectivity_plus.dart';

/// Thin wrapper over connectivity_plus. Used by the rider sync controller to
/// flush the offline queue when the device comes back online.
///
/// Note: connectivity only reports the *interface* state, not real reachability,
/// so the sync path still treats a failed request as "stay queued" — the queue
/// is the source of truth, connectivity is just a hint to try now.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _isOnline(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  Future<bool> isOnline() async =>
      _isOnline(await _connectivity.checkConnectivity());

  /// Emits true when a connection appears, false when it drops.
  Stream<bool> get onlineChanges =>
      _connectivity.onConnectivityChanged.map(_isOnline);
}
