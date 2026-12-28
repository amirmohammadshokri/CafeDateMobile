import 'package:dio/dio.dart';
import 'interceptors/api_interceptor.dart';
import 'session_transport.dart';

Dio createDio(SessionTransport transport, {required String baseUrl}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(ApiInterceptor(dio));
  transport.configure(dio);
  return dio;
}
