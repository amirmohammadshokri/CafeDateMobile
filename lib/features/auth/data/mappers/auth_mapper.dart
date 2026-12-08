import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/otp_challenge.dart';
import '../models/responses/user_model.dart';
import '../models/responses/otp_challenge_model.dart';

AuthenticatedUser mapUser(UserModel model) {
  return AuthenticatedUser(
    publicId: model.publicId,
    userName: model.userName,
    roles: List.unmodifiable(model.roles),
    permissions: List.unmodifiable(model.permissions),
  );
}

OtpChallenge mapChallenge(OtpChallengeModel model) {
  final now = DateTime.now();
  return OtpChallenge(
    id: model.challengeId,
    expiresAt: now.add(Duration(seconds: model.expiresInSeconds)),
    retryAt: now.add(Duration(seconds: model.retryAfterSeconds)),
    testCode: model.testCode,
  );
}
