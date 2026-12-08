import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureCookieStorage implements Storage {
  const SecureCookieStorage(this.storage);
  final FlutterSecureStorage storage;
  String key(String value) {
    return 'cafedate.cookies.$value';
  }

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}
  @override
  Future<String?> read(String value) {
    return storage.read(key: key(value));
  }

  @override
  Future<void> write(String name, String value) {
    return storage.write(key: key(name), value: value);
  }

  @override
  Future<void> delete(String name) {
    return storage.delete(key: key(name));
  }

  @override
  Future<void> deleteAll(List<String> keys) async {
    final entries = await storage.readAll();
    for (final name in entries.keys.where(
      (name) => name.startsWith('cafedate.cookies.'),
    )) {
      await storage.delete(key: name);
    }
  }
}
