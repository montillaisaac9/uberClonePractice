/// Permissions service for handling app permissions.
/// 
/// This service provides a unified API for checking and requesting
/// permissions across the app, abstracting the permission_handler package.
library;

import 'package:permission_handler/permission_handler.dart' as ph;

/// Types of permissions the app needs
enum PermissionType {
  location,
  locationAlways,
  notifications,
  camera,
  storage,
}

/// Status of a permission request
enum AppPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  notDetermined,
  restricted,
}

/// Service for handling app permissions.
/// 
/// Usage:
/// ```dart
/// final service = PermissionsService();
/// final status = await service.checkPermission(PermissionType.location);
/// if (status != AppPermissionStatus.granted) {
///   final newStatus = await service.requestPermission(PermissionType.location);
/// }
/// ```
class PermissionsService {
  const PermissionsService();

  /// Maps our PermissionType to permission_handler's Permission
  ph.Permission _mapPermissionType(PermissionType type) {
    switch (type) {
      case PermissionType.location:
        return ph.Permission.locationWhenInUse;
      case PermissionType.locationAlways:
        return ph.Permission.locationAlways;
      case PermissionType.notifications:
        return ph.Permission.notification;
      case PermissionType.camera:
        return ph.Permission.camera;
      case PermissionType.storage:
        return ph.Permission.storage;
    }
  }

  /// Maps permission_handler's status to our AppPermissionStatus
  AppPermissionStatus _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted) return AppPermissionStatus.granted;
    if (status.isDenied) return AppPermissionStatus.denied;
    if (status.isPermanentlyDenied) return AppPermissionStatus.permanentlyDenied;
    if (status.isRestricted) return AppPermissionStatus.restricted;
    return AppPermissionStatus.notDetermined;
  }

  /// Check the current status of a permission
  Future<AppPermissionStatus> checkPermission(PermissionType type) async {
    final permission = _mapPermissionType(type);
    final status = await permission.status;
    return _mapStatus(status);
  }

  /// Request a permission from the user
  Future<AppPermissionStatus> requestPermission(PermissionType type) async {
    final permission = _mapPermissionType(type);
    final status = await permission.request();
    return _mapStatus(status);
  }

  /// Check multiple permissions at once
  Future<Map<PermissionType, AppPermissionStatus>> checkPermissions(
    List<PermissionType> types,
  ) async {
    final results = <PermissionType, AppPermissionStatus>{};
    for (final type in types) {
      results[type] = await checkPermission(type);
    }
    return results;
  }

  /// Request multiple permissions at once
  Future<Map<PermissionType, AppPermissionStatus>> requestPermissions(
    List<PermissionType> types,
  ) async {
    final permissions = types.map(_mapPermissionType).toList();
    final statuses = await permissions.request();
    
    final results = <PermissionType, AppPermissionStatus>{};
    for (var i = 0; i < types.length; i++) {
      final status = statuses[permissions[i]];
      results[types[i]] = status != null 
          ? _mapStatus(status) 
          : AppPermissionStatus.notDetermined;
    }
    return results;
  }

  /// Open app settings (for permanently denied permissions)
  Future<bool> openAppSettings() async {
    return await ph.openAppSettings();
  }

  /// Check if location services are enabled on the device
  Future<bool> isLocationServiceEnabled() async {
    return await ph.Permission.locationWhenInUse.serviceStatus.isEnabled;
  }
}
