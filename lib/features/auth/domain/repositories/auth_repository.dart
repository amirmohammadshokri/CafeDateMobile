import '../entities/registration_path.dart';
import '../../../../core/domain/result/result.dart';
import '../entities/authenticated_user.dart';
import '../entities/otp_challenge.dart';

abstract interface class AuthRepository {
  Future<Result<OtpChallenge>> requestOtp(String phone);
  Future<Result<AuthenticatedUser>> verifyOtp(
    String phone,
    String challengeId,
    String code,
    RegistrationPath registrationPath,
  );
  Future<Result<AuthenticatedUser?>> restoreSession();
  Future<Result<void>> logout();
}
