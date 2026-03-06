import '../../../core/network/dio_client.dart';
import '../../../core/config/api_config.dart';
import 'models/login_request_model.dart';
import 'models/register_request_model.dart';
import 'models/auth_response_model.dart';

/// Remote data source for authentication API calls.
/// Handles all HTTP requests related to auth.
class AuthRemoteDataSource {
  final DioClient _dioClient;

  AuthRemoteDataSource(this._dioClient);

  /// Login with email and password
  Future<AuthResponseModel> login(LoginRequestModel request) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      AuthEndpoints.login,
      data: request.toJson(),
    );
    
    return AuthResponseModel.fromJson(response.data!);
  }

  /// Register a new user
  Future<AuthResponseModel> register(RegisterRequestModel request) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      AuthEndpoints.register,
      data: request.toJson(),
    );
    
    return AuthResponseModel.fromJson(response.data!);
  }

  /// Refresh authentication tokens
  Future<RefreshTokenResponseModel> refreshToken(String refreshToken) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      AuthEndpoints.refresh,
      data: {'refreshToken': refreshToken},
    );
    
    return RefreshTokenResponseModel.fromJson(response.data!);
  }

  /// Get current user profile
  Future<UserModel> getProfile() async {
    final response = await _dioClient.get<Map<String, dynamic>>(
      AuthEndpoints.profile,
    );
    
    // Profile response is wrapped in 'data' key
    final data = response.data!.containsKey('data')
        ? response.data!['data'] as Map<String, dynamic>
        : response.data!;
    
    return UserModel.fromJson(data);
  }

  /// Logout current user
  Future<void> logout() async {
    await _dioClient.post<Map<String, dynamic>>(
      AuthEndpoints.logout,
    );
  }
}
