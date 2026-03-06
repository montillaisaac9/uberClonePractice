/// Permissions state management with Riverpod.
/// 
/// Provides state notifiers for tracking permission status
/// and determining if critical permissions are granted.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/permissions_service.dart';

/// Provider for the PermissionsService
final permissionsServiceProvider = Provider<PermissionsService>((ref) {
  return const PermissionsService();
});

/// State class for permissions
class PermissionsState {
  final Map<PermissionType, AppPermissionStatus> statuses;
  final bool isLoading;
  final bool hasChecked;

  const PermissionsState({
    this.statuses = const {},
    this.isLoading = false,
    this.hasChecked = false,
  });

  /// Check if location permission is granted (critical)
  bool get isLocationGranted {
    final status = statuses[PermissionType.location];
    return status == AppPermissionStatus.granted;
  }

  /// Check if notifications permission is granted (important but skippable)
  bool get isNotificationsGranted {
    final status = statuses[PermissionType.notifications];
    return status == AppPermissionStatus.granted;
  }

  /// Check if all critical permissions are granted
  /// Location is CRITICAL - app cannot function without it
  bool get allCriticalPermissionsGranted => isLocationGranted;

  /// Check if any permission is permanently denied
  bool get hasAnyPermanentlyDenied {
    return statuses.values.any(
      (status) => status == AppPermissionStatus.permanentlyDenied,
    );
  }

  /// Check if location is permanently denied
  bool get isLocationPermanentlyDenied {
    return statuses[PermissionType.location] == 
           AppPermissionStatus.permanentlyDenied;
  }

  PermissionsState copyWith({
    Map<PermissionType, AppPermissionStatus>? statuses,
    bool? isLoading,
    bool? hasChecked,
  }) {
    return PermissionsState(
      statuses: statuses ?? this.statuses,
      isLoading: isLoading ?? this.isLoading,
      hasChecked: hasChecked ?? this.hasChecked,
    );
  }
}

/// State notifier for managing permissions
class PermissionsNotifier extends StateNotifier<PermissionsState> {
  final PermissionsService _service;

  PermissionsNotifier(this._service) : super(const PermissionsState());

  /// Critical permissions that the app needs to function
  static const List<PermissionType> criticalPermissions = [
    PermissionType.location,
  ];

  /// Important permissions that enhance the experience
  static const List<PermissionType> importantPermissions = [
    PermissionType.notifications,
  ];

  /// All permissions to check
  static const List<PermissionType> allPermissions = [
    PermissionType.location,
    PermissionType.notifications,
  ];

  /// Check all permission statuses
  Future<void> checkAllPermissions() async {
    debugPrint('[Permissions] Checking all permissions...');
    state = state.copyWith(isLoading: true);
    
    try {
      final statuses = await _service.checkPermissions(allPermissions)
          .timeout(const Duration(seconds: 5));
      
      debugPrint('[Permissions] Checked. Location: ${statuses[PermissionType.location]}');
      
      state = state.copyWith(
        statuses: statuses,
        isLoading: false,
        hasChecked: true,
      );
    } catch (e) {
      debugPrint('[Permissions] Error checking: $e');
      state = state.copyWith(
        isLoading: false,
        hasChecked: true, // Mark as checked even on error to avoid loop
      );
    }
  }

  /// Request a specific permission
  Future<AppPermissionStatus> requestPermission(PermissionType type) async {
    debugPrint('[Permissions] Requesting permission: $type');
    state = state.copyWith(isLoading: true);
    
    try {
      final status = await _service.requestPermission(type);
      debugPrint('[Permissions] Request result for $type: $status');
      
      final newStatuses = Map<PermissionType, AppPermissionStatus>.from(state.statuses);
      newStatuses[type] = status;
      
      state = state.copyWith(
        statuses: newStatuses,
        isLoading: false,
      );
      
      return status;
    } catch (e) {
      debugPrint('[Permissions] Error requesting $type: $e');
      state = state.copyWith(isLoading: false);
      return AppPermissionStatus.denied;
    }
  }

  /// Request location permission (critical)
  Future<AppPermissionStatus> requestLocationPermission() async {
    return requestPermission(PermissionType.location);
  }

  /// Request notifications permission (important)
  Future<AppPermissionStatus> requestNotificationsPermission() async {
    return requestPermission(PermissionType.notifications);
  }

  /// Open app settings
  Future<bool> openSettings() async {
    return await _service.openAppSettings();
  }

  /// Re-check permissions after returning from settings
  Future<void> refreshPermissions() async {
    await checkAllPermissions();
  }
}

/// Provider for the PermissionsNotifier
final permissionsProvider = 
    StateNotifierProvider<PermissionsNotifier, PermissionsState>((ref) {
  final service = ref.watch(permissionsServiceProvider);
  return PermissionsNotifier(service);
});
