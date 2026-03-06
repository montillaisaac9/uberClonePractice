/// Ride model with JSON serialization.
library;

import '../../domain/entities/entities.dart' as entity;
import 'location_model.dart';
import 'driver_model.dart';
import 'vehicle_type_model.dart';

/// Ride data model for API communication
class RideModel {
  final String? id;
  final String status;
  final LocationModel? origin;
  final LocationModel? destination;
  final List<StopPointModel> stops;
  final int currentStopIndex;
  final VehicleTypeModel? selectedVehicleType;
  final DriverModel? driver;
  final LocationModel? driverLocation;
  final double? estimatedFare;
  final double? actualFare;
  final PromotionModel? appliedPromotion;
  final double? discount;
  final String? paymentMethodId;
  final String? paymentType;
  final DateTime? scheduledFor;
  final bool isScheduled;
  final double? distanceKm;
  final int? durationMinutes;
  final DateTime? createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int? rating;
  final String? ratingComment;

  const RideModel({
    this.id,
    required this.status,
    this.origin,
    this.destination,
    this.stops = const [],
    this.currentStopIndex = 0,
    this.selectedVehicleType,
    this.driver,
    this.driverLocation,
    this.estimatedFare,
    this.actualFare,
    this.appliedPromotion,
    this.discount,
    this.paymentMethodId,
    this.paymentType,
    this.scheduledFor,
    this.isScheduled = false,
    this.distanceKm,
    this.durationMinutes,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    this.rating,
    this.ratingComment,
  });

  factory RideModel.fromJson(Map<String, dynamic> json) {
    return RideModel(
      id: json['id'] as String?,
      status: json['status'] as String,
      origin: json['origin'] != null
          ? LocationModel.fromJson(json['origin'] as Map<String, dynamic>)
          : null,
      destination: json['destination'] != null
          ? LocationModel.fromJson(json['destination'] as Map<String, dynamic>)
          : null,
      stops: (json['stops'] as List<dynamic>?)
              ?.map(
                  (e) => StopPointModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      currentStopIndex: json['currentStopIndex'] as int? ?? 0,
      selectedVehicleType: json['vehicleType'] != null
          ? VehicleTypeModel.fromJson(
              json['vehicleType'] as Map<String, dynamic>)
          : null,
      driver: json['driver'] != null
          ? DriverModel.fromJson(json['driver'] as Map<String, dynamic>)
          : null,
      driverLocation: json['driverLocation'] != null
          ? LocationModel.fromJson(
              json['driverLocation'] as Map<String, dynamic>)
          : null,
      estimatedFare: (json['estimatedFare'] as num?)?.toDouble(),
      actualFare: (json['actualFare'] as num?)?.toDouble(),
      appliedPromotion: json['appliedPromotion'] != null
          ? PromotionModel.fromJson(
              json['appliedPromotion'] as Map<String, dynamic>)
          : null,
      discount: (json['discount'] as num?)?.toDouble(),
      paymentMethodId: json['paymentMethodId'] as String?,
      paymentType: json['paymentType'] as String?,
      scheduledFor: json['scheduledFor'] != null
          ? DateTime.parse(json['scheduledFor'] as String)
          : null,
      isScheduled: json['isScheduled'] as bool? ?? false,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      durationMinutes: json['durationMinutes'] as int?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      startedAt: json['startedAt'] != null
          ? DateTime.parse(json['startedAt'] as String)
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
      rating: json['rating'] as int?,
      ratingComment: json['ratingComment'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'status': status,
      if (origin != null) 'origin': origin!.toJson(),
      if (destination != null) 'destination': destination!.toJson(),
      'stops': stops.map((s) => s.toJson()).toList(),
      'currentStopIndex': currentStopIndex,
      if (selectedVehicleType != null)
        'vehicleType': selectedVehicleType!.toJson(),
      if (driver != null) 'driver': driver!.toJson(),
      if (driverLocation != null) 'driverLocation': driverLocation!.toJson(),
      if (estimatedFare != null) 'estimatedFare': estimatedFare,
      if (actualFare != null) 'actualFare': actualFare,
      if (appliedPromotion != null)
        'appliedPromotion': appliedPromotion!.toJson(),
      if (discount != null) 'discount': discount,
      if (paymentMethodId != null) 'paymentMethodId': paymentMethodId,
      if (paymentType != null) 'paymentType': paymentType,
      if (scheduledFor != null) 'scheduledFor': scheduledFor!.toIso8601String(),
      'isScheduled': isScheduled,
      if (distanceKm != null) 'distanceKm': distanceKm,
      if (durationMinutes != null) 'durationMinutes': durationMinutes,
      if (rating != null) 'rating': rating,
      if (ratingComment != null) 'ratingComment': ratingComment,
    };
  }

  entity.Ride toEntity() {
    return entity.Ride(
      id: id,
      status: _parseStatus(status),
      origin: origin?.toEntity(),
      destination: destination?.toEntity(),
      stops: stops.map((s) => s.toEntity()).toList(),
      currentStopIndex: currentStopIndex,
      selectedVehicleType: selectedVehicleType?.toEntity(),
      driver: driver?.toEntity(),
      driverLocation: driverLocation?.toEntity(),
      estimatedFare: estimatedFare,
      actualFare: actualFare,
      appliedPromotion: appliedPromotion?.toEntity(),
      discount: discount,
      paymentMethodId: paymentMethodId,
      paymentType: paymentType,
      scheduledFor: scheduledFor,
      isScheduled: isScheduled,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      createdAt: createdAt,
      startedAt: startedAt,
      completedAt: completedAt,
      rating: rating,
      ratingComment: ratingComment,
    );
  }

  static entity.RideStatus _parseStatus(String status) {
    switch (status) {
      case 'idle':
        return entity.RideStatus.idle;
      case 'selectingDestination':
        return entity.RideStatus.selectingDestination;
      case 'confirmingOrigin':
        return entity.RideStatus.confirmingOrigin;
      case 'selectingVehicle':
        return entity.RideStatus.selectingVehicle;
      case 'selectingPayment':
        return entity.RideStatus.selectingPayment;
      case 'searchingDriver':
        return entity.RideStatus.searchingDriver;
      case 'driverAssigned':
        return entity.RideStatus.driverAssigned;
      case 'driverComing':
        return entity.RideStatus.driverComing;
      case 'driverArrived':
        return entity.RideStatus.driverArrived;
      case 'tripStarted':
        return entity.RideStatus.tripStarted;
      case 'inTransit':
        return entity.RideStatus.inTransit;
      case 'atStop':
        return entity.RideStatus.atStop;
      case 'arrivedDestination':
        return entity.RideStatus.arrivedDestination;
      case 'rating':
        return entity.RideStatus.rating;
      case 'completed':
        return entity.RideStatus.completed;
      case 'cancelled':
        return entity.RideStatus.cancelled;
      default:
        return entity.RideStatus.idle;
    }
  }

  factory RideModel.fromEntity(entity.Ride ride) {
    return RideModel(
      id: ride.id,
      status: ride.status.name,
      origin: ride.origin != null ? LocationModel.fromEntity(ride.origin!) : null,
      destination:
          ride.destination != null ? LocationModel.fromEntity(ride.destination!) : null,
      stops: ride.stops.map((s) => StopPointModel.fromEntity(s)).toList(),
      currentStopIndex: ride.currentStopIndex,
      selectedVehicleType: ride.selectedVehicleType != null
          ? VehicleTypeModel.fromEntity(ride.selectedVehicleType!)
          : null,
      driver: ride.driver != null ? DriverModel.fromEntity(ride.driver!) : null,
      driverLocation: ride.driverLocation != null
          ? LocationModel.fromEntity(ride.driverLocation!)
          : null,
      estimatedFare: ride.estimatedFare,
      actualFare: ride.actualFare,
      appliedPromotion: ride.appliedPromotion != null
          ? PromotionModel.fromEntity(ride.appliedPromotion!)
          : null,
      discount: ride.discount,
      paymentMethodId: ride.paymentMethodId,
      paymentType: ride.paymentType,
      scheduledFor: ride.scheduledFor,
      isScheduled: ride.isScheduled,
      distanceKm: ride.distanceKm,
      durationMinutes: ride.durationMinutes,
      createdAt: ride.createdAt,
      startedAt: ride.startedAt,
      completedAt: ride.completedAt,
      rating: ride.rating,
      ratingComment: ride.ratingComment,
    );
  }
}

/// Stop point data model
class StopPointModel {
  final int order;
  final LocationModel location;
  final String address;
  final String type;
  final DateTime? arrivedAt;
  final int? waitTimeSeconds;
  final bool isCompleted;

  const StopPointModel({
    required this.order,
    required this.location,
    required this.address,
    required this.type,
    this.arrivedAt,
    this.waitTimeSeconds,
    this.isCompleted = false,
  });

  factory StopPointModel.fromJson(Map<String, dynamic> json) {
    return StopPointModel(
      order: json['order'] as int,
      location:
          LocationModel.fromJson(json['location'] as Map<String, dynamic>),
      address: json['address'] as String,
      type: json['type'] as String,
      arrivedAt: json['arrivedAt'] != null
          ? DateTime.parse(json['arrivedAt'] as String)
          : null,
      waitTimeSeconds: json['waitTimeSeconds'] as int?,
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order': order,
      'location': location.toJson(),
      'address': address,
      'type': type,
      if (arrivedAt != null) 'arrivedAt': arrivedAt!.toIso8601String(),
      if (waitTimeSeconds != null) 'waitTimeSeconds': waitTimeSeconds,
      'isCompleted': isCompleted,
    };
  }

  entity.StopPoint toEntity() {
    return entity.StopPoint(
      order: order,
      location: location.toEntity(),
      address: address,
      type: _parseType(type),
      arrivedAt: arrivedAt,
      waitTime: waitTimeSeconds != null
          ? Duration(seconds: waitTimeSeconds!)
          : null,
      isCompleted: isCompleted,
    );
  }

  static entity.StopType _parseType(String type) {
    switch (type) {
      case 'pickup':
        return entity.StopType.pickup;
      case 'intermediate':
        return entity.StopType.intermediate;
      case 'destination':
        return entity.StopType.destination;
      default:
        return entity.StopType.pickup;
    }
  }

  factory StopPointModel.fromEntity(entity.StopPoint stop) {
    return StopPointModel(
      order: stop.order,
      location: LocationModel.fromEntity(stop.location),
      address: stop.address,
      type: stop.type.name,
      arrivedAt: stop.arrivedAt,
      waitTimeSeconds: stop.waitTime?.inSeconds,
      isCompleted: stop.isCompleted,
    );
  }
}

/// Promotion data model
class PromotionModel {
  final String id;
  final String code;
  final String type;
  final double value;
  final double? minFare;
  final double? maxDiscount;
  final DateTime? expiresAt;
  final bool isActive;

  const PromotionModel({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    this.minFare,
    this.maxDiscount,
    this.expiresAt,
    this.isActive = true,
  });

  factory PromotionModel.fromJson(Map<String, dynamic> json) {
    return PromotionModel(
      id: json['id'] as String,
      code: json['code'] as String,
      type: json['type'] as String,
      value: (json['value'] as num).toDouble(),
      minFare: (json['minFare'] as num?)?.toDouble(),
      maxDiscount: (json['maxDiscount'] as num?)?.toDouble(),
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : null,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'type': type,
      'value': value,
      if (minFare != null) 'minFare': minFare,
      if (maxDiscount != null) 'maxDiscount': maxDiscount,
      if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
      'isActive': isActive,
    };
  }

  entity.Promotion toEntity() {
    return entity.Promotion(
      id: id,
      code: code,
      type: type == 'percentage'
          ? entity.PromotionType.percentage
          : entity.PromotionType.fixedAmount,
      value: value,
      minFare: minFare,
      maxDiscount: maxDiscount,
      expiresAt: expiresAt,
      isActive: isActive,
    );
  }

  factory PromotionModel.fromEntity(entity.Promotion promo) {
    return PromotionModel(
      id: promo.id,
      code: promo.code,
      type: promo.type == entity.PromotionType.percentage ? 'percentage' : 'fixedAmount',
      value: promo.value,
      minFare: promo.minFare,
      maxDiscount: promo.maxDiscount,
      expiresAt: promo.expiresAt,
      isActive: promo.isActive,
    );
  }
}
