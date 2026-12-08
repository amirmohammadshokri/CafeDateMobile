import 'package:dio/dio.dart';
import 'package:dio/browser.dart';
import '../session_transport.dart';

SessionTransport createSessionTransport() {
  return BrowserSessionTransport();
}

class BrowserSessionTransport implements SessionTransport {
  @override
  void configure(Dio dio) {
    dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
  }

  @override
  Future<void> clear() async {}
}
