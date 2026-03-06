/// Google Directions API Service
/// 
/// Provides route calculation functionality using Google Directions API.
/// Similar to how yavoyapp uses Google Maps directly from the client.
library;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/location.dart';
import '../../domain/repositories/transport_repository.dart';

/// Google Directions API configuration
class GoogleDirectionsConfig {
  static const String apiKey = 'AIzaSyAUyPfHUHXlM7RbOJfFMtC6XLZVU299kR8';
  static const String baseUrl = 'https://maps.googleapis.com/maps/api/directions/json';
  
  // Default language
  static const String language = 'es';
}

/// Google Directions API service
class GoogleDirectionsService {
  final Dio _dio;

  GoogleDirectionsService({required Dio dio}) : _dio = dio;

  /// Create a Dio instance without authentication headers for Google APIs
  Dio _createGoogleDio() {
    final googleDio = Dio();
    // Don't add any authentication headers - Google APIs only need API key in query params
    return googleDio;
  }

  /// Decode polyline string to list of coordinates
  List<Location> _decodePolyline(String encoded) {
    final List<Location> points = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int byte;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);
      final dlat = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);
      final dlng = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(Location(
        latitude: lat / 1e5,
        longitude: lng / 1e5,
      ));
    }

    return points;
  }

  /// Calculate route between multiple stops using Google Directions API
  /// Similar to yavoyapp's useGoogleDirections hook
  Future<RouteInfo> calculateRouteWithStops(List<Location> stops) async {
    if (stops.length < 2) {
      throw Exception('At least 2 stops are required');
    }

    try {
      // Build waypoints (all stops except origin and destination)
      final waypoints = stops.length > 2
          ? stops.sublist(1, stops.length - 1)
              .map((s) => '${s.latitude},${s.longitude}')
              .join('|')
          : null;

      // Build URL similar to yavoyapp
      final origin = '${stops.first.latitude},${stops.first.longitude}';
      final destination = '${stops.last.latitude},${stops.last.longitude}';

      final queryParams = <String, dynamic>{
        'origin': origin,
        'destination': destination,
        'mode': 'driving',
        'language': GoogleDirectionsConfig.language,
        'key': GoogleDirectionsConfig.apiKey,
        if (waypoints != null) 'waypoints': waypoints,
      };

      debugPrint('📍 [GoogleDirections] Calculating route with ${stops.length} stops');
      debugPrint('📍 [GoogleDirections] Origin: $origin');
      debugPrint('📍 [GoogleDirections] Destination: $destination');

      // Use a separate Dio instance without authentication headers
      // Google Directions API doesn't need Bearer token, only API key in query params
      final googleDio = _createGoogleDio();
      final response = await googleDio.get(
        GoogleDirectionsConfig.baseUrl,
        queryParameters: queryParams,
      );

      final data = response.data as Map<String, dynamic>;

      if (data['status'] != 'OK') {
        final errorMessage = data['error_message'] as String? ?? 'Unknown error';
        debugPrint('📍 [GoogleDirections] API Error: ${data['status']} - $errorMessage');
        throw Exception('Google Directions API error: ${data['status']} - $errorMessage');
      }

      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) {
        throw Exception('No routes found');
      }

      final route = routes[0] as Map<String, dynamic>;
      final legs = route['legs'] as List<dynamic>? ?? [];

      // Calculate total distance and duration
      double totalDistanceMeters = 0;
      int totalDurationSeconds = 0;

      for (final leg in legs) {
        final distance = leg['distance'] as Map<String, dynamic>?;
        final duration = leg['duration'] as Map<String, dynamic>?;
        
        if (distance != null) {
          totalDistanceMeters += (distance['value'] as num?)?.toDouble() ?? 0;
        }
        if (duration != null) {
          totalDurationSeconds += (duration['value'] as num?)?.toInt() ?? 0;
        }
      }

      // Decode polyline
      final overviewPolyline = route['overview_polyline'] as Map<String, dynamic>?;
      final encodedPolyline = overviewPolyline?['points'] as String?;
      final polylinePoints = encodedPolyline != null
          ? _decodePolyline(encodedPolyline)
          : <Location>[];

      // If polyline is empty, use stops as fallback
      if (polylinePoints.isEmpty) {
        polylinePoints.addAll(stops);
      }

      // Create segments for multi-stop routes
      List<SegmentInfo>? segments;
      if (legs.length > 1) {
        segments = [];
        int fromStopIndex = 0;
        
        for (int i = 0; i < legs.length; i++) {
          final leg = legs[i] as Map<String, dynamic>;
          final distance = leg['distance'] as Map<String, dynamic>?;
          final duration = leg['duration'] as Map<String, dynamic>?;
          
          segments.add(SegmentInfo(
            fromStopIndex: fromStopIndex,
            toStopIndex: fromStopIndex + 1,
            distanceKm: ((distance?['value'] as num?)?.toDouble() ?? 0) / 1000,
            durationMinutes: ((duration?['value'] as num?)?.toInt() ?? 0) ~/ 60,
            fare: 0.0, // Fare calculation is done separately based on tier pricing
          ));
          
          fromStopIndex++;
        }
      }

      final routeInfo = RouteInfo(
        distanceKm: totalDistanceMeters / 1000,
        durationMinutes: totalDurationSeconds ~/ 60,
        polyline: polylinePoints,
        segments: segments,
      );

      debugPrint('📍 [GoogleDirections] Route calculated successfully');
      debugPrint('📍 [GoogleDirections] Distance: ${routeInfo.distanceKm} km');
      debugPrint('📍 [GoogleDirections] Duration: ${routeInfo.durationMinutes} min');
      debugPrint('📍 [GoogleDirections] Polyline points: ${polylinePoints.length}');

      return routeInfo;
    } catch (e) {
      debugPrint('📍 [GoogleDirections] Error calculating route: $e');
      rethrow;
    }
  }
}

