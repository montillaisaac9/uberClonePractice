import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Connectivity status enum
enum ConnectivityStatus {
  wifi,
  mobile,
  none,
}

/// Provider for monitoring network connectivity
final connectivityProvider = StreamProvider<ConnectivityStatus>((ref) {
  final connectivity = Connectivity();
  
  return connectivity.onConnectivityChanged.map((dynamic results) {
    if (results is List) {
      if (results.isEmpty || results.contains(ConnectivityResult.none)) {
        return ConnectivityStatus.none;
      }
      if (results.contains(ConnectivityResult.wifi)) {
        return ConnectivityStatus.wifi;
      }
      return ConnectivityStatus.mobile;
    } else {
      // Handle legacy single result
      final result = results as ConnectivityResult;
      if (result == ConnectivityResult.none) {
        return ConnectivityStatus.none;
      }
      if (result == ConnectivityResult.wifi) {
        return ConnectivityStatus.wifi;
      }
      return ConnectivityStatus.mobile;
    }
  });
});

/// Helper provider to check if online
final isOnlineProvider = Provider<bool>((ref) {
  final status = ref.watch(connectivityProvider).value;
  return status != ConnectivityStatus.none && status != null;
});
