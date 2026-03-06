/// Map utilities for the transport feature.
/// 
/// Contains helper functions for generating nearby drivers,
/// calculating distances, and other map-related operations.
library;

import 'dart:math';
import '../../domain/entities/location.dart';

/// Represents a nearby driver with location and vehicle type
class NearbyDriver {
  final Location location;
  final String vehicleType; // 'car' or 'moto'
  final double heading; // Direction the vehicle is facing (0-360)
  
  const NearbyDriver({
    required this.location,
    required this.vehicleType,
    required this.heading,
  });
  
  bool get isCar => vehicleType == 'car';
  bool get isMoto => vehicleType == 'moto';
}

/// Generates random nearby driver locations around a center point
/// 
/// [center] - The user's current location
/// [count] - Number of drivers to generate
/// [radiusKm] - Maximum distance from center in kilometers
/// [carRatio] - Ratio of cars to motos (0.0 to 1.0, default 0.6 = 60% cars)
List<NearbyDriver> generateNearbyDrivers({
  required Location center,
  int count = 12,
  double radiusKm = 2.0,
  double carRatio = 0.6,
}) {
  final random = Random();
  final drivers = <NearbyDriver>[];
  
  for (int i = 0; i < count; i++) {
    // Generate random distance (weighted towards closer distances for realism)
    final distance = radiusKm * pow(random.nextDouble(), 0.7);
    
    // Generate random angle (0-360 degrees)
    final angle = random.nextDouble() * 2 * pi;
    
    // Convert polar to cartesian offset
    // 1 degree of latitude ≈ 111 km
    // 1 degree of longitude varies with latitude, but ≈ 111 * cos(lat) km
    final latOffset = (distance / 111.0) * cos(angle);
    final lngOffset = (distance / (111.0 * cos(center.latitude * pi / 180))) * sin(angle);
    
    final driverLocation = Location(
      latitude: center.latitude + latOffset,
      longitude: center.longitude + lngOffset,
    );
    
    // Determine vehicle type based on ratio
    final isCar = random.nextDouble() < carRatio;
    
    // Random heading for vehicle direction
    final heading = random.nextDouble() * 360;
    
    drivers.add(NearbyDriver(
      location: driverLocation,
      vehicleType: isCar ? 'car' : 'moto',
      heading: heading,
    ));
  }
  
  return drivers;
}

/// Calculate the bounding box that contains all points with optional padding
class MapBoundsHelper {
  /// Calculate bounds that contain all points
  static Bounds? calculateBounds(List<Location> points) {
    if (points.isEmpty) return null;
    
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    
    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }
    
    return Bounds(
      southwest: Location(latitude: minLat, longitude: minLng),
      northeast: Location(latitude: maxLat, longitude: maxLng),
    );
  }
  
  /// Expand bounds by a percentage to add padding
  static Bounds expandBounds(Bounds bounds, double paddingPercent) {
    final latDiff = bounds.northeast.latitude - bounds.southwest.latitude;
    final lngDiff = bounds.northeast.longitude - bounds.southwest.longitude;
    
    final latPadding = latDiff * paddingPercent;
    final lngPadding = lngDiff * paddingPercent;
    
    return Bounds(
      southwest: Location(
        latitude: bounds.southwest.latitude - latPadding,
        longitude: bounds.southwest.longitude - lngPadding,
      ),
      northeast: Location(
        latitude: bounds.northeast.latitude + latPadding,
        longitude: bounds.northeast.longitude + lngPadding,
      ),
    );
  }
}

/// Simple bounds class
class Bounds {
  final Location southwest;
  final Location northeast;
  
  const Bounds({
    required this.southwest,
    required this.northeast,
  });
}
