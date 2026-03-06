/// StopPoint entity for the transport feature.
library;

import 'location.dart';

/// Represents a stop point in a ride (pickup, intermediate, or destination)
class StopPoint {
  final int order;
  final Location location;
  final String address;
  final StopType type;
  final DateTime? arrivedAt;
  final Duration? waitTime;
  final bool isCompleted;

  const StopPoint({
    required this.order,
    required this.location,
    required this.address,
    required this.type,
    this.arrivedAt,
    this.waitTime,
    this.isCompleted = false,
  });

  /// Check if this is an intermediate stop
  bool get isIntermediate => type == StopType.intermediate;

  /// Check if the driver has arrived at this stop
  bool get hasArrived => arrivedAt != null;

  StopPoint copyWith({
    int? order,
    Location? location,
    String? address,
    StopType? type,
    DateTime? arrivedAt,
    Duration? waitTime,
    bool? isCompleted,
  }) {
    return StopPoint(
      order: order ?? this.order,
      location: location ?? this.location,
      address: address ?? this.address,
      type: type ?? this.type,
      arrivedAt: arrivedAt ?? this.arrivedAt,
      waitTime: waitTime ?? this.waitTime,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Type of stop in the ride
enum StopType {
  pickup,
  intermediate,
  destination,
}
