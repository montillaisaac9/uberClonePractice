/// Google Places API Service
/// 
/// Provides autocomplete search and place details functionality
/// using Google Places API.
library;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/location.dart';

/// Google Places API configuration
class GooglePlacesConfig {
  static const String apiKey = 'AIzaSyAUyPfHUHXlM7RbOJfFMtC6XLZVU299kR8';
  static const String baseUrl = 'https://maps.googleapis.com/maps/api/place';
  
  // Default country bias for autocomplete (Venezuela)
  static const String defaultCountry = 'VE';
  
  // Default language
  static const String language = 'es';
}

/// Place prediction result from autocomplete
class PlacePrediction {
  final String placeId;
  final String description;
  final String mainText;
  final String secondaryText;
  final List<String>? types;

  const PlacePrediction({
    required this.placeId,
    required this.description,
    required this.mainText,
    required this.secondaryText,
    this.types,
  });

  factory PlacePrediction.fromJson(Map<String, dynamic> json) {
    final structured = json['structured_formatting'] as Map<String, dynamic>?;
    return PlacePrediction(
      placeId: json['place_id'] as String,
      description: json['description'] as String,
      mainText: structured?['main_text'] as String? ?? json['description'] as String,
      secondaryText: structured?['secondary_text'] as String? ?? '',
      types: (json['types'] as List<dynamic>?)?.cast<String>(),
    );
  }
}

/// Detailed place information
class PlaceDetails {
  final String placeId;
  final String name;
  final String formattedAddress;
  final Location location;
  final String? phoneNumber;
  final String? website;

  const PlaceDetails({
    required this.placeId,
    required this.name,
    required this.formattedAddress,
    required this.location,
    this.phoneNumber,
    this.website,
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    final result = json['result'] as Map<String, dynamic>;
    final geometry = result['geometry'] as Map<String, dynamic>;
    final location = geometry['location'] as Map<String, dynamic>;
    
    return PlaceDetails(
      placeId: result['place_id'] as String,
      name: result['name'] as String? ?? '',
      formattedAddress: result['formatted_address'] as String? ?? '',
      location: Location(
        latitude: (location['lat'] as num).toDouble(),
        longitude: (location['lng'] as num).toDouble(),
        address: result['formatted_address'] as String?,
      ),
      phoneNumber: result['formatted_phone_number'] as String?,
      website: result['website'] as String?,
    );
  }
}

/// Google Places API service
class GooglePlacesService {
  final Dio _dio;

  GooglePlacesService() : _dio = Dio(BaseOptions(
    baseUrl: GooglePlacesConfig.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  /// Search for places using autocomplete
  /// 
  /// [query] - The search text
  /// [location] - Optional location bias (user's current location)
  /// [radius] - Search radius in meters (default 50km)
  Future<List<PlacePrediction>> autocomplete({
    required String query,
    Location? location,
    int radius = 50000,
  }) async {
    if (query.trim().isEmpty) return [];

    try {
      final params = <String, dynamic>{
        'input': query,
        'key': GooglePlacesConfig.apiKey,
        'language': GooglePlacesConfig.language,
        'components': 'country:${GooglePlacesConfig.defaultCountry}',
      };

      // Add location bias if available
      if (location != null) {
        params['location'] = '${location.latitude},${location.longitude}';
        params['radius'] = radius;
      }

      final response = await _dio.get('/autocomplete/json', queryParameters: params);
      
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final status = data['status'] as String;
        
        if (status == 'OK' || status == 'ZERO_RESULTS') {
          final predictions = data['predictions'] as List<dynamic>? ?? [];
          return predictions
              .map((p) => PlacePrediction.fromJson(p as Map<String, dynamic>))
              .toList();
        } else {
          debugPrint('[GooglePlaces] Autocomplete error: $status');
          return [];
        }
      }
      
      return [];
    } catch (e) {
      debugPrint('[GooglePlaces] Autocomplete exception: $e');
      return [];
    }
  }

  /// Get detailed information about a place
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    try {
      final params = <String, dynamic>{
        'place_id': placeId,
        'key': GooglePlacesConfig.apiKey,
        'language': GooglePlacesConfig.language,
        'fields': 'place_id,name,formatted_address,geometry,formatted_phone_number,website',
      };

      final response = await _dio.get('/details/json', queryParameters: params);
      
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final status = data['status'] as String;
        
        if (status == 'OK') {
          return PlaceDetails.fromJson(data);
        } else {
          debugPrint('[GooglePlaces] Details error: $status');
          return null;
        }
      }
      
      return null;
    } catch (e) {
      debugPrint('[GooglePlaces] Details exception: $e');
      return null;
    }
  }

  /// Get place details and return just the location
  Future<Location?> getPlaceLocation(String placeId) async {
    final details = await getPlaceDetails(placeId);
    return details?.location;
  }

  /// Reverse geocode coordinates to address
  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final params = <String, dynamic>{
        'latlng': '$latitude,$longitude',
        'key': GooglePlacesConfig.apiKey,
        'language': GooglePlacesConfig.language,
      };

      // Use the Geocoding API endpoint
      final response = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final status = data['status'] as String;

        if (status == 'OK') {
          final results = data['results'] as List<dynamic>;
          if (results.isNotEmpty) {
            // Return the first (most specific) address
            return results[0]['formatted_address'] as String?;
          }
        }
      }

      return null;
    } catch (e) {
      debugPrint('[GooglePlaces] Reverse geocode exception: $e');
      return null;
    }
  }
}

