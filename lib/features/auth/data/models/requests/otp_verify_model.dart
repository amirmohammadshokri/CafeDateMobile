class OtpVerifyModel {
  const OtpVerifyModel(
    this.phoneNumber,
    this.challengeId,
    this.code,
    this.registrationPath,
  );
  final String phoneNumber;
  final String challengeId;
  final String code;
  final int registrationPath;
  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'challengeId': challengeId,
      'code': code,
      'registrationPath': registrationPath,
    };
  }
}
