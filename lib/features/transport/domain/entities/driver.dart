/// Driver entity for the transport feature.
library;

/// Represents a driver assigned to a ride
class Driver {
  final String id;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final double rating;
  final int totalRides;
  final String phone;
  final Vehicle? vehicle;
  
  // Simplified fields for when full vehicle object is not available
  final String? _vehicleModel;
  final String? _plateNumber;
  final String? _vehicleColor;

  const Driver({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    required this.rating,
    this.totalRides = 0,
    this.phone = '',
    this.vehicle,
    String? vehicleModel,
    String? plateNumber,
    String? vehicleColor,
  }) : _vehicleModel = vehicleModel,
       _plateNumber = plateNumber,
       _vehicleColor = vehicleColor;

  /// Convenience constructor with simplified fields
  const Driver.simple({
    required this.id,
    required String name,
    required this.rating,
    String? vehicleModel,
    String? plateNumber,
    String? vehicleColor,
    this.photoUrl,
  }) : firstName = name,
       lastName = '',
       totalRides = 0,
       phone = '',
       vehicle = null,
       _vehicleModel = vehicleModel,
       _plateNumber = plateNumber,
       _vehicleColor = vehicleColor;

  String get fullName => lastName.isEmpty ? firstName : '$firstName $lastName';
  String get name => fullName;
  
  String get ratingDisplay => rating.toStringAsFixed(1);
  
  /// Get vehicle model from vehicle object or simplified field
  String get vehicleModel => vehicle?.displayName ?? _vehicleModel ?? 'Vehículo';
  
  /// Get plate number from vehicle object or simplified field  
  String get plateNumber => vehicle?.licensePlate ?? _plateNumber ?? '';
  
  /// Get vehicle color from vehicle object or simplified field
  String get vehicleColor => vehicle?.color ?? _vehicleColor ?? '';
}

/// Represents a vehicle
class Vehicle {
  final String id;
  final String brand;
  final String model;
  final String color;
  final String licensePlate;
  final int year;
  final String? photoUrl;

  const Vehicle({
    required this.id,
    required this.brand,
    required this.model,
    required this.color,
    required this.licensePlate,
    required this.year,
    this.photoUrl,
  });

  String get displayName => '$brand $model';
  String get fullDescription => '$brand $model ($color) - $licensePlate';
}

