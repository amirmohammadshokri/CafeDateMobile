import 'package:json_annotation/json_annotation.dart';
part 'otp_challenge_model.g.dart';

@JsonSerializable()
class OtpChallengeModel {
  const OtpChallengeModel({
    required this.challengeId,
    required this.expiresInSeconds,
    required this.retryAfterSeconds,
    this.testCode,
  });
  final String challengeId;
  final int expiresInSeconds;
  final int retryAfterSeconds;
  final String? testCode;
  factory OtpChallengeModel.fromJson(Map<String, dynamic> json) {
    return _$OtpChallengeModelFromJson(json);
  }
}
