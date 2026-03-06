/// Login request model for API calls.
class LoginRequestModel {
  final String email;
  final String password;
  final String? deviceType;
  final String? deviceId;

  const LoginRequestModel({
    required this.email,
    required this.password,
    this.deviceType,
    this.deviceId,
  });

  /// Convert to JSON for API request
  Map<String, dynamic> toJson() => {
        'email': email.toLowerCase().trim(),
        'password': password,
        if (deviceType != null) 'deviceType': deviceType,
        if (deviceId != null) 'deviceId': deviceId,
      };
}
