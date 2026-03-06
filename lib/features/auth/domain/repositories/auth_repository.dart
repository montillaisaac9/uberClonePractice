import '../entities/user.dart';
import '../entities/auth_tokens.dart';
import '../usecases/register_params.dart';

/// Authentication response containing both user and tokens
class AuthResult {
  final User user;
  final AuthTokens tokens;

  const AuthResult({required this.user, required this.tokens});
}

/// Parameters for user login.
/// Pure domain object.
class LoginParams {
  final String email;
  final String password;

  const LoginParams({required this.email, required this.password});
}

/// Repository interface for authentication operations.
/// This defines the contract that data layer must implement.
abstract class AuthRepository {
  /// Login with email and password
  Future<AuthResult> login(LoginParams params);

  /// Register a new user
  Future<AuthResult> register(RegisterParams params);

  /// Refresh authentication tokens
  Future<AuthTokens> refreshToken(String refreshToken);

  /// Get current user profile (validates token)
  Future<User> getProfile();

  /// Logout current user
  Future<void> logout();
}
