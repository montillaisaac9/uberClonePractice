/// API configuration for Ya Voy Rides app.
/// Contains all endpoint definitions and API versioning.
abstract class ApiConfig {
  /// API version prefix
  static const String apiVersion = 'v1';
  
  /// Build endpoint path with version prefix
  static String endpoint(String path) => '/$apiVersion$path';
}

/// Authentication endpoints
abstract class AuthEndpoints {
  static String get register => ApiConfig.endpoint('/auth/register');
  static String get login => ApiConfig.endpoint('/auth/login');
  static String get refresh => ApiConfig.endpoint('/auth/refresh');
  static String get profile => ApiConfig.endpoint('/auth/profile');
  static String get logout => ApiConfig.endpoint('/auth/logout');
  static String get countries => ApiConfig.endpoint('/auth/countries');
  static String get states => ApiConfig.endpoint('/auth/states');
  static String get cities => ApiConfig.endpoint('/auth/cities');
}

/// Transport endpoints
abstract class TransportEndpoints {
  static String get vehicleTypes => ApiConfig.endpoint('/customer/vehicle-types');
  static String get route => ApiConfig.endpoint('/rides/route');
  static String get routeWithStops => ApiConfig.endpoint('/rides/route-with-stops');
  static String get createRide => ApiConfig.endpoint('/customer/rides');
  static String get currentRide => ApiConfig.endpoint('/customer/rides/current');
  static String rideDetails(String id) => ApiConfig.endpoint('/customer/rides/$id');
  static String cancelRide(String id) => ApiConfig.endpoint('/customer/rides/$id/cancel');
  // NOTE: Customer rating endpoint is pending backend contract finalization.
  static String rating(String id) => ApiConfig.endpoint('/customer/rides/$id/rating');
  static String sos(String id) => ApiConfig.endpoint('/customer/rides/$id/sos');
  static String stops(String id) => ApiConfig.endpoint('/customer/rides/$id/stops');
  static String arriveAtStop(String id, int index) => ApiConfig.endpoint('/customer/rides/$id/stops/$index/arrive');
  static String get validatePromo => ApiConfig.endpoint('/rides/validate-promo');
  static String get scheduledRides => ApiConfig.endpoint('/rides/scheduled');
  static String cancelScheduledRide(String id) => ApiConfig.endpoint('/rides/scheduled/$id/cancel');
  
  // User/Places related
  static String get savedAddresses => ApiConfig.endpoint('/users/me/addresses');
  static String savedAddress(String id) => ApiConfig.endpoint('/users/me/addresses/$id');
  static String get paymentMethods => ApiConfig.endpoint('/customer/payment-methods');
  static String get searchPlaces => ApiConfig.endpoint('/places/search');
  static String placeDetails(String id) => ApiConfig.endpoint('/places/$id');
  static String get reverseGeocode => ApiConfig.endpoint('/places/reverse-geocode');
}
