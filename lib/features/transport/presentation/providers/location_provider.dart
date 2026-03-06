/// Location provider for streaming user location.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/entities/location.dart';

/// State for location tracking
class LocationState {
  final Location? currentLocation;
  final bool isTracking;
  final bool hasPermission;
  final String? error;

  const LocationState({
    this.currentLocation,
    this.isTracking = false,
    this.hasPermission = false,
    this.error,
  });

  LocationState copyWith({
    Location? currentLocation,
    bool? isTracking,
    bool? hasPermission,
    String? error,
    bool clearError = false,
  }) {
    return LocationState(
      currentLocation: currentLocation ?? this.currentLocation,
      isTracking: isTracking ?? this.isTracking,
      hasPermission: hasPermission ?? this.hasPermission,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Notifier for location tracking
class LocationNotifier extends StateNotifier<LocationState> {
  StreamSubscription<Position>? _positionSubscription;

  LocationNotifier() : super(const LocationState());

  /// Check and request location permission
  Future<bool> checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(
        hasPermission: false,
        error: 'Location services are disabled',
      );
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        state = state.copyWith(
          hasPermission: false,
          error: 'Location permission denied',
        );
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      state = state.copyWith(
        hasPermission: false,
        error: 'Location permission permanently denied',
      );
      return false;
    }

    state = state.copyWith(hasPermission: true, clearError: true);
    return true;
  }

  /// Get current location once
  Future<Location?> getCurrentLocation() async {
    try {
      final hasPermission = await checkPermission();
      if (!hasPermission) return null;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final location = Location(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      state = state.copyWith(currentLocation: location);
      return location;
    } catch (e) {
      state = state.copyWith(error: 'Failed to get location: $e');
      return null;
    }
  }

  /// Start continuous location tracking
  Future<void> startTracking() async {
    final hasPermission = await checkPermission();
    if (!hasPermission) return;

    state = state.copyWith(isTracking: true);

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      ),
    ).listen(
      (Position position) {
        state = state.copyWith(
          currentLocation: Location(
            latitude: position.latitude,
            longitude: position.longitude,
          ),
        );
      },
      onError: (error) {
        state = state.copyWith(error: 'Location tracking error: $error');
      },
    );
  }

  /// Stop location tracking
  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    state = state.copyWith(isTracking: false);
  }

  /// Calculate distance between two locations
  double calculateDistance(Location from, Location to) {
    return Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    ) / 1000; // Convert to km
  }

  /// Alias for checkPermission to match UI usage
  Future<bool> requestPermission() => checkPermission();

  /// Open app settings to fix permanently denied permissions
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  void dispose() {
    stopTracking();
    super.dispose();
  }
}

/// Provider for location state
final locationProvider = 
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  return LocationNotifier();
});
