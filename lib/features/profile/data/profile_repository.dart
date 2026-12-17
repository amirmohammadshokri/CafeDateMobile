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

  Future<void> save(Map<String, dynamic> input, {required bool exists}) async {
    if (exists) {
      await _dio.put<void>('/me/profile', data: input);
    } else {
      await _dio.post<void>('/me/profile', data: input);
    }
  }
}
