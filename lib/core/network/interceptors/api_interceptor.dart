import 'package:dio/dio.dart';

class ApiInterceptor extends Interceptor {
  ApiInterceptor(this.dio);
  final Dio dio;
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (const ['GET', 'HEAD', 'OPTIONS'].contains(options.method)) {
      handler.next(options);
      return;
    }
    try {
      final response = await dio.get<Map<String, dynamic>>('/auth/csrf');
      options.headers['X-CSRF-TOKEN'] = response.data!['token'];
      handler.next(options);
    } on DioException catch (error) {
      handler.reject(error);
    }
  }
}
