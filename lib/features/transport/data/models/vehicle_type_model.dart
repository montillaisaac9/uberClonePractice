/// Vehicle type model with JSON serialization.
library;

import '../../domain/entities/vehicle_type.dart' as entity;

/// Tier model for nested tiers in vehicle types
class VehicleTierModel {
  final int id;
  final String name;
  final String? description;
  final double baseFare;
  final double minimumFare;
  final double perMinuteRate;
  final double perKmRate;
  final String? imageUrl;
  final Map<String, double> multipliers;
  final int minPassengers;
  final int maxPassengers;
  final int priority;

  const VehicleTierModel({
    required this.id,
    required this.name,
    this.description,
    required this.baseFare,
    required this.minimumFare,
    required this.perMinuteRate,
    required this.perKmRate,
    this.imageUrl,
    required this.multipliers,
    required this.minPassengers,
    required this.maxPassengers,
    required this.priority,
  });

  factory VehicleTierModel.fromJson(Map<String, dynamic> json) {
    return VehicleTierModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
      baseFare: (json['baseFare'] as num).toDouble(),
      minimumFare: (json['minimumFare'] as num).toDouble(),
      perMinuteRate: (json['perMinuteRate'] as num).toDouble(),
      perKmRate: (json['perKmRate'] as num).toDouble(),
      imageUrl: json['imageUrl'] as String?,
      multipliers: (json['multipliers'] as Map<String, dynamic>)
          .map((key, value) => MapEntry(key, (value as num).toDouble())),
      minPassengers: json['minPassengers'] as int,
      maxPassengers: json['maxPassengers'] as int,
      priority: json['priority'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'baseFare': baseFare,
      'minimumFare': minimumFare,
      'perMinuteRate': perMinuteRate,
      'perKmRate': perKmRate,
      'imageUrl': imageUrl,
      'multipliers': multipliers,
      'minPassengers': minPassengers,
      'maxPassengers': maxPassengers,
      'priority': priority,
    };
  }
}

/// Vehicle type data model for API communication
class VehicleTypeModel {
  final int id;
  final String name;
  final String displayName;
  final String? icon;
  final List<VehicleTierModel> tiers;

  const VehicleTypeModel({
    required this.id,
    required this.name,
    required this.displayName,
    this.icon,
    this.tiers = const [],
  });

  factory VehicleTypeModel.fromJson(Map<String, dynamic> json) {
    return VehicleTypeModel(
      id: json['id'] as int,
      name: json['name'] as String,
      displayName: json['displayName'] as String,
      icon: json['icon'] as String?,
      tiers: (json['tiers'] as List<dynamic>?)
              ?.map((e) => VehicleTierModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'displayName': displayName,
      'icon': icon,
      'tiers': tiers.map((t) => t.toJson()).toList(),
    };
  }

  /// Derive category from name (e.g., "car" -> "car", "motorcycle" -> "moto")
  String _deriveCategory(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('motorcycle') || lowerName.contains('moto')) {
      return 'moto';
    }
    if (lowerName.contains('van')) {
      return 'van';
    }
    return 'car'; // default
  }

  /// Convert to entities - creates one VehicleType per tier
  /// Derives category from name (e.g., "car" -> "car", "motorcycle" -> "moto")
  List<entity.VehicleType> toEntities() {
    final category = _deriveCategory(name);

    if (tiers.isEmpty) {
      // If no tiers, create a single vehicle type with default values
      return [
        entity.VehicleType(
          id: id.toString(),
          name: displayName,
          description: name,
          category: category,
          basePrice: 0.0,
          pricePerKm: 0.0,
          pricePerMinute: 0.0,
          iconUrl: icon,
          maxPassengers: 4,
          estimatedArrivalMinutes: 5,
          tierId: 0, // No tier available
          vehicleTypeId: id,
        ),
      ];
    }

    // Create one VehicleType entity per tier
    return tiers.map((tier) {
      return entity.VehicleType(
        id: '${id}_${tier.id}', // Combine vehicle type id and tier id
        name: tier.name,
        description: tier.description ?? displayName,
        category: category,
        basePrice: tier.baseFare,
        pricePerKm: tier.perKmRate,
        pricePerMinute: tier.perMinuteRate,
        iconUrl: tier.imageUrl ?? icon,
        maxPassengers: tier.maxPassengers,
        estimatedArrivalMinutes: 5, // Default ETA
        tier: tier.name.toLowerCase(),
        tierId: tier.id, // Backend tier ID
        vehicleTypeId: id, // Backend vehicle type ID
      );
    }).toList();
  }

  /// Convert to a single entity (for use in RideModel where only one tier is selected)
  /// Returns the first tier if available, otherwise creates a default one
  entity.VehicleType toEntity() {
    if (tiers.isEmpty) {
      // If no tiers, create a single vehicle type with default values
      final category = _deriveCategory(name);
      return entity.VehicleType(
        id: id.toString(),
        name: displayName,
        description: name,
        category: category,
        basePrice: 0.0,
        pricePerKm: 0.0,
        pricePerMinute: 0.0,
        iconUrl: icon,
        maxPassengers: 4,
        estimatedArrivalMinutes: 5,
        tierId: 0, // No tier available
        vehicleTypeId: id,
      );
    }

    // Return the first tier (highest priority)
    final tier = tiers.first;
    final category = _deriveCategory(name);
    return entity.VehicleType(
      id: '${id}_${tier.id}',
      name: tier.name,
      description: tier.description ?? displayName,
      category: category,
      basePrice: tier.baseFare,
      pricePerKm: tier.perKmRate,
      pricePerMinute: tier.perMinuteRate,
      iconUrl: tier.imageUrl ?? icon,
      maxPassengers: tier.maxPassengers,
      estimatedArrivalMinutes: 5,
      tier: tier.name.toLowerCase(),
      tierId: tier.id,
      vehicleTypeId: id,
    );
  }

  factory VehicleTypeModel.fromEntity(entity.VehicleType type) {
    // Reverse mapping - may not be needed
    return VehicleTypeModel(
      id: int.tryParse(type.id) ?? 0,
      name: type.name,
      displayName: type.name,
      icon: type.iconUrl,
      tiers: [],
    );
  }
}
