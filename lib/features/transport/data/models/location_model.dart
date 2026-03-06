/// Location model with JSON serialization.
library;

import '../../domain/entities/location.dart' as entity;

/// Location data model for API communication
class LocationModel {
  final double latitude;
  final double longitude;
  final String? address;
  final String? placeId;
  final String? name;
  final double? heading;

  const LocationModel({
    required this.latitude,
    required this.longitude,
    this.address,
    this.placeId,
    this.name,
    this.heading,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      address: json['address'] as String?,
      placeId: json['placeId'] as String?,
      name: json['name'] as String?,
      heading: (json['heading'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      if (address != null) 'address': address,
      if (placeId != null) 'placeId': placeId,
      if (name != null) 'name': name,
      if (heading != null) 'heading': heading,
    };
  }

  entity.Location toEntity() {
    return entity.Location(
      latitude: latitude,
      longitude: longitude,
      address: address,
      placeId: placeId,
      name: name,
      heading: heading,
    );
  }

  factory LocationModel.fromEntity(entity.Location location) {
    return LocationModel(
      latitude: location.latitude,
      longitude: location.longitude,
      address: location.address,
      placeId: location.placeId,
      name: location.name,
      heading: location.heading,
    );
  }
}
