import 'package:dio/dio.dart';

class LocationItem {
  const LocationItem({required this.publicId, required this.name});
  final String publicId;
  final String name;
  factory LocationItem.fromJson(Map<String, dynamic> json) => LocationItem(
    publicId: json['publicId'] as String,
    name: json['name'] as String,
  );
}

class LocationRepository {
  const LocationRepository(this._dio);
  final Dio _dio;
  Future<List<LocationItem>> provinces() => _get('/locations/provinces');
  Future<List<LocationItem>> cities(String provincePublicId) => _get(
    '/locations/provinces/${Uri.encodeComponent(provincePublicId)}/cities',
  );
  Future<List<LocationItem>> _get(String path) async {
    final response = await _dio.get<List<dynamic>>(path);
    return response.data!
        .map((item) => LocationItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
