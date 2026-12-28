import '../../../app/providers/network_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

class MapSearchResult {
  const MapSearchResult(this.title, this.point);
  final String title;
  final LatLng point;
}

// Verified against Photon/OpenStreetMap. City centers are viewport defaults,
// never saved as the user's precise location.
LatLng? initialCityCenter(String? city, String? province) {
  String normalize(String? value) => (value ?? '')
      .replaceAll('ك', 'ک')
      .replaceAll('ي', 'ی')
      .replaceAll('استان ', '')
      .trim();
  if (normalize(city) == 'کرج' && normalize(province) == 'البرز') {
    return const LatLng(35.8224892, 50.9904681);
  }
  return null;
}

class MapSearchRepository {
  MapSearchRepository(this.dio);
  final Dio dio;
  final _cache = <String, List<MapSearchResult>>{};
  Future<List<MapSearchResult>> search(
    String query, {
    LatLng? near,
    bool cityOnly = false,
  }) async {
    final key = '$query/$cityOnly/${near?.latitude}/${near?.longitude}';
    if (_cache.containsKey(key)) return _cache[key]!;
    final response = await dio.get<List<dynamic>>(
      '/locations/search',
      queryParameters: {
        'search': query,
        'cityOnly': cityOnly,
        if (near != null) 'latitude': near.latitude,
        if (near != null) 'longitude': near.longitude,
      },
    );
    final results = (response.data ?? [])
        .map(
          (item) => MapSearchResult(
            item['title'] as String,
            LatLng(
              (item['latitude'] as num).toDouble(),
              (item['longitude'] as num).toDouble(),
            ),
          ),
        )
        .toList();
    if (_cache.length >= 100) _cache.clear();
    _cache[key] = results;
    return results;
  }
}

final mapSearchRepositoryProvider = Provider(
  (ref) => MapSearchRepository(ref.watch(dioProvider)),
);
