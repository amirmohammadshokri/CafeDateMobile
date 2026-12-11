class LocationSelection {
  const LocationSelection({
    this.provincePublicId,
    this.cityPublicId,
    this.latitude,
    this.longitude,
  });
  final String? provincePublicId, cityPublicId;
  final double? latitude, longitude;
  factory LocationSelection.fromJson(Map<String, dynamic>? json) =>
      LocationSelection(
        provincePublicId: json?['provincePublicId'] as String?,
        cityPublicId: json?['cityPublicId'] as String?,
        latitude: (json?['latitude'] as num?)?.toDouble(),
        longitude: (json?['longitude'] as num?)?.toDouble(),
      );
  bool get isComplete =>
      provincePublicId != null &&
      cityPublicId != null &&
      latitude != null &&
      longitude != null &&
      latitude!.isFinite &&
      longitude!.isFinite &&
      latitude!.abs() <= 90 &&
      longitude!.abs() <= 180;
  Map<String, dynamic> toJson() => {
    'provincePublicId': provincePublicId,
    'cityPublicId': cityPublicId,
    'latitude': latitude,
    'longitude': longitude,
  };
}
