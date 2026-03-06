/// Transport repository implementation.
library;

import 'package:dio/dio.dart';

import '../../../../core/config/api_config.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/transport_repository.dart';
import '../models/models.dart';
import '../services/google_directions_service.dart';

/// Implementation of the transport repository using Dio
class TransportRepositoryImpl implements TransportRepository {
  final Dio _dio;
  final GoogleDirectionsService _googleDirectionsService;

  TransportRepositoryImpl({
    required Dio dio,
    @Deprecated('Use TransportEndpoints instead') String? baseUrl,
  }) : _dio = dio,
       _googleDirectionsService = GoogleDirectionsService(dio: dio);

  dynamic _unwrapData(dynamic responseData) {
    if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
      return responseData['data'];
    }
    return responseData;
  }

  RideStatus _mapBackendStatus(dynamic rawStatus) {
    final status = (rawStatus ?? '').toString().toUpperCase();
    switch (status) {
      case 'PENDING':
        return RideStatus.searchingDriver;
      case 'DRIVER_CONFIRMED':
      case 'ACCEPTED':
        return RideStatus.driverComing;
      case 'ARRIVED':
        return RideStatus.driverArrived;
      case 'IN_PROGRESS':
        return RideStatus.inTransit;
      case 'COMPLETED':
        return RideStatus.arrivedDestination;
      case 'CANCELLED':
        return RideStatus.cancelled;
      case 'SCHEDULED':
        // Scheduled rides haven't started yet - they're waiting for their time
        return RideStatus.idle;
      default:
        return RideStatus.idle;
    }
  }

  @override
  Future<List<VehicleType>> getVehicleTypes() async {
    try {
      final response = await _dio.get(TransportEndpoints.vehicleTypes);
      final unwrapped = _unwrapData(response.data);
      if (unwrapped is! List) {
        throw Exception('Unexpected response format: ${response.data.runtimeType}');
      }
      final data = unwrapped;
      
      // Flatten the list: each VehicleTypeModel can produce multiple VehicleType entities
      // (one per tier)
      final allVehicleTypes = <VehicleType>[];
      for (final json in data) {
        final model = VehicleTypeModel.fromJson(json as Map<String, dynamic>);
        allVehicleTypes.addAll(model.toEntities());
      }
      
      return allVehicleTypes;
    } catch (e) {
      throw Exception('Failed to get vehicle types: $e');
    }
  }

  @override
  Future<RouteInfo> getRouteInfo(Location origin, Location destination) async {
    try {
      final response = await _dio.post(
        TransportEndpoints.route,
        data: {
          'origin': {
            'latitude': origin.latitude,
            'longitude': origin.longitude,
          },
          'destination': {
            'latitude': destination.latitude,
            'longitude': destination.longitude,
          },
        },
      );

      final data = response.data as Map<String, dynamic>;
      final polylinePoints = (data['polyline'] as List<dynamic>?)
              ?.map((p) => Location(
                    latitude: (p['lat'] as num).toDouble(),
                    longitude: (p['lng'] as num).toDouble(),
                  ))
              .toList() ??
          [];

      return RouteInfo(
        distanceKm: (data['distanceKm'] as num).toDouble(),
        durationMinutes: (data['durationMinutes'] as num).toInt(),
        polyline: polylinePoints,
      );
    } catch (e) {
      throw Exception('Failed to get route info: $e');
    }
  }

  @override
  Future<RouteInfo> getRouteWithStops(List<Location> stops) async {
    // Use Google Directions API directly (like yavoyapp does)
    // This avoids dependency on backend endpoint that may not exist or be unreliable
    try {
      return await _googleDirectionsService.calculateRouteWithStops(stops);
    } catch (e) {
      throw Exception('Failed to get route with stops: $e');
    }
  }


  @override
  Future<Promotion?> validatePromoCode(String code, double fareAmount) async {
    try {
      final response = await _dio.post(
        TransportEndpoints.validatePromo,
        data: {
          'code': code,
          'fareAmount': fareAmount,
        },
      );

      if (response.data == null) return null;

      final data = response.data as Map<String, dynamic>;
      return PromotionModel.fromJson(data).toEntity();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null; // Code not found
      }
      throw Exception('Failed to validate promo code: $e');
    }
  }

  @override
  Future<Ride> createRide(CreateRideRequest request) async {
    try {
      final response = await _dio.post(
        TransportEndpoints.createRide,
        data: {
          'originAddress': request.origin.address ?? '',
          'originLatitude': request.origin.latitude,
          'originLongitude': request.origin.longitude,
          'destinationAddress': request.destination.address ?? '',
          'destinationLatitude': request.destination.latitude,
          'destinationLongitude': request.destination.longitude,
          'tierId': request.tierId,
          'requestedVehicleTypeId': request.requestedVehicleTypeId,
          'paymentMethod': request.paymentMethodId,
          if (request.promoCode != null) 'promoCode': request.promoCode,
        },
      );

      final unwrapped = _unwrapData(response.data);
      if (unwrapped is! Map<String, dynamic>) {
        throw Exception('Unexpected createRide response format');
      }

      final rideId = unwrapped['rideId'];
      final farePrice = (unwrapped['farePrice'] as num?)?.toDouble();
      final createdAtRaw = unwrapped['createdAt'] as String?;

      return Ride(
        id: rideId != null ? rideId.toString() : null,
        status: _mapBackendStatus(unwrapped['status']),
        origin: request.origin,
        destination: request.destination,
        stops: request.stops,
        estimatedFare: farePrice,
        paymentMethodId: request.paymentMethodId,
        paymentType: request.paymentMethodId,
        createdAt: createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null,
      );
    } catch (e) {
      throw Exception('Failed to create ride: $e');
    }
  }

  @override
  Future<Ride> createScheduledRide(CreateRideRequest request) async {
    try {
      final response = await _dio.post(
        TransportEndpoints.scheduledRides,
        data: {
          'origin': {
            'latitude': request.origin.latitude,
            'longitude': request.origin.longitude,
          },
          'destination': {
            'latitude': request.destination.latitude,
            'longitude': request.destination.longitude,
          },
          'stops': request.stops
              .map((s) => {
                    'order': s.order,
                    'location': {
                      'latitude': s.location.latitude,
                      'longitude': s.location.longitude,
                    },
                    'address': s.address,
                    'type': s.type.name,
                  })
              .toList(),
          'tierId': request.tierId,
          'requestedVehicleTypeId': request.requestedVehicleTypeId,
          'paymentMethod': request.paymentMethodId,
          if (request.promoCode != null) 'promoCode': request.promoCode,
          'scheduledFor': request.scheduledFor?.toIso8601String(),
        },
      );

      final data = response.data as Map<String, dynamic>;
      return RideModel.fromJson(data).toEntity();
    } catch (e) {
      throw Exception('Failed to create scheduled ride: $e');
    }
  }

  @override
  Future<void> cancelRide(String rideId, {String? reason}) async {
    try {
      await _dio.post(
        TransportEndpoints.cancelRide(rideId),
        data: {
          if (reason != null) 'reason': reason,
        },
      );
    } catch (e) {
      throw Exception('Failed to cancel ride: $e');
    }
  }

  @override
  Future<Ride?> getCurrentRide() async {
    try {
      final response = await _dio.get(TransportEndpoints.currentRide);
      final unwrapped = _unwrapData(response.data);

      if (unwrapped == null) return null;
      if (unwrapped is! Map<String, dynamic>) {
        throw Exception('Unexpected getCurrentRide response format');
      }

      final originRaw = unwrapped['origin'] as Map<String, dynamic>?;
      final destinationRaw = unwrapped['destination'] as Map<String, dynamic>?;
      final driverRaw = unwrapped['driver'] as Map<String, dynamic>?;

      return Ride(
        id: unwrapped['rideId']?.toString(),
        status: _mapBackendStatus(unwrapped['status']),
        origin: originRaw != null
            ? Location(
                latitude: (originRaw['lat'] as num).toDouble(),
                longitude: (originRaw['lng'] as num).toDouble(),
                address: unwrapped['originAddress'] as String?,
              )
            : null,
        destination: destinationRaw != null
            ? Location(
                latitude: (destinationRaw['lat'] as num).toDouble(),
                longitude: (destinationRaw['lng'] as num).toDouble(),
                address: unwrapped['destinationAddress'] as String?,
              )
            : null,
        driver: driverRaw != null
            ? Driver(
                id: (driverRaw['id'] ?? '').toString(),
                firstName: (driverRaw['firstName'] ?? '').toString(),
                lastName: (driverRaw['lastName'] ?? '').toString(),
                phone: (driverRaw['phone'] ?? '').toString(),
                photoUrl: driverRaw['photoUrl'] as String?,
                rating: (driverRaw['rating'] as num?)?.toDouble() ?? 0.0,
                vehicleModel: (driverRaw['vehicle']?['model'] ?? '').toString(),
                plateNumber: (driverRaw['vehicle']?['licensePlate'] ?? '').toString(),
                vehicleColor: (driverRaw['vehicle']?['color'] ?? '').toString(),
              )
            : null,
        estimatedFare: (unwrapped['farePrice'] as num?)?.toDouble(),
        paymentType: unwrapped['paymentStatus']?.toString(),
        createdAt: unwrapped['createdAt'] != null
            ? DateTime.tryParse(unwrapped['createdAt'].toString())
            : null,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null; // No active ride
      }
      throw Exception('Failed to get current ride: $e');
    }
  }

  @override
  Future<void> submitRating(String rideId, int rating, String? comment) async {
    try {
      await _dio.post(
        TransportEndpoints.rating(rideId),
        data: {
          'rating': rating,
          if (comment != null) 'comment': comment,
        },
      );
    } on DioException catch (e) {
      // Backend rating endpoint is not finalized yet for customer rides.
      // Don't block client flow for now.
      if (e.response?.statusCode == 404 || e.response?.statusCode == 405) {
        return;
      }
      throw Exception('Failed to submit rating: $e');
    } catch (e) {
      throw Exception('Failed to submit rating: $e');
    }
  }

  @override
  Future<List<SavedAddress>> getSavedAddresses() async {
    try {
      final response = await _dio.get(TransportEndpoints.savedAddresses);
      final data = response.data as List<dynamic>;
      return data.map((json) {
        final j = json as Map<String, dynamic>;
        return SavedAddress(
          id: j['id'] as String,
          name: j['name'] as String,
          address: j['address'] as String,
          location:
              LocationModel.fromJson(j['location'] as Map<String, dynamic>)
                  .toEntity(),
          type: _parseAddressType(j['type'] as String),
          icon: j['icon'] as String?,
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to get saved addresses: $e');
    }
  }

  SavedAddressType _parseAddressType(String type) {
    try {
      return SavedAddressType.values.firstWhere(
        (e) => e.name == type,
        orElse: () {
          // Backward compatibility for 'favorite' -> other
          if (type == 'favorite') return SavedAddressType.other;
          return SavedAddressType.other;
        },
      );
    } catch (_) {
      return SavedAddressType.other;
    }
  }

  @override
  Future<SavedAddress> saveAddress(SavedAddress address) async {
    try {
      final response = await _dio.post(
        TransportEndpoints.savedAddresses,
        data: {
          'name': address.name,
          'address': address.address,
          'location': {
            'latitude': address.location.latitude,
            'longitude': address.location.longitude,
          },
          'type': address.type.name,
        },
      );

      final data = response.data as Map<String, dynamic>;
      return SavedAddress(
        id: data['id'] as String,
        name: data['name'] as String,
        address: data['address'] as String,
        location:
            LocationModel.fromJson(data['location'] as Map<String, dynamic>)
                .toEntity(),
        type: _parseAddressType(data['type'] as String),
        icon: data['icon'] as String?,
      );
    } catch (e) {
      throw Exception('Failed to save address: $e');
    }
  }

  @override
  Future<SavedAddress> updateSavedAddress(SavedAddress address) async {
    try {
      final response = await _dio.put(
        TransportEndpoints.savedAddress(address.id),
        data: {
          'name': address.name,
          'address': address.address,
          'location': {
            'latitude': address.location.latitude,
            'longitude': address.location.longitude,
          },
          'type': address.type.name,
        },
      );

      final data = response.data as Map<String, dynamic>;
      return SavedAddress(
        id: data['id'] as String,
        name: data['name'] as String,
        address: data['address'] as String,
        location:
            LocationModel.fromJson(data['location'] as Map<String, dynamic>)
                .toEntity(),
        type: _parseAddressType(data['type'] as String),
        icon: data['icon'] as String?,
      );
    } catch (e) {
      throw Exception('Failed to update address: $e');
    }
  }

  @override
  Future<void> deleteSavedAddress(String id) async {
    try {
      await _dio.delete(TransportEndpoints.savedAddress(id));
    } catch (e) {
      throw Exception('Failed to delete address: $e');
    }
  }

  @override
  Future<List<PlaceResult>> searchPlaces(String query, Location? near) async {
    try {
      final response = await _dio.get(
        TransportEndpoints.searchPlaces,
        queryParameters: {
          'query': query,
          if (near != null) 'lat': near.latitude,
          if (near != null) 'lng': near.longitude,
        },
      );

      final data = response.data as List<dynamic>;
      return data.map((json) {
        final j = json as Map<String, dynamic>;
        return PlaceResult(
          placeId: j['placeId'] as String,
          primaryText: j['primaryText'] as String,
          secondaryText: j['secondaryText'] as String,
          distance: (j['distance'] as num?)?.toDouble(),
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to search places: $e');
    }
  }

  @override
  Future<Location> getPlaceDetails(String placeId) async {
    try {
      final response = await _dio.get(TransportEndpoints.placeDetails(placeId));
      final data = response.data as Map<String, dynamic>;
      return LocationModel.fromJson(data).toEntity();
    } catch (e) {
      throw Exception('Failed to get place details: $e');
    }
  }

  @override
  Future<String> reverseGeocode(Location location) async {
    try {
      final response = await _dio.get(
        TransportEndpoints.reverseGeocode,
        queryParameters: {
          'lat': location.latitude,
          'lng': location.longitude,
        },
      );

      final data = response.data as Map<String, dynamic>;
      return data['address'] as String;
    } catch (e) {
      throw Exception('Failed to reverse geocode: $e');
    }
  }

  @override
  Future<List<PaymentMethod>> getPaymentMethods() async {
    try {
      final response = await _dio.get(TransportEndpoints.paymentMethods);
      final unwrapped = _unwrapData(response.data);
      if (unwrapped is! List) {
        throw Exception('Unexpected payment methods response format');
      }
      final data = unwrapped;
      return data
          .map((json) =>
              PaymentMethodModel.fromJson(json as Map<String, dynamic>)
                  .toEntity())
          .toList();
    } catch (e) {
      throw Exception('Failed to get payment methods: $e');
    }
  }

  @override
  Future<List<Ride>> getScheduledRides() async {
    try {
      final response = await _dio.get(TransportEndpoints.scheduledRides);
      final data = response.data as List<dynamic>;
      return data
          .map((json) =>
              RideModel.fromJson(json as Map<String, dynamic>).toEntity())
          .toList();
    } catch (e) {
      throw Exception('Failed to get scheduled rides: $e');
    }
  }

  @override
  Future<void> cancelScheduledRide(String rideId) async {
    try {
      await _dio.post(TransportEndpoints.cancelScheduledRide(rideId));
    } catch (e) {
      throw Exception('Failed to cancel scheduled ride: $e');
    }
  }

  @override
  Future<List<StopPoint>> getRideStops(String rideId) async {
    try {
      final response = await _dio.get(TransportEndpoints.stops(rideId));
      final data = response.data as List<dynamic>;
      return data
          .map((json) =>
              StopPointModel.fromJson(json as Map<String, dynamic>).toEntity())
          .toList();
    } catch (e) {
      throw Exception('Failed to get ride stops: $e');
    }
  }

  @override
  Future<void> arriveAtStop(String rideId, int stopIndex) async {
    try {
      await _dio.post(TransportEndpoints.arriveAtStop(rideId, stopIndex));
    } catch (e) {
      throw Exception('Failed to mark arrival at stop: $e');
    }
  }

  @override
  Future<void> triggerSOS(
      String rideId, Map<String, dynamic> locationData) async {
    try {
      await _dio.post(
        TransportEndpoints.sos(rideId),
        data: locationData,
      );
    } catch (e) {
      throw Exception('Failed to trigger SOS: $e');
    }
  }
}
