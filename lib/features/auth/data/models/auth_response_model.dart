import '../../domain/entities/user.dart';
import '../../domain/entities/auth_tokens.dart';

/// User model for API responses.
/// Maps to the domain User entity.
class UserModel {
  final int id;
  final String email;
  final String name;

  const UserModel({required this.id, required this.email, required this.name});

  /// Create from JSON response
  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Handle both single 'name' and split 'firstName'/'lastName'
    String name = json['name'] as String? ?? '';
    if (name.isEmpty) {
      final first = json['firstName'] as String? ?? '';
      final last = json['lastName'] as String? ?? '';
      name = '$first $last'.trim();
    }

    return UserModel(
      id: json['id'] as int,
      email: json['email'] as String,
      name: name,
    );
  }

  /// Convert to JSON for storage
  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name};

  /// Convert to domain entity
  User toEntity() => User(id: id, email: email, name: name);
}

/// Auth response model for login/register API responses.
class AuthResponseModel {
  final String accessToken;
  final String refreshToken;
  final UserModel user;

  const AuthResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  /// Create from API response JSON
  /// Handles the wrapped response format: { data: { accessToken, refreshToken, user } }
  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    // Check if response is wrapped in 'data' key
    final data = json.containsKey('data')
        ? json['data'] as Map<String, dynamic>
        : json;

    return AuthResponseModel(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  /// Get tokens as domain entity
  AuthTokens get tokens =>
      AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
}

/// Refresh token response model
class RefreshTokenResponseModel {
  final String accessToken;
  final String refreshToken;
  final UserModel user;

  const RefreshTokenResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  /// Create from API response JSON
  factory RefreshTokenResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json.containsKey('data')
        ? json['data'] as Map<String, dynamic>
        : json;

    return RefreshTokenResponseModel(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  /// Get tokens as domain entity
  AuthTokens get tokens =>
      AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
}
