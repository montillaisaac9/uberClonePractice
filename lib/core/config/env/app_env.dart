/// Environment configuration for the app.
/// Contains base URLs and other environment-specific settings.
abstract class AppEnv {
  /// Base URL for API requests
  static const String baseUrl = 'https://api.yavoy.site';

  /// Base URL for WebSocket connections
  static const String wsUrl = 'https://api.yavoy.site';

  /// Connection timeout in seconds
  static const int connectTimeout = 10;

  /// Receive timeout in seconds
  static const int receiveTimeout = 10;

  /// Whether to enable debug logging
  static const bool enableLogging = true;
}
