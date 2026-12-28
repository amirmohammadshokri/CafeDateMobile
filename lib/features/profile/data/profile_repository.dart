import 'package:dio/dio.dart';

class ProfileRepository {
  const ProfileRepository(this._dio);
  final Dio _dio;
  Future<Map<String, dynamic>?> load() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/me/profile');
      return response.data;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> save(
    Map<String, dynamic> input, {
    required bool exists,
  }) async {
    final response = exists
        ? await _dio.put<Map<String, dynamic>>('/me/profile', data: input)
        : await _dio.post<Map<String, dynamic>>('/me/profile', data: input);
    return response.data;
  }
}
