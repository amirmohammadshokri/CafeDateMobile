class OtpVerifyModel {
  const OtpVerifyModel(this.phoneNumber, this.challengeId, this.code);
  final String phoneNumber;
  final String challengeId;
  final String code;
  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'challengeId': challengeId,
      'code': code,
    };
  }
}
