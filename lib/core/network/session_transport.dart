import 'package:dio/dio.dart';

abstract interface class SessionTransport {
  void configure(Dio dio);
  Future<void> clear();
}
