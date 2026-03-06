/// Lottie animation assets configuration.
/// 
/// This file defines the paths to all Lottie animations used in the app.
/// Download animations from https://lottiefiles.com/ and place them in
/// the assets/animations/ directory.
library;

/// Paths to Lottie animation files
abstract class LottieAssets {
  /// Base path for animation assets
  static const String _basePath = 'assets/animations';

  /// Searching for driver animation (radar/pulse effect)
  static const String searchingDriver = '$_basePath/searching_driver.json';
  
  /// Driver found success animation
  static const String driverFound = '$_basePath/driver_found.json';
  
  /// Trip completed success animation
  static const String tripCompleted = '$_basePath/trip_completed.json';
  
  /// Location pin animation (for confirm origin)
  static const String locationPin = '$_basePath/location_pin.json';
  
  /// Loading spinner animation
  static const String loading = '$_basePath/loading.json';
  
  /// Success checkmark animation
  static const String success = '$_basePath/success.json';
  
  /// Error animation
  static const String error = '$_basePath/error.json';
  
  /// Car driving animation
  static const String carDriving = '$_basePath/car_driving.json';
  
  /// Empty state animation
  static const String empty = '$_basePath/empty.json';
}
