import '../../../../core/utils/result.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class CheckAuthStatusUseCase {
  final AuthRepository _repository;

  CheckAuthStatusUseCase(this._repository);

  /// Checks if the user session is valid.
  /// Returns [Success<User>] if valid, [Failure] otherwise.
  Future<Result<User>> call() async {
    try {
      final user = await _repository.getProfile();
      return Result.success(user);
    } catch (e) {
      return Result.failure(e);
    }
  }
}
