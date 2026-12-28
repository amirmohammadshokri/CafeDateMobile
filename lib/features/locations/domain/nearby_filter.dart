class NearbyFilter {
  const NearbyFilter({
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    this.includeBeyondRadius = true,
    this.distanceOrder = 'farthest',
  });
  final double latitude, longitude, radiusKm;
  final bool includeBeyondRadius;
  final String distanceOrder;
  NearbyFilter copyWith({
    double? radiusKm,
    bool? includeBeyondRadius,
    String? distanceOrder,
  }) => NearbyFilter(
    latitude: latitude,
    longitude: longitude,
    radiusKm: radiusKm ?? this.radiusKm,
    includeBeyondRadius: includeBeyondRadius ?? this.includeBeyondRadius,
    distanceOrder: distanceOrder ?? this.distanceOrder,
  );
  Map<String, dynamic> get query => {
    'centerLatitude': latitude,
    'centerLongitude': longitude,
    'radiusKm': radiusKm,
    'includeBeyondRadius': includeBeyondRadius,
    'distanceOrder': distanceOrder,
  };
}
