/// Ride entity for the transport feature.
library;

import 'location.dart';
import 'driver.dart';
import 'vehicle_type.dart';
import 'stop_point.dart';
import 'promotion.dart';

/// Current status of a ride
enum RideStatus {
  idle,
  selectingDestination,
  confirmingOrigin,
  selectingVehicle,
  selectingPayment,
  searchingDriver,
  driverAssigned,
  driverComing,
  driverArrived,
  tripStarted,
  inTransit,
  atStop,
  arrivedDestination,
  rating,
  completed,
  cancelled,
}

/// Represents a ride/trip
class Ride {
  final String? id;
  final RideStatus status;
  
  // Locations
  final Location? origin;
  final Location? destination;
  final List<StopPoint> stops;
  final int currentStopIndex;
  
  // Vehicle & Driver
  final VehicleType? selectedVehicleType;
  final Driver? driver;
  final Location? driverLocation;
  
  // Pricing
  final double? estimatedFare;
  final double? actualFare;
  final Promotion? appliedPromotion;
  final double? discount;
  
  // Payment
  final String? paymentMethodId;
  final String? paymentType;
  
  // Scheduling
  final DateTime? scheduledFor;
  final bool isScheduled;
  
  // Route info
  final double? distanceKm;
  final int? durationMinutes;
  final List<Location>? routePolyline;
  
  // Timestamps
  final DateTime? createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  
  // Rating
  final int? rating;
  final String? ratingComment;

  const Ride({
    this.id,
    this.status = RideStatus.idle,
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
    this.routePolyline,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    this.rating,
    this.ratingComment,
  });

  /// Get final fare (with discount applied)
  double get finalFare {
    final base = estimatedFare ?? 0;
    return base - (discount ?? 0);
  }

  /// Check if ride is in an active state
  bool get isActive {
    return status.index >= RideStatus.searchingDriver.index &&
           status.index <= RideStatus.rating.index;
  }

  /// Check if driver is on the way
  bool get isDriverComing {
    return status == RideStatus.driverAssigned ||
           status == RideStatus.driverComing;
  }

  /// Check if trip is in progress
  bool get isTripInProgress {
    return status == RideStatus.tripStarted ||
           status == RideStatus.inTransit ||
           status == RideStatus.atStop;
  }

  /// Get intermediate stops only
  List<StopPoint> get intermediateStops {
    return stops.where((s) => s.type == StopType.intermediate).toList();
  }

  /// Get current stop
  StopPoint? get currentStop {
    if (currentStopIndex >= 0 && currentStopIndex < stops.length) {
      return stops[currentStopIndex];
    }
    return null;
  }

  /// Get ETA display string
  String? get etaDisplay {
    if (durationMinutes == null) return null;
    if (durationMinutes! < 60) {
      return '$durationMinutes min';
    }
    final hours = durationMinutes! ~/ 60;
    final mins = durationMinutes! % 60;
    return '$hours h $mins min';
  }

  Ride copyWith({
    String? id,
    RideStatus? status,
    Location? origin,
    bool clearOrigin = false,
    Location? destination,
    bool clearDestination = false,
    List<StopPoint>? stops,
    int? currentStopIndex,
    VehicleType? selectedVehicleType,
    Driver? driver,
    Location? driverLocation,
    double? estimatedFare,
    double? actualFare,
    Promotion? appliedPromotion,
    double? discount,
    String? paymentMethodId,
    String? paymentType,
    DateTime? scheduledFor,
    bool? isScheduled,
    double? distanceKm,
    int? durationMinutes,
    List<Location>? routePolyline,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    int? rating,
    String? ratingComment,
  }) {
    return Ride(
      id: id ?? this.id,
      status: status ?? this.status,
      origin: clearOrigin ? null : (origin ?? this.origin),
      destination: clearDestination ? null : (destination ?? this.destination),
      stops: stops ?? this.stops,
      currentStopIndex: currentStopIndex ?? this.currentStopIndex,
      selectedVehicleType: selectedVehicleType ?? this.selectedVehicleType,
      driver: driver ?? this.driver,
      driverLocation: driverLocation ?? this.driverLocation,
      estimatedFare: estimatedFare ?? this.estimatedFare,
      actualFare: actualFare ?? this.actualFare,
      appliedPromotion: appliedPromotion ?? this.appliedPromotion,
      discount: discount ?? this.discount,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      paymentType: paymentType ?? this.paymentType,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      isScheduled: isScheduled ?? this.isScheduled,
      distanceKm: distanceKm ?? this.distanceKm,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      routePolyline: routePolyline ?? this.routePolyline,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      rating: rating ?? this.rating,
      ratingComment: ratingComment ?? this.ratingComment,
    );
  }
}
