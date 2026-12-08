import '../../../../core/domain/failures/app_failure.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/otp_challenge.dart';

class AuthState {
  const AuthState({
    this.user,
    this.challenge,
    this.phone = '',
    this.busy = false,
    this.failure,
  });
  final AuthenticatedUser? user;
  final OtpChallenge? challenge;
  final String phone;
  final bool busy;
  final AppFailure? failure;
  AuthState pending() {
    return AuthState(
      user: user,
      challenge: challenge,
      phone: phone,
      busy: true,
    );
  }

  AuthState failed(AppFailure error) {
    return AuthState(
      user: user,
      challenge: challenge,
      phone: phone,
      failure: error,
    );
  }
}
