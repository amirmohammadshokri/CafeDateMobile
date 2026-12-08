// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'otp_challenge_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OtpChallengeModel _$OtpChallengeModelFromJson(Map<String, dynamic> json) =>
    OtpChallengeModel(
      challengeId: json['challengeId'] as String,
      expiresInSeconds: (json['expiresInSeconds'] as num).toInt(),
      retryAfterSeconds: (json['retryAfterSeconds'] as num).toInt(),
      testCode: json['testCode'] as String?,
    );

Map<String, dynamic> _$OtpChallengeModelToJson(OtpChallengeModel instance) =>
    <String, dynamic>{
      'challengeId': instance.challengeId,
      'expiresInSeconds': instance.expiresInSeconds,
      'retryAfterSeconds': instance.retryAfterSeconds,
      'testCode': instance.testCode,
    };
