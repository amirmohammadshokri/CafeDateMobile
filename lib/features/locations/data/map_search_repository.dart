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
    final response = await dio.get<Map<String, dynamic>>(
      '/api/',
      queryParameters: {
        'q': query,
        'limit': 5,
        'countrycode': 'IR',
        if (cityOnly) 'layer': 'city',
        if (near != null) ...{'lat': near.latitude, 'lon': near.longitude},
      },
    );
    final results = <MapSearchResult>[];
    for (final feature in response.data?['features'] as List? ?? []) {
      final properties = feature['properties'] as Map<String, dynamic>;
      if ((properties['countrycode'] as String?)?.toUpperCase() != 'IR')
        continue;
      final coordinates = feature['geometry']['coordinates'] as List;
      final parts = ['name', 'street', 'city', 'state']
          .map((key) => properties[key] as String?)
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toSet();
      results.add(
        MapSearchResult(
          parts.join('، '),
          LatLng(
            (coordinates[1] as num).toDouble(),
            (coordinates[0] as num).toDouble(),
          ),
        ),
      );
    }
    if (_cache.length >= 100) _cache.clear();
    _cache[key] = results;
    return results;
  }
}

final mapSearchRepositoryProvider = Provider((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment(
        'MAP_SEARCH_URL',
        defaultValue: 'https://photon.komoot.io',
      ),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return MapSearchRepository(dio);
});
