import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import '../lib/core/network/dio_client.dart';
import '../lib/core/network/session_transport.dart';

class Transport implements SessionTransport {
  final jar = CookieJar();
  @override
  void configure(Dio dio) => dio.interceptors.add(CookieManager(jar));
  @override
  Future<void> clear() => jar.deleteAll();
}

Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  var posts = 0;
  server.listen((request) async {
    request.response.headers.contentType = ContentType.json;
    if (request.uri.path.endsWith('/auth/csrf')) {
      request.response.cookies.add(Cookie('csrf-session', 'ready')..path = '/');
      request.response.write(jsonEncode({'token': 'csrf-ready'}));
    } else {
      posts++;
      if (!request.cookies.any(
            (c) => c.name == 'csrf-session' && c.value == 'ready',
          ) ||
          request.headers.value('X-CSRF-TOKEN') != 'csrf-ready')
        request.response.statusCode = 400;
      request.response.write(
        jsonEncode({'ok': request.response.statusCode == 200}),
      );
    }
    await request.response.close();
  });
  final dio = createDio(
    Transport(),
    baseUrl: 'http://127.0.0.1:${server.port}/api',
  );
  try {
    final result = await dio.post<Map<String, dynamic>>(
      '/auth/mobile/request',
      data: {'phoneNumber': 'test'},
    );
    if (result.data?['ok'] != true || posts != 1)
      throw StateError('First request failed');
    print(
      'PASS: first POST has fresh CSRF cookie and token; sent exactly once.',
    );
  } finally {
    dio.close(force: true);
    await server.close(force: true);
  }
}
