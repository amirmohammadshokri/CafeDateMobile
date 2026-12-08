class OtpRequestModel {
  const OtpRequestModel(this.phoneNumber);
  final String phoneNumber;
  Map<String, dynamic> toJson() {
    return {'phoneNumber': phoneNumber};
  }
}
