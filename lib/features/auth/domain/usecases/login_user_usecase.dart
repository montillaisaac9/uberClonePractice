import '../../../../core/utils/result.dart';
import '../repositories/auth_repository.dart';

/// Use case for logging in a user.
/// Encapsulates login business logic.
class LoginUserUseCase {
  final AuthRepository _repository;

  LoginUserUseCase(this._repository);

  /// Logs in user with the provided credentials.
  /// Returns [Success<AuthResult>] on success, [Failure] on error.
  Future<Result<AuthResult>> call(LoginParams params) async {
    try {
      final result = await _repository.login(params);
      return Result.success(result);
    } catch (e) {
      return Result.failure(e);
    }
  }
}
