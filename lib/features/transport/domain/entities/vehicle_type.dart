/// Vehicle type entity for the transport feature.
library;

/// Vehicle category (car, motorcycle, etc.)
enum VehicleCategory {
  car,
  motorcycle,
  van,
}

/// Represents a vehicle type/tier (e.g., Económico, Comfort)
class VehicleType {
  final String id;
  final String name;
  final String? description;
  final VehicleCategory vehicleCategory;
  final int maxPassengers;
  final double basePrice;
  final double pricePerKm;
  final double pricePerMinute;
  final String? iconUrl;
  final List<String> features;
  final int estimatedArrivalMinutes;
  final String? tierName;
  // Backend IDs for API calls
  final int tierId;
  final int vehicleTypeId;

  VehicleType({
    required this.id,
    required this.name,
    this.description,
    VehicleCategory? vehicleCategory,
    String? category,
    int? maxPassengers,
    int? capacity,
    required this.basePrice,
    required this.pricePerKm,
    required this.pricePerMinute,
    this.iconUrl,
    this.features = const [],
    int? estimatedArrivalMinutes,
    int? eta,
    String? tier,
    required this.tierId,
    required this.vehicleTypeId,
  }) : vehicleCategory = vehicleCategory ?? _parseCategory(category),
       maxPassengers = maxPassengers ?? capacity ?? 4,
       estimatedArrivalMinutes = estimatedArrivalMinutes ?? eta ?? 5,
       tierName = tier;

  static VehicleCategory _parseCategory(String? category) {
    switch (category?.toLowerCase()) {
      case 'car':
        return VehicleCategory.car;
      case 'motorcycle':
      case 'moto':
        return VehicleCategory.motorcycle;
      case 'van':
        return VehicleCategory.van;
      default:
        return VehicleCategory.car;
    }
  }

  /// Get category as string for UI compatibility
  String get category {
    switch (vehicleCategory) {
      case VehicleCategory.car:
        return 'car';
      case VehicleCategory.motorcycle:
        return 'moto';
      case VehicleCategory.van:
        return 'van';
    }
  }

  /// Alias for maxPassengers
  int get capacity => maxPassengers;
  
  /// Alias for estimatedArrivalMinutes
  int get eta => estimatedArrivalMinutes;
  
  /// Get tier name
  String get tier => tierName ?? 'economy';

  /// Calculate fare for a given distance and duration
  double calculateFare(double distanceKm, int durationMinutes) {
    return basePrice + 
           (distanceKm * pricePerKm) + 
           (durationMinutes * pricePerMinute);
  }
}

