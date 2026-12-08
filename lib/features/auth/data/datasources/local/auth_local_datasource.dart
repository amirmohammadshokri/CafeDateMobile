import '../../../../../core/network/session_transport.dart';

abstract interface class AuthLocalDataSource {
  Future<void> clearSession();
}

class PlatformAuthLocalDataSource implements AuthLocalDataSource {
  const PlatformAuthLocalDataSource(this.transport);
  final SessionTransport transport;
  @override
  Future<void> clearSession() {
    return transport.clear();
  }
}
