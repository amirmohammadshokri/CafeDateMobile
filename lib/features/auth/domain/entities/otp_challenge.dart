class OtpChallenge {
  const OtpChallenge({
    required this.id,
    required this.expiresAt,
    required this.retryAt,
    this.testCode,
  });
  final String id;
  final DateTime expiresAt;
  final DateTime retryAt;
  final String? testCode;
}
