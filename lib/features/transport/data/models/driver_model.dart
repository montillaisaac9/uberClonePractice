/// Driver model with JSON serialization.
library;

import '../../domain/entities/driver.dart' as entity;

/// Driver data model for API communication
class DriverModel {
  final String id;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final double rating;
  final int totalRides;
  final String phone;
  final VehicleModel? vehicle;

  const DriverModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    required this.rating,
    required this.totalRides,
    required this.phone,
    this.vehicle,
  });

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      photoUrl: json['photoUrl'] as String?,
      rating: (json['rating'] as num).toDouble(),
      totalRides: json['totalRides'] as int? ?? 0,
      phone: json['phone'] as String,
      vehicle: json['vehicle'] != null 
          ? VehicleModel.fromJson(json['vehicle'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'rating': rating,
      'totalRides': totalRides,
      'phone': phone,
      if (vehicle != null) 'vehicle': vehicle!.toJson(),
    };
  }

  entity.Driver toEntity() {
    return entity.Driver(
      id: id,
      firstName: firstName,
      lastName: lastName,
      photoUrl: photoUrl,
      rating: rating,
      totalRides: totalRides,
      phone: phone,
      vehicle: vehicle?.toEntity(),
    );
  }

  factory DriverModel.fromEntity(entity.Driver driver) {
    return DriverModel(
      id: driver.id,
      firstName: driver.firstName,
      lastName: driver.lastName,
      photoUrl: driver.photoUrl,
      rating: driver.rating,
      totalRides: driver.totalRides,
      phone: driver.phone,
      vehicle: driver.vehicle != null ? VehicleModel.fromEntity(driver.vehicle!) : null,
    );
  }
}

/// Vehicle data model for API communication
class VehicleModel {
  final String id;
  final String brand;
  final String model;
  final String color;
  final String licensePlate;
  final int year;
  final String? photoUrl;

  const VehicleModel({
    required this.id,
    required this.brand,
    required this.model,
    required this.color,
    required this.licensePlate,
    required this.year,
    this.photoUrl,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      color: json['color'] as String,
      licensePlate: json['licensePlate'] as String,
      year: json['year'] as int,
      photoUrl: json['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand': brand,
      'model': model,
      'color': color,
      'licensePlate': licensePlate,
      'year': year,
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
  }

  entity.Vehicle toEntity() {
    return entity.Vehicle(
      id: id,
      brand: brand,
      model: model,
      color: color,
      licensePlate: licensePlate,
      year: year,
      photoUrl: photoUrl,
    );
  }

  factory VehicleModel.fromEntity(entity.Vehicle vehicle) {
    return VehicleModel(
      id: vehicle.id,
      brand: vehicle.brand,
      model: vehicle.model,
      color: vehicle.color,
      licensePlate: vehicle.licensePlate,
      year: vehicle.year,
      photoUrl: vehicle.photoUrl,
    );
  }
}
