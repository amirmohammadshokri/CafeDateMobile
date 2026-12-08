import '../../../../core/domain/result/result.dart';
import '../repositories/auth_repository.dart';
import '../entities/authenticated_user.dart';

class RestoreSession {
  const RestoreSession(this.repository);
  final AuthRepository repository;
  Future<Result<AuthenticatedUser?>> call() {
    return repository.restoreSession();
  }
}
