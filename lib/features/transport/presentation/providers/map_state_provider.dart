/// Map State Provider
/// 
/// Provides reactive state for map interactions, enabling communication
/// between the ReusableMap widget and overlay components like ConfirmOriginStep.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/location.dart';

/// State for map interactions
class MapInteractionState {
  /// Whether the map is currently being moved by the user
  final bool isMoving;
  
  /// The current center of the map
  final Location? center;
  
  /// The current zoom level
  final double? zoom;
  
  const MapInteractionState({
    this.isMoving = false,
    this.center,
    this.zoom,
  });
  
  MapInteractionState copyWith({
    bool? isMoving,
    Location? center,
    double? zoom,
  }) {
    return MapInteractionState(
      isMoving: isMoving ?? this.isMoving,
      center: center ?? this.center,
      zoom: zoom ?? this.zoom,
    );
  }
}

/// Notifier for map interaction state
class MapInteractionNotifier extends StateNotifier<MapInteractionState> {
  MapInteractionNotifier() : super(const MapInteractionState());
  
  /// Called when the map starts moving
  void onMapMoveStart() {
    state = state.copyWith(isMoving: true);
  }
  
  /// Called when the map stops moving (idle)
  void onMapIdle(double latitude, double longitude) {
    state = state.copyWith(
      isMoving: false,
      center: Location(latitude: latitude, longitude: longitude),
    );
  }
  
  /// Called during camera movement
  void onCameraMove(double latitude, double longitude, double zoom) {
    state = state.copyWith(
      center: Location(latitude: latitude, longitude: longitude),
      zoom: zoom,
    );
  }
  
  /// Set initial center (e.g., from user location)
  /// Always updates the center to ensure proper positioning
  void setInitialCenter(Location location) {
    state = state.copyWith(center: location);
  }
  
  /// Reset state
  void reset() {
    state = const MapInteractionState();
  }
}

/// Provider for map interaction state
final mapInteractionProvider = StateNotifierProvider<MapInteractionNotifier, MapInteractionState>((ref) {
  return MapInteractionNotifier();
});

