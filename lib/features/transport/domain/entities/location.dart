/// Location entity for the transport feature.
library;

/// Represents a geographic location with coordinates
class Location {
  final double latitude;
  final double longitude;
  final String? address;
  final String? placeId;
  final String? name;
  final double? heading;

  const Location({
    required this.latitude,
    required this.longitude,
    this.address,
    this.placeId,
    this.name,
    this.heading,
  });

  /// Create from coordinates only
  factory Location.fromCoords(double lat, double lng) {
    return Location(latitude: lat, longitude: lng);
  }

  /// Check if two locations are approximately equal
  bool isNear(Location other, {double threshold = 0.0001}) {
    return (latitude - other.latitude).abs() < threshold &&
           (longitude - other.longitude).abs() < threshold;
  }

  @override
  String toString() => 'Location($latitude, $longitude)';
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Location &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => latitude.hashCode ^ longitude.hashCode;
}
