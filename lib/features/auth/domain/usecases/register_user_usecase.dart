import '../../../../core/utils/result.dart';
import '../repositories/auth_repository.dart';
import 'register_params.dart';

/// Use case for registering a new user.
/// Encapsulates registration business logic.
class RegisterUserUseCase {
  final AuthRepository _repository;

  RegisterUserUseCase(this._repository);

  /// Registers a new user with the provided parameters.
  /// Returns [Success<AuthResult>] on success, [Failure] on error.
  Future<Result<AuthResult>> call(RegisterParams params) async {
    try {
      final result = await _repository.register(params);
      return Result.success(result);
    } catch (e) {
      return Result.failure(e);
    }
  }
}
