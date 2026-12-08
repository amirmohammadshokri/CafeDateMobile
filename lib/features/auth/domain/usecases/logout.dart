import '../../../../core/domain/result/result.dart';
import '../repositories/auth_repository.dart';

class Logout {
  const Logout(this.repository);
  final AuthRepository repository;
  Future<Result<void>> call() {
    return repository.logout();
  }
}
