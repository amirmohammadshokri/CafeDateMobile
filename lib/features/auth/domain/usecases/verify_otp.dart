import '../entities/registration_path.dart';
import '../../../../core/domain/failures/app_failure.dart';
import '../../../../core/domain/result/result.dart';
import '../repositories/auth_repository.dart';
import '../entities/authenticated_user.dart';

class VerifyOtp {
  const VerifyOtp(this.repository);
  final AuthRepository repository;
  Future<Result<AuthenticatedUser>> call(
    String phone,
    String challengeId,
    String code,
    RegistrationPath registrationPath,
  ) {
    final digits = String.fromCharCodes(
      code.trim().runes.map(
        (rune) => rune >= 0x06f0 && rune <= 0x06f9
            ? rune - 0x06f0 + 48
            : rune >= 0x0660 && rune <= 0x0669
            ? rune - 0x0660 + 48
            : rune,
      ),
    );
    if (!RegExp(r'^[0-9]{6}$').hasMatch(digits)) {
      return Future.value(
        const Failure(
          AppFailure(FailureKind.validation, 'کد شش‌رقمی وارد کنید.'),
        ),
      );
    }
    return repository.verifyOtp(phone, challengeId, digits, registrationPath);
  }
}
