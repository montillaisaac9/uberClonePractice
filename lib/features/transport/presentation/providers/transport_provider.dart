/// Transport state management with Riverpod.
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'package:yavoy_rides/core/storage/hive_service.dart';
import 'package:yavoy_rides/core/providers/core_providers.dart';
import '../../data/models/ride_model.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/transport_repository.dart';
import '../providers/transport_websocket_provider.dart';
import '../providers/repository_provider.dart';
import '../providers/location_provider.dart';
import '../../data/sources/transport_websocket_handler.dart';

const String _rideStorageKey = 'current_ride';

/// Transport flow state
class TransportState {
  // === Current Ride ===
  final Ride? currentRide;

  // === Loading States ===
  final bool isLoadingVehicleTypes;
  final bool isLoadingRoute;
  final bool isSearchingDriver;
  final bool isValidatingPromo;
  final bool isLoadingPlaces;
  final bool isCreatingRide;
  final bool isLoadingSavedAddresses;
  final bool isLoadingPaymentMethods;

  // === Data ===
  final List<VehicleType> vehicleTypes;
  final List<SavedAddress> savedAddresses;
  final List<PaymentMethod> paymentMethods;
  final List<PlaceResult> searchResults;
  final List<Location> nearbyDrivers;
  final String selectedVehicleCategory;

  // === Flow State ===
  final bool isPickingLocationToSave;

  // === Error State ===
  final String? error;
  final String? savedAddressesError;

  const TransportState({
    this.currentRide,
    this.isLoadingVehicleTypes = false,
    this.isLoadingRoute = false,
    this.isSearchingDriver = false,
    this.isValidatingPromo = false,
    this.isLoadingPlaces = false,
    this.isCreatingRide = false,
    this.isLoadingSavedAddresses = false,
    this.isLoadingPaymentMethods = false,
    this.savedAddressesError,
    this.vehicleTypes = const [],
    this.savedAddresses = const [],
    this.paymentMethods = const [],
    this.searchResults = const [],
    this.nearbyDrivers = const [],
    this.selectedVehicleCategory = 'car',
    this.isPickingLocationToSave = false,
    this.error,
  });

  /// Get current ride status
  RideStatus get status => currentRide?.status ?? RideStatus.idle;

  /// Check if there's an active ride
  bool get hasActiveRide => currentRide?.isActive ?? false;

  /// Check if any loading is in progress
  bool get isLoading =>
      isLoadingVehicleTypes ||
      isLoadingRoute ||
      isSearchingDriver ||
      isValidatingPromo ||
      isLoadingPlaces ||
      isCreatingRide ||
      isLoadingSavedAddresses ||
      isLoadingPaymentMethods;

  TransportState copyWith({
    Ride? currentRide,
    bool? isLoadingVehicleTypes,
    bool? isLoadingRoute,
    bool? isSearchingDriver,
    bool? isValidatingPromo,
    bool? isLoadingPlaces,
    bool? isLoadingSavedAddresses,
    bool? isLoadingPaymentMethods,
    String? savedAddressesError,
    bool clearSavedAddressesError = false,
    bool? isCreatingRide,
    List<VehicleType>? vehicleTypes,
    List<SavedAddress>? savedAddresses,
    List<PaymentMethod>? paymentMethods,
    List<PlaceResult>? searchResults,
    List<Location>? nearbyDrivers,
    String? selectedVehicleCategory,
    bool? isPickingLocationToSave,
    String? error,
    bool clearRide = false,
    bool clearError = false,
  }) {
    return TransportState(
      currentRide: clearRide ? null : (currentRide ?? this.currentRide),
      isLoadingVehicleTypes:
          isLoadingVehicleTypes ?? this.isLoadingVehicleTypes,
      isLoadingRoute: isLoadingRoute ?? this.isLoadingRoute,
      isSearchingDriver: isSearchingDriver ?? this.isSearchingDriver,
      isValidatingPromo: isValidatingPromo ?? this.isValidatingPromo,
      isLoadingPlaces: isLoadingPlaces ?? this.isLoadingPlaces,
      isCreatingRide: isCreatingRide ?? this.isCreatingRide,
      isLoadingSavedAddresses:
          isLoadingSavedAddresses ?? this.isLoadingSavedAddresses,
      isLoadingPaymentMethods:
          isLoadingPaymentMethods ?? this.isLoadingPaymentMethods,
      savedAddressesError: clearSavedAddressesError
          ? null
          : (savedAddressesError ?? this.savedAddressesError),
      vehicleTypes: vehicleTypes ?? this.vehicleTypes,
      savedAddresses: savedAddresses ?? this.savedAddresses,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      searchResults: searchResults ?? this.searchResults,
      nearbyDrivers: nearbyDrivers ?? this.nearbyDrivers,
      selectedVehicleCategory:
          selectedVehicleCategory ?? this.selectedVehicleCategory,
      isPickingLocationToSave:
          isPickingLocationToSave ?? this.isPickingLocationToSave,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Transport state notifier
class TransportNotifier extends StateNotifier<TransportState> {
  final Ref _ref;
  final TransportRepository _repository;

  /// Valid state transitions for the ride status state machine
  static const Map<RideStatus, Set<RideStatus>> _validTransitions = {
    RideStatus.idle: {
      RideStatus.selectingDestination,
      RideStatus.searchingDriver,
    },
    RideStatus.selectingDestination: {
      RideStatus.selectingVehicle,
      RideStatus.confirmingOrigin,
      RideStatus.idle,
    },
    RideStatus.confirmingOrigin: {
      RideStatus.selectingDestination,
      RideStatus.selectingVehicle,
    },
    RideStatus.selectingVehicle: {
      RideStatus.selectingPayment,
      RideStatus.selectingDestination,
    },
    RideStatus.selectingPayment: {
      RideStatus.searchingDriver,
      RideStatus.selectingVehicle,
      RideStatus.selectingDestination,
      RideStatus.idle,
    },
    RideStatus.searchingDriver: {
      RideStatus.driverAssigned,
      RideStatus.driverComing,
      RideStatus.cancelled,
      RideStatus.idle,
      RideStatus.selectingDestination,
    },
    RideStatus.driverAssigned: {
      RideStatus.driverComing,
      RideStatus.idle,
      RideStatus.selectingDestination,
    },
    RideStatus.driverComing: {
      RideStatus.driverArrived,
      RideStatus.cancelled,
      RideStatus.idle,
      RideStatus.selectingDestination,
    },
    RideStatus.driverArrived: {
      RideStatus.tripStarted,
      RideStatus.cancelled,
      RideStatus.idle,
      RideStatus.selectingDestination,
    },
    RideStatus.tripStarted: {RideStatus.inTransit},
    RideStatus.inTransit: {RideStatus.atStop, RideStatus.arrivedDestination},
    RideStatus.atStop: {RideStatus.inTransit},
    RideStatus.arrivedDestination: {RideStatus.rating, RideStatus.completed},
    RideStatus.rating: {RideStatus.completed},
    RideStatus.completed: {
      RideStatus.idle, // For reset
      RideStatus.selectingDestination,
      RideStatus.confirmingOrigin,
    },
    RideStatus.cancelled: {
      RideStatus.idle, // For reset
      RideStatus.selectingDestination,
      RideStatus.confirmingOrigin,
    },
  };

  TransportNotifier(this._ref, this._repository)
    : super(const TransportState()) {
    _rehydrate();
  }

  // ... existing code ...

  void setPickingLocationToSave(bool picking) {
    state = state.copyWith(isPickingLocationToSave: picking);
  }

  Future<void> _rehydrate() async {
    Ride? localRide;

    // Step 1: Load from local Hive storage (fast, works offline)
    try {
      final hive = _ref.read(hiveServiceProvider);
      await hive.openBox(HiveBoxes.transport);

      final rideJson = hive.getValue<String>(
        HiveBoxes.transport,
        _rideStorageKey,
      );
      if (rideJson != null) {
        final model = RideModel.fromJson(
          jsonDecode(rideJson) as Map<String, dynamic>,
        );
        localRide = model.toEntity();
        debugPrint(
          '[TransportProvider] Rehydrated ride from Hive: ${localRide.id}, status: ${localRide.status}',
        );
      }
    } catch (e) {
      debugPrint('[TransportProvider] Error loading from Hive: $e');
    }

    // Step 2: Fetch fresh state from backend API
    Ride? backendRide;
    try {
      backendRide = await _repository.getCurrentRide();
      if (backendRide != null) {
        debugPrint(
          '[TransportProvider] Fetched current ride from API: ${backendRide.id}, status: ${backendRide.status}',
        );
      } else {
        debugPrint('[TransportProvider] No active ride found on backend');
      }
    } catch (e) {
      debugPrint(
        '[TransportProvider] Error fetching current ride from API: $e',
      );
      // Continue with local ride if API fails
    }

    // Step 3: Merge local and backend state (backend takes precedence)
    Ride? restoredRide;

    if (backendRide != null) {
      // Backend has an active ride - use it, merging with local data for fields not in API response
      restoredRide = _mergeRides(localRide, backendRide);
      debugPrint(
        '[TransportProvider] Using backend ride (merged with local data)',
      );
    } else if (localRide != null && localRide.isActive) {
      // No backend ride but local ride was active - it was likely completed/cancelled while app was closed
      // Check if we should clear or show a notification
      if (localRide.status == RideStatus.searchingDriver) {
        // Ride was still searching - driver never found, reset
        debugPrint(
          '[TransportProvider] Local ride was searching, no backend record - clearing',
        );
        restoredRide = null;
      } else {
        // Ride had progress - mark as cancelled (user should be informed)
        debugPrint(
          '[TransportProvider] Local ride was active but no backend record - marking cancelled',
        );
        restoredRide = localRide.copyWith(status: RideStatus.cancelled);
      }
    } else if (localRide != null) {
      // Local ride exists but wasn't in an active state - preserve it
      restoredRide = localRide;
    }

    // Step 4: Apply restored state
    if (restoredRide != null) {
      state = state.copyWith(currentRide: restoredRide);

      // Step 5: Re-join WebSocket room if ride is active
      if (restoredRide.id != null && restoredRide.isActive) {
        _ref.read(transportWebSocketProvider).joinRideRoom(restoredRide.id!);
        debugPrint(
          '[TransportProvider] Re-joined WebSocket room for ride: ${restoredRide.id}',
        );
      }
    }
  }

  /// Merge local and backend ride data, with backend taking precedence
  Ride _mergeRides(Ride? local, Ride backend) {
    if (local == null) return backend;

    // Preserve local data that may not be in backend response
    // Backend takes precedence for: id, status, driver, estimatedFare, actualFare, timestamps
    // Local may have: selectedVehicleType, routePolyline, stops, etc.
    return backend.copyWith(
      // Preserve local route info if backend doesn't have it
      routePolyline: backend.routePolyline ?? local.routePolyline,
      distanceKm: backend.distanceKm ?? local.distanceKm,
      durationMinutes: backend.durationMinutes ?? local.durationMinutes,
      // Preserve vehicle type selection if backend doesn't have it
      selectedVehicleType:
          backend.selectedVehicleType ?? local.selectedVehicleType,
      // Preserve stops if backend doesn't have them
      stops: backend.stops.isNotEmpty ? backend.stops : local.stops,
      // Preserve origin/destination addresses if backend has coordinates but no address
      origin: backend.origin ?? local.origin,
      destination: backend.destination ?? local.destination,
      // Preserve promo/discount info
      appliedPromotion: backend.appliedPromotion ?? local.appliedPromotion,
      discount: backend.discount ?? local.discount,
      paymentMethodId: backend.paymentMethodId ?? local.paymentMethodId,
      paymentType: backend.paymentType ?? local.paymentType,
    );
  }

  Future<void> _persistState() async {
    try {
      final hive = _ref.read(hiveServiceProvider);
      if (state.currentRide == null) {
        await hive.deleteValue(HiveBoxes.transport, _rideStorageKey);
      } else {
        final model = RideModel.fromEntity(state.currentRide!);
        await hive.putValue(
          HiveBoxes.transport,
          _rideStorageKey,
          jsonEncode(model.toJson()),
        );
      }
    } catch (e) {
      // Silent error
    }
  }

  @override
  set state(TransportState value) {
    super.state = value;
    // Persist ride changes
    _persistState();
  }

  /// Track processed events for idempotency (event type + timestamp within 5 seconds)
  final Set<String> _processedEventKeys = {};

  /// Check if an event is a duplicate and should be ignored for idempotency
  bool _isDuplicateEvent(String eventType, String rideId) {
    final key = '$eventType:$rideId';
    if (_processedEventKeys.contains(key)) {
      debugPrint(
        '[TransportProvider] ⚠️ Duplicate event detected: $eventType for ride $rideId - ignoring',
      );
      return true;
    }
    // Add to processed set (will be cleaned up on state reset)
    _processedEventKeys.add(key);
    return false;
  }

  /// Check if an event is out of order relative to current state
  /// Returns true if the event appears to be out of sequence
  bool _isOutOfOrderEvent(
    String eventType,
    RideStatus currentStatus,
    RideStatus targetStatus,
  ) {
    // Define expected status ordering for terminal events
    final statusOrder = {
      RideStatus.searchingDriver: 0,
      RideStatus.driverAssigned: 1,
      RideStatus.driverComing: 2,
      RideStatus.driverArrived: 3,
      RideStatus.tripStarted: 4,
      RideStatus.inTransit: 5,
      RideStatus.atStop: 6, // Can go back to inTransit
      RideStatus.arrivedDestination: 7,
      RideStatus.rating: 8,
      RideStatus.completed: 9,
      RideStatus.cancelled: 10,
    };

    final currentOrder = statusOrder[currentStatus] ?? -1;
    final targetOrder = statusOrder[targetStatus] ?? -1;

    // Out of order if target is earlier in sequence (except for allowed transitions)
    // Allow same or later status, and special cases
    if (targetOrder < currentOrder && targetOrder != -1) {
      debugPrint(
        '[TransportProvider] ⚠️ Out-of-order event: $eventType (current: $currentStatus, target: $targetStatus)',
      );
      return true;
    }
    return false;
  }

  void handleRideEvent(RideEvent event) {
    try {
      // Only handle events for the current ride
      if (state.currentRide?.id != event.rideId) {
        debugPrint(
          '[TransportProvider] Event for different ride: ${event.rideId} (current: ${state.currentRide?.id})',
        );
        return;
      }

      final currentStatus = state.currentRide?.status ?? RideStatus.idle;

      switch (event) {
        case DriverAssignedEvent e:
          // Idempotency: ignore if driver already assigned
          if (state.currentRide?.driver != null) {
            if (_isDuplicateEvent('driver-assigned', event.rideId)) {
              return;
            }
          }
          // Check for out-of-order (shouldn't happen before searching)
          if (!_isAllowedStatus(currentStatus, [
            RideStatus.searchingDriver,
            RideStatus.driverAssigned,
            RideStatus.driverComing,
          ])) {
            debugPrint(
              '[TransportProvider] ⚠️ Driver assigned in unexpected state: $currentStatus - updating anyway',
            );
          }
          setDriver(e.driver);
          break;

        case DriverLocationEvent e:
          // Location updates are always allowed and non-idempotent (continuous updates)
          updateDriverLocation(e.location);
          break;

        case DriverArrivedEvent _:
          // Idempotency: ignore if already arrived
          if (currentStatus == RideStatus.driverArrived) {
            debugPrint(
              '[TransportProvider] Driver already arrived - ignoring duplicate event',
            );
            return;
          }
          // Check for out-of-order
          if (_isOutOfOrderEvent(
            'driver-arrived',
            currentStatus,
            RideStatus.driverArrived,
          )) {
            debugPrint(
              '[TransportProvider] ⚠️ Driver arrived event out of order - updating state anyway',
            );
          }
          updateStatus(RideStatus.driverArrived);
          break;

        case RideStartedEvent _:
          // Idempotency: ignore if already started
          if (currentStatus == RideStatus.tripStarted ||
              currentStatus == RideStatus.inTransit) {
            debugPrint(
              '[TransportProvider] Ride already started - ignoring duplicate event',
            );
            return;
          }
          // Check for out-of-order
          if (_isOutOfOrderEvent(
            'ride-started',
            currentStatus,
            RideStatus.tripStarted,
          )) {
            debugPrint(
              '[TransportProvider] ⚠️ Ride started event out of order - updating state anyway',
            );
          }
          updateStatus(RideStatus.tripStarted);
          break;

        case RideStatusUpdateEvent e:
          // Validate status update
          if (currentStatus == e.status) {
            debugPrint(
              '[TransportProvider] Already in status ${e.status} - ignoring duplicate',
            );
            return;
          }
          // Check for out-of-order
          if (_isOutOfOrderEvent('status-update', currentStatus, e.status)) {
            debugPrint(
              '[TransportProvider] ⚠️ Status update out of order: $currentStatus → ${e.status} - updating anyway',
            );
          }
          updateStatus(e.status);
          break;

        case RideCompletedEvent e:
          // Idempotency: ignore if already completed/arrived
          if (currentStatus == RideStatus.arrivedDestination ||
              currentStatus == RideStatus.rating ||
              currentStatus == RideStatus.completed) {
            debugPrint(
              '[TransportProvider] Ride already completed - ignoring duplicate event',
            );
            return;
          }
          if (state.currentRide == null) return;
          // Check for out-of-order
          if (_isOutOfOrderEvent(
            'ride-completed',
            currentStatus,
            RideStatus.arrivedDestination,
          )) {
            debugPrint(
              '[TransportProvider] ⚠️ Ride completed event out of order - updating state anyway',
            );
          }
          state = state.copyWith(
            currentRide: state.currentRide!.copyWith(
              status: RideStatus.arrivedDestination,
              actualFare: e.finalFare ?? state.currentRide!.actualFare,
            ),
          );
          break;

        case RideCancelledEvent _:
          // Idempotency: ignore if already cancelled
          if (currentStatus == RideStatus.cancelled) {
            debugPrint(
              '[TransportProvider] Ride already cancelled - ignoring duplicate event',
            );
            return;
          }
          updateStatus(RideStatus.cancelled);
          // Clear event tracking on cancellation
          _processedEventKeys.clear();
          break;

        case NoDriversAvailableEvent e:
          // Idempotency: ignore if already handled
          if (currentStatus == RideStatus.cancelled) {
            debugPrint(
              '[TransportProvider] Ride already cancelled - ignoring no-drivers event',
            );
            return;
          }
          if (state.currentRide == null) return;
          state = state.copyWith(
            currentRide: state.currentRide!.copyWith(
              status: RideStatus.cancelled,
            ),
            error:
                e.message ?? 'No hay conductores disponibles en este momento',
          );
          // Clear event tracking
          _processedEventKeys.clear();
          break;

        case StopArrivedEvent e:
          // Stop events can be idempotent - check if already at this stop
          if (state.currentRide?.currentStopIndex == e.stopIndex &&
              currentStatus == RideStatus.atStop) {
            debugPrint(
              '[TransportProvider] Already at stop ${e.stopIndex} - ignoring duplicate',
            );
            return;
          }
          _handleStopArrived(e.stopIndex);
          break;

        case StopDepartedEvent e:
          // Stop departed is idempotent - check if already departed
          final currentIndex = state.currentRide?.currentStopIndex;
          if (currentIndex != null && currentIndex > e.stopIndex) {
            debugPrint(
              '[TransportProvider] Already departed stop ${e.stopIndex} - ignoring duplicate',
            );
            return;
          }
          _handleStopDeparted(e.stopIndex);
          break;

        case SosAcknowledgedEvent _:
          // SOS acknowledgment is always allowed, non-idempotent (can be acknowledged multiple times)
          debugPrint(
            '[TransportProvider] SOS acknowledged for ride ${event.rideId}',
          );
          break;
      }
    } catch (e, stackTrace) {
      // Never crash the app from event handling
      debugPrint(
        '[TransportProvider] ❌ ERROR handling event ${event.runtimeType}: $e',
      );
      debugPrint('[TransportProvider] Stack trace: $stackTrace');
      // State remains unchanged on error - graceful degradation
    }
  }

  /// Helper to check if current status is in a list of allowed statuses
  bool _isAllowedStatus(RideStatus current, List<RideStatus> allowed) {
    return allowed.contains(current);
  }

  void _handleStopArrived(int stopIndex) {
    if (state.currentRide == null) return;

    final updatedStops = List<StopPoint>.from(state.currentRide!.stops);
    if (stopIndex < updatedStops.length) {
      updatedStops[stopIndex] = updatedStops[stopIndex].copyWith(
        isCompleted: false, // Maybe 'arrived' is not 'completed' yet
        arrivedAt: DateTime.now(),
      );
    }

    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        status: RideStatus.atStop,
        currentStopIndex: stopIndex,
        stops: updatedStops,
      ),
    );
  }

  void _handleStopDeparted(int stopIndex) {
    if (state.currentRide == null) return;

    final updatedStops = List<StopPoint>.from(state.currentRide!.stops);
    if (stopIndex < updatedStops.length) {
      updatedStops[stopIndex] = updatedStops[stopIndex].copyWith(
        isCompleted: true,
      );
    }

    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        status: RideStatus.inTransit,
        currentStopIndex: stopIndex + 1,
        stops: updatedStops,
      ),
    );
  }

  // === Ride Management ===

  /// Start a new ride flow
  void startNewRide() {
    state = state.copyWith(
      currentRide: const Ride(status: RideStatus.selectingDestination),
      clearError: true,
    );
  }

  /// Validate if a state transition is allowed
  bool _isValidTransition(RideStatus from, RideStatus to) {
    // Same status is always valid (idempotent)
    if (from == to) return true;

    final allowedTargets = _validTransitions[from];
    if (allowedTargets == null) {
      debugPrint(
        '[TransportProvider] WARNING: No transitions defined for status: $from',
      );
      return false;
    }

    return allowedTargets.contains(to);
  }

  /// Update ride status with validation
  void updateStatus(RideStatus newStatus) {
    if (state.currentRide == null) return;

    final currentStatus = state.currentRide!.status;

    // Validate transition
    if (!_isValidTransition(currentStatus, newStatus)) {
      debugPrint(
        '[TransportProvider] ⚠️ INVALID TRANSITION BLOCKED: $currentStatus → $newStatus',
      );
      debugPrint(
        '[TransportProvider] Allowed transitions from $currentStatus: ${_validTransitions[currentStatus]}',
      );
      return; // Block invalid transition, don't change state
    }

    // Log valid transition
    debugPrint(
      '[TransportProvider] ✓ Status transition: $currentStatus → $newStatus',
    );

    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(status: newStatus),
    );
  }

  /// Set origin location
  void setOrigin(Location origin) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(origin: origin),
    );
  }

  /// Set destination location
  void setDestination(Location destination) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(destination: destination),
    );
  }

  /// Set ride stops
  void setStops(List<StopPoint> stops) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(stops: stops),
    );
  }

  /// Set only intermediate stops (preserving pickup and destination)
  void setIntermediateStops(List<StopPoint> intermediateStops) {
    if (state.currentRide == null) return;

    // Create the full stops list: pickup + intermediates
    final pickup = state.currentRide!.origin != null
        ? StopPoint(
            order: 0,
            location: state.currentRide!.origin!,
            address: state.currentRide!.origin!.address ?? '',
            type: StopType.pickup,
          )
        : null;

    final allStops = <StopPoint>[];
    if (pickup != null) allStops.add(pickup);

    // Add intermediate stops with proper ordering
    for (int i = 0; i < intermediateStops.length; i++) {
      allStops.add(intermediateStops[i].copyWith(order: i + 1));
    }

    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(stops: allStops),
    );
  }

  /// Use current GPS location as origin
  void useCurrentLocationAsOrigin() {
    // This will be populated by the location provider
    // For now, just clear the custom origin
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        clearOrigin: true, // Will be replaced by GPS location
      ),
    );
  }

  /// Clear destination
  void clearDestination() {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(clearDestination: true),
    );
  }

  /// Clear route and destination (used when going back to select destination)
  void clearRouteAndDestination() {
    if (state.currentRide == null) return;
    debugPrint('TransportFlow: Clearing route and destination');

    final currentRide = state.currentRide!;
    // Create a new Ride with cleared route and destination
    // We need to explicitly set null values, so we create a new Ride instance
    final clearedRide = Ride(
      id: currentRide.id,
      status: RideStatus.selectingDestination,
      origin: currentRide.origin,
      destination: null, // Explicitly clear
      stops: currentRide.stops,
      currentStopIndex: currentRide.currentStopIndex,
      selectedVehicleType: currentRide.selectedVehicleType,
      driver: currentRide.driver,
      driverLocation: currentRide.driverLocation,
      estimatedFare: null, // Explicitly clear
      actualFare: currentRide.actualFare,
      appliedPromotion: currentRide.appliedPromotion,
      discount: currentRide.discount,
      paymentMethodId: currentRide.paymentMethodId,
      paymentType: currentRide.paymentType,
      scheduledFor: currentRide.scheduledFor,
      isScheduled: currentRide.isScheduled,
      distanceKm: null, // Explicitly clear
      durationMinutes: null, // Explicitly clear
      routePolyline: null, // Explicitly clear
      createdAt: currentRide.createdAt,
      startedAt: currentRide.startedAt,
      completedAt: currentRide.completedAt,
      rating: currentRide.rating,
      ratingComment: currentRide.ratingComment,
    );

    state = state.copyWith(currentRide: clearedRide);
    debugPrint(
      'TransportFlow: Route and destination cleared. routePolyline: ${state.currentRide?.routePolyline}, destination: ${state.currentRide?.destination}',
    );
  }

  /// Set selected vehicle type and calculate estimated fare
  /// Similar to yavoyapp's calculateTierFare - calculates fare based on distance
  void setVehicleType(VehicleType vehicleType) {
    if (state.currentRide == null) return;

    // Calculate estimated fare based on route distance (like yavoyapp)
    double? estimatedFare;
    final distanceKm = state.currentRide!.distanceKm;
    final durationMinutes = state.currentRide!.durationMinutes;

    if (distanceKm != null && durationMinutes != null) {
      // Use VehicleType's calculateFare method
      estimatedFare = vehicleType.calculateFare(distanceKm, durationMinutes);
    } else if (distanceKm != null) {
      // Fallback: calculate using only distance (like yavoyapp's calculateTierFare)
      estimatedFare =
          vehicleType.basePrice + (distanceKm * vehicleType.pricePerKm);
      // Ensure minimum fare
      if (estimatedFare < vehicleType.basePrice) {
        estimatedFare = vehicleType.basePrice;
      }
    }

    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        selectedVehicleType: vehicleType,
        estimatedFare: estimatedFare,
      ),
    );
  }

  /// Set estimated fare
  void setEstimatedFare(double fare) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(estimatedFare: fare),
    );
  }

  /// Apply promotion
  void applyPromotion(Promotion promo, double discount) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        appliedPromotion: promo,
        discount: discount,
      ),
    );
  }

  /// Set payment method
  void setPaymentMethod(String methodId, String type) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        paymentMethodId: methodId,
        paymentType: type,
      ),
    );
  }

  /// Set driver info (from WebSocket)
  void setDriver(Driver driver) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(
        driver: driver,
        status: RideStatus.driverAssigned,
      ),
    );
  }

  /// Update driver location (from WebSocket)
  void updateDriverLocation(Location location) {
    if (state.currentRide == null) return;
    state = state.copyWith(
      currentRide: state.currentRide!.copyWith(driverLocation: location),
    );
  }

  // === Loading States ===

  void setLoadingVehicleTypes(bool loading) {
    state = state.copyWith(isLoadingVehicleTypes: loading);
  }

  void setLoadingRoute(bool loading) {
    state = state.copyWith(isLoadingRoute: loading);
  }

  void setSearchingDriver(bool loading) {
    state = state.copyWith(isSearchingDriver: loading);
  }

  // === Data Updates ===

  void setVehicleTypes(List<VehicleType> types) {
    state = state.copyWith(vehicleTypes: types, isLoadingVehicleTypes: false);
  }

  void setSavedAddresses(List<SavedAddress> addresses) {
    state = state.copyWith(savedAddresses: addresses);
  }

  void setSearchResults(List<PlaceResult> results) {
    state = state.copyWith(searchResults: results);
  }

  void setNearbyDrivers(List<Location> drivers) {
    state = state.copyWith(nearbyDrivers: drivers);
  }

  void setSelectedVehicleCategory(String category) {
    state = state.copyWith(selectedVehicleCategory: category);
  }

  // === Error Handling ===

  void setError(String error) {
    state = state.copyWith(error: error);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  // === Flow Control ===

  void cancelRide() {
    state = state.copyWith(
      currentRide: state.currentRide?.copyWith(status: RideStatus.cancelled),
    );
  }

  void completeRide() {
    state = state.copyWith(
      currentRide: state.currentRide?.copyWith(status: RideStatus.completed),
    );
  }

  void reset() {
    _processedEventKeys.clear(); // Clear idempotency tracking
    state = const TransportState();
  }

  // === API Operations ===

  Future<void> loadVehicleTypes() async {
    debugPrint('[TransportProvider] Loading vehicle types...');
    state = state.copyWith(isLoadingVehicleTypes: true, clearError: true);
    try {
      final types = await _repository.getVehicleTypes();
      debugPrint('[TransportProvider] Loaded ${types.length} vehicle types');
      if (types.isEmpty) {
        debugPrint(
          '[TransportProvider] WARNING: No vehicle types returned from backend',
        );
      } else {
        debugPrint(
          '[TransportProvider] Vehicle types: ${types.map((v) => '${v.name} (${v.category})').join(', ')}',
        );
      }
      state = state.copyWith(vehicleTypes: types, isLoadingVehicleTypes: false);

      // Precache images in background to prevent loading indicators
      _precacheVehicleImages(types);
    } catch (e) {
      debugPrint('[TransportProvider] ERROR loading vehicle types: $e');
      state = state.copyWith(isLoadingVehicleTypes: false, error: e.toString());
    }
  }

  /// Precache vehicle tier images in background
  /// This prevents showing loaders when the user navigates to the select vehicle step
  void _precacheVehicleImages(List<VehicleType> vehicleTypes) {
    // Use a microtask to avoid blocking the UI
    Future.microtask(() async {
      final imageUrls = vehicleTypes
          .where((v) => v.iconUrl != null && v.iconUrl!.isNotEmpty)
          .map((v) => v.iconUrl!)
          .toSet(); // Remove duplicates

      if (imageUrls.isEmpty) {
        debugPrint('[TransportProvider] No images to precache');
        return;
      }

      debugPrint(
        '[TransportProvider] Precaching ${imageUrls.length} vehicle images...',
      );

      try {
        // Use DefaultCacheManager to precache images
        // This will download and cache images in the background
        final cacheManager = DefaultCacheManager();

        for (final url in imageUrls) {
          try {
            // Precache using cache manager - this downloads and caches the image
            // The image will be available immediately when CachedNetworkImage tries to load it
            await cacheManager.getSingleFile(url);
            debugPrint('[TransportProvider] Precached image: $url');
          } catch (e) {
            debugPrint('[TransportProvider] Failed to precache image $url: $e');
            // Continue with other images
          }
        }
        debugPrint('[TransportProvider] Finished precaching vehicle images');
      } catch (e) {
        debugPrint('[TransportProvider] Error during image precaching: $e');
      }
    });
  }
  // === Saved Addresses (Hybrid: Local Hive + Backend Sync) ===
  // Strategy:
  // 1. Load: Read from Hive first (fast), then sync with backend in background
  // 2. Save/Update/Delete: Update Hive immediately, sync to backend in background
  // 3. New device/login: Backend data is fetched and merged into Hive

  static const String _savedAddressesKey = 'addresses_list';

  Future<void> loadSavedAddresses() async {
    state = state.copyWith(
      isLoadingSavedAddresses: true,
      clearSavedAddressesError: true,
    );

    try {
      // Step 1: Load from Hive first (fast, works offline)
      final localAddresses = await _loadAddressesFromHive();

      if (localAddresses.isNotEmpty) {
        // Show local data immediately
        state = state.copyWith(
          savedAddresses: localAddresses,
          isLoadingSavedAddresses: false,
        );

        // Step 2: Sync with backend in background (non-blocking)
        _syncAddressesFromBackend();
      } else {
        // No local data - this might be a new device or first login
        // Try to load from backend first
        state = state.copyWith(isLoadingSavedAddresses: true);
        await _fetchAndMergeFromBackend();
      }
    } catch (e) {
      debugPrint('[TransportProvider] Error loading saved addresses: $e');
      state = state.copyWith(
        isLoadingSavedAddresses: false,
        savedAddresses: [],
      );
    }
  }

  /// Load addresses from local Hive storage
  Future<List<SavedAddress>> _loadAddressesFromHive() async {
    try {
      final hive = _ref.read(hiveServiceProvider);
      await hive.openBox<String>(HiveBoxes.savedAddresses);

      final addressesJson = hive.getValue<String>(
        HiveBoxes.savedAddresses,
        _savedAddressesKey,
      );

      if (addressesJson != null) {
        final List<dynamic> decoded =
            jsonDecode(addressesJson) as List<dynamic>;
        return decoded
            .map((json) => _parseAddressFromJson(json as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('[TransportProvider] Error loading from Hive: $e');
    }
    return [];
  }

  /// Parse a SavedAddress from JSON map
  SavedAddress _parseAddressFromJson(Map<String, dynamic> j) {
    return SavedAddress(
      id: j['id'] as String,
      name: j['name'] as String,
      address: j['address'] as String,
      location: Location(
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
      ),
      type: SavedAddressType.values.firstWhere(
        (t) => t.name == j['type'],
        orElse: () => SavedAddressType.other,
      ),
    );
  }

  /// Sync with backend in background (fire and forget)
  Future<void> _syncAddressesFromBackend() async {
    try {
      final backendAddresses = await _repository.getSavedAddresses();

      if (backendAddresses.isNotEmpty) {
        // Merge: Backend addresses take priority for same IDs
        final localAddresses = state.savedAddresses;
        final mergedMap = <String, SavedAddress>{};

        // Add local addresses first
        for (final addr in localAddresses) {
          mergedMap[addr.id] = addr;
        }

        // Override/add with backend addresses
        for (final addr in backendAddresses) {
          mergedMap[addr.id] = addr;
        }

        final mergedList = mergedMap.values.toList();

        // Update state and persist to Hive
        state = state.copyWith(savedAddresses: mergedList);
        await _persistSavedAddresses();

        debugPrint(
          '[TransportProvider] Synced ${backendAddresses.length} addresses from backend',
        );
      }
    } catch (e) {
      // Silent fail - user already has local data
      debugPrint(
        '[TransportProvider] Background sync failed (using local data): $e',
      );
    }
  }

  /// Fetch from backend and merge into Hive (for new device/login)
  Future<void> _fetchAndMergeFromBackend() async {
    try {
      final backendAddresses = await _repository.getSavedAddresses();

      state = state.copyWith(
        savedAddresses: backendAddresses,
        isLoadingSavedAddresses: false,
      );

      // Persist to Hive for future fast loads
      await _persistSavedAddresses();

      debugPrint(
        '[TransportProvider] Fetched ${backendAddresses.length} addresses from backend (new device)',
      );
    } catch (e) {
      debugPrint('[TransportProvider] Failed to fetch from backend: $e');
      state = state.copyWith(
        savedAddresses: [],
        isLoadingSavedAddresses: false,
      );
    }
  }

  /// Persist addresses to local Hive storage
  Future<void> _persistSavedAddresses() async {
    try {
      final hive = _ref.read(hiveServiceProvider);
      await hive.openBox<String>(HiveBoxes.savedAddresses);

      final addressesList = state.savedAddresses
          .map(
            (a) => {
              'id': a.id,
              'name': a.name,
              'address': a.address,
              'latitude': a.location.latitude,
              'longitude': a.location.longitude,
              'type': a.type.name,
            },
          )
          .toList();

      await hive.putValue<String>(
        HiveBoxes.savedAddresses,
        _savedAddressesKey,
        jsonEncode(addressesList),
      );
    } catch (e) {
      debugPrint('[TransportProvider] Error persisting to Hive: $e');
    }
  }

  /// Sync a single address to backend in background
  Future<void> _syncAddressToBackend(
    SavedAddress address, {
    bool isNew = true,
  }) async {
    try {
      if (isNew) {
        await _repository.saveAddress(address);
      } else {
        await _repository.updateSavedAddress(address);
      }
      debugPrint(
        '[TransportProvider] Address synced to backend: ${address.name}',
      );
    } catch (e) {
      // Silent fail - data is safe in Hive
      debugPrint(
        '[TransportProvider] Backend sync failed (data safe locally): $e',
      );
    }
  }

  /// Delete address from backend in background
  Future<void> _deleteAddressFromBackend(String id) async {
    try {
      await _repository.deleteSavedAddress(id);
      debugPrint('[TransportProvider] Address deleted from backend: $id');
    } catch (e) {
      // Silent fail - already deleted locally
      debugPrint('[TransportProvider] Backend delete failed: $e');
    }
  }

  Future<bool> saveAddress(SavedAddress address) async {
    try {
      // Generate a unique ID for new address
      final newAddress = SavedAddress(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: address.name,
        address: address.address,
        location: address.location,
        type: address.type,
      );

      // Step 1: Update local state immediately
      state = state.copyWith(
        savedAddresses: [...state.savedAddresses, newAddress],
      );

      // Step 2: Persist to Hive (fast, reliable)
      await _persistSavedAddresses();

      // Step 3: Sync to backend in background (fire and forget)
      _syncAddressToBackend(newAddress, isNew: true);

      return true;
    } catch (e) {
      debugPrint('[TransportProvider] Error saving address: $e');
      state = state.copyWith(error: 'Error al guardar dirección');
      return false;
    }
  }

  Future<bool> updateSavedAddress(SavedAddress address) async {
    try {
      // Step 1: Update local state immediately
      final updatedList = state.savedAddresses.map((a) {
        return a.id == address.id ? address : a;
      }).toList();
      state = state.copyWith(savedAddresses: updatedList);

      // Step 2: Persist to Hive
      await _persistSavedAddresses();

      // Step 3: Sync to backend in background
      _syncAddressToBackend(address, isNew: false);

      return true;
    } catch (e) {
      debugPrint('[TransportProvider] Error updating address: $e');
      state = state.copyWith(error: 'Error al actualizar dirección');
      return false;
    }
  }

  Future<bool> deleteSavedAddress(String id) async {
    // Optimistic update
    final previousAddresses = state.savedAddresses;
    state = state.copyWith(
      savedAddresses: state.savedAddresses.where((a) => a.id != id).toList(),
    );

    try {
      // Step 1: Persist to Hive
      await _persistSavedAddresses();

      // Step 2: Delete from backend in background
      _deleteAddressFromBackend(id);

      return true;
    } catch (e) {
      // Revert on error
      state = state.copyWith(
        savedAddresses: previousAddresses,
        error: 'Error al eliminar dirección',
      );
      return false;
    }
  }

  /// Clear local saved addresses cache (call on logout)
  Future<void> clearSavedAddressesCache() async {
    try {
      final hive = _ref.read(hiveServiceProvider);
      await hive.openBox<String>(HiveBoxes.savedAddresses);
      await hive.deleteValue(HiveBoxes.savedAddresses, _savedAddressesKey);
      state = state.copyWith(savedAddresses: []);
      debugPrint('[TransportProvider] Saved addresses cache cleared');
    } catch (e) {
      debugPrint('[TransportProvider] Error clearing cache: $e');
    }
  }

  Future<void> searchPlaces(String query, {Location? near}) async {
    if (query.isEmpty) {
      state = state.copyWith(searchResults: []);
      return;
    }
    state = state.copyWith(isLoadingPlaces: true);
    try {
      final results = await _repository.searchPlaces(query, near);
      state = state.copyWith(searchResults: results, isLoadingPlaces: false);
    } catch (e) {
      state = state.copyWith(isLoadingPlaces: false);
    }
  }

  Future<void> calculateRoute() async {
    final currentRide = state.currentRide;
    debugPrint(
      'TransportFlow: calculateRoute called. CurrentRide: ${currentRide != null}',
    );

    // If origin is null, try to use current location
    Ride? workingRide = currentRide;
    if (workingRide != null && workingRide.origin == null) {
      debugPrint(
        'TransportFlow: Origin is null, attempting to use current location...',
      );
      final userLocation = _ref.read(locationProvider).currentLocation;
      if (userLocation != null) {
        workingRide = workingRide.copyWith(origin: userLocation);
        debugPrint(
          'TransportFlow: Using user current location as origin: ${userLocation.latitude}, ${userLocation.longitude}',
        );
      }
    }

    if (workingRide?.origin == null || workingRide?.destination == null) {
      debugPrint(
        'TransportFlow: Missing origin or destination. Origin: ${workingRide?.origin}, Destination: ${workingRide?.destination}',
      );
      return;
    }

    debugPrint('TransportFlow: Starting route calculation...');
    state = state.copyWith(
      isLoadingRoute: true,
      clearError: true,
      currentRide: workingRide,
    );
    try {
      // Small delay to ensure the loading overlay is visible and feels "premium"
      await Future.delayed(const Duration(milliseconds: 600));

      final route = await _repository.getRouteWithStops([
        workingRide!.origin!,
        ...workingRide.stops.map((s) => s.location),
        workingRide.destination!,
      ]);

      debugPrint(
        'TransportFlow: Route calculated successfully. Distance: ${route.distanceKm} km',
      );

      // Note: estimatedFare will be calculated when vehicle type is selected
      // (similar to yavoyapp which calculates fare based on selected tier)
      state = state.copyWith(
        isLoadingRoute: false,
        currentRide: workingRide.copyWith(
          status: RideStatus.selectingVehicle, // Auto-advance status
          estimatedFare: 0.0, // Will be calculated when vehicle is selected
          distanceKm: route.distanceKm,
          durationMinutes: route.durationMinutes,
          routePolyline: route.polyline,
        ),
      );
      debugPrint('TransportFlow: Status updated to selectingVehicle');
    } catch (e) {
      debugPrint('TransportFlow: Error calculating route: $e');
      // Ensure loading state is cleared and error is set
      // Don't change ride status - keep it at confirmingOrigin so user can retry
      state = state.copyWith(isLoadingRoute: false, error: e.toString());
      // Re-throw to allow caller to handle the error
      rethrow;
    }
  }

  Future<void> createRide() async {
    final ride = state.currentRide;
    if (ride == null ||
        ride.selectedVehicleType == null ||
        ride.paymentMethodId == null)
      return;

    state = state.copyWith(isCreatingRide: true, clearError: true);
    try {
      final request = CreateRideRequest(
        origin: ride.origin!,
        destination: ride.destination!,
        stops: ride.stops,
        tierId: ride.selectedVehicleType!.tierId,
        requestedVehicleTypeId: ride.selectedVehicleType!.vehicleTypeId,
        paymentMethodId: ride.paymentMethodId!,
        promoCode: ride.appliedPromotion?.code,
      );

      final createdRide = await _repository.createRide(request);
      final mergedRide = ride.copyWith(
        id: createdRide.id,
        status: createdRide.status,
        estimatedFare: createdRide.estimatedFare ?? ride.estimatedFare,
        paymentMethodId: createdRide.paymentMethodId ?? ride.paymentMethodId,
        paymentType: createdRide.paymentType ?? ride.paymentType,
        createdAt: createdRide.createdAt ?? ride.createdAt,
      );
      state = state.copyWith(isCreatingRide: false, currentRide: mergedRide);

      // Notify WebSocket handler to join room
      final rideId = mergedRide.id;
      if (rideId != null) {
        _ref.read(transportWebSocketProvider).joinRideRoom(rideId);
      }
    } catch (e) {
      state = state.copyWith(isCreatingRide: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> loadPaymentMethods() async {
    state = state.copyWith(isLoadingPaymentMethods: true, clearError: true);
    try {
      final methods = await _repository.getPaymentMethods();
      state = state.copyWith(
        isLoadingPaymentMethods: false,
        paymentMethods: methods,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingPaymentMethods: false,
        error: e.toString(),
      );
    }
  }

  Future<void> cancelCurrentRide({String? reason}) async {
    final ride = state.currentRide;
    final rideId = ride?.id;
    if (rideId == null) return;

    try {
      await _repository.cancelRide(rideId, reason: reason);
      state = state.copyWith(
        currentRide: ride!.copyWith(status: RideStatus.cancelled),
      );
      _ref.read(transportWebSocketProvider).leaveRideRoom(rideId);
    } catch (e) {
      // Handle redundant cancellation case (already cancelled on backend)
      final errorMsg = e.toString();
      if (errorMsg.contains('Este viaje no puede ser cancelado') ||
          errorMsg.contains('400')) {
        debugPrint(
          '[TransportProvider] Ride already cancelled or terminal on backend. Syncing local state.',
        );
        state = state.copyWith(
          currentRide: ride!.copyWith(status: RideStatus.cancelled),
        );
        _ref.read(transportWebSocketProvider).leaveRideRoom(rideId);
        return;
      }

      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  Future<void> validatePromo(String code) async {
    final ride = state.currentRide;
    if (ride == null || code.isEmpty) return;

    state = state.copyWith(isValidatingPromo: true, clearError: true);
    try {
      final promo = await _repository.validatePromoCode(
        code,
        ride.estimatedFare ?? 0,
      );
      if (promo != null) {
        double discount = 0;
        if (promo.type == PromotionType.percentage) {
          discount = (ride.estimatedFare ?? 0) * (promo.value / 100);
          if (promo.maxDiscount != null && discount > promo.maxDiscount!) {
            discount = promo.maxDiscount!;
          }
        } else {
          discount = promo.value;
        }

        applyPromotion(promo, discount);
      } else {
        state = state.copyWith(error: 'Código promocional inválido');
      }
      state = state.copyWith(isValidatingPromo: false);
    } catch (e) {
      state = state.copyWith(isValidatingPromo: false, error: e.toString());
    }
  }

  Future<void> submitCurrentRating(int rating, String? comment) async {
    final ride = state.currentRide;
    final rideId = ride?.id;
    if (rideId == null) return;

    try {
      await _repository.submitRating(rideId, rating, comment);
      state = state.copyWith(
        currentRide: ride!.copyWith(
          status: RideStatus.completed,
          rating: rating,
          ratingComment: comment,
        ),
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }
}

/// Provider for transport state
final transportProvider =
    StateNotifierProvider<TransportNotifier, TransportState>((ref) {
      final repository = ref.watch(transportRepositoryProvider);
      final notifier = TransportNotifier(ref, repository);

      // Update state when events arrive
      ref.listen(rideEventsProvider, (previous, next) {
        next.whenData(notifier.handleRideEvent);
      });

      return notifier;
    });
