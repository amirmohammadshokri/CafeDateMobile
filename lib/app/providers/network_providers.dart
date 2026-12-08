import '../configuration/app_configuration.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/platform/session_transport_factory.dart';
import '../../core/network/session_transport.dart';

final sessionTransportProvider = Provider<SessionTransport>((ref) {
  return createSessionTransport();
});
final dioProvider = Provider<Dio>((ref) {
  final dio = createDio(
    ref.watch(sessionTransportProvider),
    baseUrl: AppConfiguration.apiBaseUrl,
  );
  ref.onDispose(() {
    dio.close(force: true);
  });
  return dio;
});
