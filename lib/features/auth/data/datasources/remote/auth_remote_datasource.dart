import '../../../domain/entities/registration_path.dart';
import '../../models/responses/user_model.dart';
import '../../models/responses/otp_challenge_model.dart';

abstract interface class AuthRemoteDataSource {
  Future<OtpChallengeModel> requestOtp(String phone);
  Future<UserModel> verifyOtp(
    String phone,
    String challengeId,
    String code,
    RegistrationPath registrationPath,
  );
  Future<UserModel> currentUser();
  Future<void> logout();
}
