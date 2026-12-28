import 'package:dio/dio.dart';

class PlaceRepository {
  const PlaceRepository(this._dio);
  final Dio _dio;
  Future<Map<String, dynamic>?> load() async {
    try {
      return (await _dio.get<Map<String, dynamic>>(
        '/me/appointment-place',
      )).data;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<void> save(Map<String, dynamic> data, {required bool exists}) async {
    if (exists) {
      await _dio.put<void>('/me/appointment-place', data: data);
    } else {
      await _dio.post<void>('/me/appointment-place', data: data);
    }
  }
}
