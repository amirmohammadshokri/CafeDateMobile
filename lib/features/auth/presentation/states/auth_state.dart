import '../../../../core/domain/failures/app_failure.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/entities/registration_path.dart';

class AuthState {
  const AuthState({
    this.user,
    this.challenge,
    this.phone = '',
    this.registrationPath = RegistrationPath.personal,
    this.busy = false,
    this.failure,
  });
  final AuthenticatedUser? user;
  final OtpChallenge? challenge;
  final String phone;
  final RegistrationPath registrationPath;
  final bool busy;
  final AppFailure? failure;
  AuthState pending() {
    return AuthState(
      user: user,
      challenge: challenge,
      phone: phone,
      registrationPath: registrationPath,
      busy: true,
    );
  }

  AuthState failed(AppFailure error) {
    return AuthState(
      user: user,
      challenge: challenge,
      phone: phone,
      registrationPath: registrationPath,
      failure: error,
    );
  }
}
