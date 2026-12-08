import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/io.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../storage/secure_cookie_storage.dart';
import '../session_transport.dart';

SessionTransport createSessionTransport() {
  return NativeSessionTransport();
}

class NativeSessionTransport implements SessionTransport {
  final PersistCookieJar jar = PersistCookieJar(
    ignoreExpires: false,
    storage: const SecureCookieStorage(FlutterSecureStorage()),
  );
  @override
  void configure(Dio dio) {
    const devCertificate = String.fromEnvironment('DEV_CERT_BASE64');
    if (kDebugMode && devCertificate.isNotEmpty) {
      final context = SecurityContext(withTrustedRoots: true);
      context.setTrustedCertificatesBytes(base64Decode(devCertificate));
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          return HttpClient(context: context);
        },
      );
    }
    dio.interceptors.add(CookieManager(jar));
  }

  @override
  Future<void> clear() {
    return jar.deleteAll();
  }
}
