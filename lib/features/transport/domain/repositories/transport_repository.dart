/// Transport repository interface.
library;

import '../entities/entities.dart';

/// Repository interface for transport operations
abstract class TransportRepository {
  /// Get available vehicle types
  Future<List<VehicleType>> getVehicleTypes();

  /// Get available payment methods
  Future<List<PaymentMethod>> getPaymentMethods();
  
  /// Get route information between two points
  Future<RouteInfo> getRouteInfo(Location origin, Location destination);
  
  /// Get route with multiple stops
  Future<RouteInfo> getRouteWithStops(List<Location> stops);
  
  /// Validate a promo code
  Future<Promotion?> validatePromoCode(String code, double fareAmount);
  
  /// Create a ride request
  Future<Ride> createRide(CreateRideRequest request);
  
  /// Create a scheduled ride
  Future<Ride> createScheduledRide(CreateRideRequest request);
  
  /// Get scheduled rides for the user
  Future<List<Ride>> getScheduledRides();
  
  /// Cancel a scheduled ride
  Future<void> cancelScheduledRide(String rideId);
  
  /// Cancel a ride
  Future<void> cancelRide(String rideId, {String? reason});
  
  /// Get current active ride (if any)
  Future<Ride?> getCurrentRide();
  
  /// Submit rating for a ride
  Future<void> submitRating(String rideId, int rating, String? comment);
  
  /// Get saved addresses for the user
  Future<List<SavedAddress>> getSavedAddresses();
  
  /// Save a new address
  Future<SavedAddress> saveAddress(SavedAddress address);

  /// Update an existing saved address
  Future<SavedAddress> updateSavedAddress(SavedAddress address);

  /// Delete a saved address
  Future<void> deleteSavedAddress(String id);
  
  /// Search for places (autocomplete)
  Future<List<PlaceResult>> searchPlaces(String query, Location? near);
  
  /// Get place details by ID
  Future<Location> getPlaceDetails(String placeId);
  
  /// Reverse geocode coordinates to address
  Future<String> reverseGeocode(Location location);

  /// Get stops for a specific ride
  Future<List<StopPoint>> getRideStops(String rideId);

  /// Mark arrival at a stop
  Future<void> arriveAtStop(String rideId, int stopIndex);

  /// Trigger SOS emergency alert
  Future<void> triggerSOS(String rideId, Map<String, dynamic> locationData);
}

/// Route information between two points
class RouteInfo {
  final double distanceKm;
  final int durationMinutes;
  final List<Location> polyline;
  final List<SegmentInfo>? segments;

  const RouteInfo({
    required this.distanceKm,
    required this.durationMinutes,
    required this.polyline,
    this.segments,
  });
}

/// Information about a segment of a multi-stop route
class SegmentInfo {
  final int fromStopIndex;
  final int toStopIndex;
  final double distanceKm;
  final int durationMinutes;
  final double fare;

  const SegmentInfo({
    required this.fromStopIndex,
    required this.toStopIndex,
    required this.distanceKm,
    required this.durationMinutes,
    required this.fare,
  });
}

/// Request to create a new ride
class CreateRideRequest {
  final Location origin;
  final Location destination;
  final List<StopPoint> stops;
  final int tierId;
  final int requestedVehicleTypeId;
  final String paymentMethodId;
  final String? promoCode;
  final DateTime? scheduledFor;

  const CreateRideRequest({
    required this.origin,
    required this.destination,
    this.stops = const [],
    required this.tierId,
    required this.requestedVehicleTypeId,
    required this.paymentMethodId,
    this.promoCode,
    this.scheduledFor,
  });
}

/// A saved address (home, work, favorite)
class SavedAddress {
  final String id;
  final String name;
  final String address;
  final Location location;
  final SavedAddressType type;
  final String? icon;

  const SavedAddress({
    required this.id,
    required this.name,
    required this.address,
    required this.location,
    required this.type,
    this.icon,
  });
}

enum SavedAddressType {
  home,
  work,
  school,
  university,
  gym,
  club,
  supermarket,
  vet,
  park,
  restaurant,
  pharmacy,
  hospital,
  other,
}

extension SavedAddressTypeX on SavedAddressType {
  String get displayName {
    switch (this) {
      case SavedAddressType.home: return 'Casa';
      case SavedAddressType.work: return 'Trabajo';
      case SavedAddressType.school: return 'Escuela';
      case SavedAddressType.university: return 'Universidad';
      case SavedAddressType.gym: return 'Gimnasio';
      case SavedAddressType.club: return 'Club';
      case SavedAddressType.supermarket: return 'Supermercado';
      case SavedAddressType.vet: return 'Veterinario';
      case SavedAddressType.park: return 'Parque';
      case SavedAddressType.restaurant: return 'Restaurante';
      case SavedAddressType.pharmacy: return 'Farmacia';
      case SavedAddressType.hospital: return 'Hospital';
      case SavedAddressType.other: return 'Otro';
    }
  }

  // Helper to map type to default icon (can be overridden in UI depending on icon pack available)
  // We will handle icon mapping in the UI layer or a separate config to avoid importing Flutter Material in domain if strict clean arch is desired, 
  // but for practical Flutter clean arch, often simple DTOs/Entities might exist. 
  // However, TransportRepository is in domain, which should NOT depend on Flutter Material usually.
  // The existing file does NOT import material, so we should NOT add icons here.
  // We'll keep it clean.
}

/// Result from places search
class PlaceResult {
  final String placeId;
  final String primaryText;
  final String secondaryText;
  final double? distance;

  const PlaceResult({
    required this.placeId,
    required this.primaryText,
    required this.secondaryText,
    this.distance,
  });
}
