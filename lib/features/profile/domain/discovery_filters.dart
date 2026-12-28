import '../../locations/domain/nearby_filter.dart';

class DiscoveryFilters {
  const DiscoveryFilters({
    this.search,
    this.nearby,
    this.minAge,
    this.maxAge,
    this.gender,
    this.provinceId,
    this.cityId,
    this.goal,
    this.planCode,
    this.interestId,
    this.languageId,
    this.onlyWithPhoto = false,
    this.onlySharedInterests = false,
  });
  factory DiscoveryFilters.forProfileGender(int? gender, {String? search}) =>
      DiscoveryFilters(
        search: search,
        gender: switch (gender) {
          0 => 1,
          1 => 0,
          _ => null,
        },
      );
  final String? search;
  final NearbyFilter? nearby;
  final int? minAge, maxAge, gender, goal, planCode;
  final String? provinceId, cityId, interestId, languageId;
  final bool onlyWithPhoto, onlySharedInterests;
  Map<String, dynamic> toQuery(int skip) => {
    'skip': skip,
    if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
    ...?nearby?.query,
    'take': 20,
    'useDefaultGender': false,
    if (minAge != null) 'minAge': minAge,
    if (maxAge != null) 'maxAge': maxAge,
    if (gender != null) 'gender': gender,
    if (provinceId != null) 'provincePublicId': provinceId,
    if (cityId != null) 'cityPublicId': cityId,
    if (goal != null) 'relationshipGoal': goal,
    if (planCode != null) 'subscriptionPlanCode': planCode,
    if (interestId != null) 'interestPublicId': interestId,
    if (languageId != null) 'languagePublicId': languageId,
    'onlyWithPhoto': onlyWithPhoto,
    'onlySharedInterests': onlySharedInterests,
  };
  int get count => [
    minAge != null || maxAge != null,
    gender != null,
    nearby != null,
    provinceId != null,
    cityId != null,
    goal != null,
    planCode != null,
    interestId != null,
    languageId != null,
    onlyWithPhoto,
    onlySharedInterests,
  ].where((selected) => selected).length;
}
