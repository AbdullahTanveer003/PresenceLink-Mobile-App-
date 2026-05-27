import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService._();

  static final Connectivity _connectivity = Connectivity();

  /// Returns true if there is an active internet connection (WiFi or Mobile)
  static Future<bool> isConnected() async {
    final result = await _connectivity.checkConnectivity();
    return _hasConnection(result);
  }

  /// Exposes a stream that fires whenever the connectivity changes
  static Stream<bool> get connectivityStream {
    return _connectivity.onConnectivityChanged.map((result) => _hasConnection(result));
  }

  static bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }
}
