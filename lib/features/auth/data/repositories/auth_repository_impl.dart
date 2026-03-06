import '../../domain/entities/user.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/register_params.dart';
import '../models/login_request_model.dart';
import '../models/register_request_model.dart';
import '../auth_remote_datasource.dart';

/// Implementation of AuthRepository using remote data source.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl(this._remoteDataSource);

  @override
  Future<AuthResult> login(LoginParams params) async {
    final request = LoginRequestModel(
      email: params.email,
      password: params.password,
    );
    final response = await _remoteDataSource.login(request);

    return AuthResult(user: response.user.toEntity(), tokens: response.tokens);
  }

  @override
  Future<AuthResult> register(RegisterParams params) async {
    final request = RegisterRequestModel(
      firstName: params.firstName,
      lastname: params.lastName,
      email: params.email,
      password: params.password,
    );
    final response = await _remoteDataSource.register(request);

    return AuthResult(user: response.user.toEntity(), tokens: response.tokens);
  }

  @override
  Future<AuthTokens> refreshToken(String refreshToken) async {
    final response = await _remoteDataSource.refreshToken(refreshToken);
    return response.tokens;
  }

  @override
  Future<User> getProfile() async {
    final userModel = await _remoteDataSource.getProfile();
    return userModel.toEntity();
  }

  @override
  Future<void> logout() async {
    await _remoteDataSource.logout();
  }
}
