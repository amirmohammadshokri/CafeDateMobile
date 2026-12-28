import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../app/providers/network_providers.dart';
import '../../auth/presentation/controllers/auth_controller.dart';

final profileDraftRepositoryProvider = Provider<ProfileDraftRepository>((ref) {
  final account = ref.watch(
    authControllerProvider.select(
      (state) => state.asData?.value.user?.publicId,
    ),
  );
  if (account == null) throw StateError('Account required');
  final repository = ProfileDraftRepository(
    ref.watch(dioProvider),
    const FlutterSecureStorage(),
    account,
  );
  ref.onDispose(repository.close);
  return repository;
});
final profileDraftProvider = FutureProvider.autoDispose<Map<String, dynamic>?>(
  (ref) => ref.watch(profileDraftRepositoryProvider).load(),
);

class ProfileDraftRepository {
  ProfileDraftRepository(this.dio, this.storage, String account)
    : key = 'profile-draft-v1:$account';
  final Dio dio;
  final FlutterSecureStorage storage;
  final String key;
  final CancelToken _cancel = CancelToken();
  bool _active = true;
  void close() {
    _active = false;
    _cancel.cancel('Account changed');
  }

  Future<void> _localQueue = Future.value(), _remoteQueue = Future.value();
  Map<String, dynamic> snapshot(Map<String, dynamic> data, int step) => {
    'data': data,
    'step': step,
    'updatedAt': DateTime.now().toUtc().toIso8601String(),
  };
  Future<Map<String, dynamic>?> load() async {
    Map<String, dynamic>? local;
    try {
      final text = await storage.read(key: key);
      if (text != null)
        local = (jsonDecode(text) as Map).cast<String, dynamic>();
    } catch (_) {}
    try {
      if (!_active) return local;
      final remote = (await dio.get<Map<String, dynamic>>(
        '/me/profile/draft',
        cancelToken: _cancel,
      )).data;
      if (remote == null) return local;
      final remoteDate = DateTime.tryParse(
        remote['updatedAt'] as String? ?? '',
      );
      final localDate = DateTime.tryParse(local?['updatedAt'] as String? ?? '');
      if (localDate != null &&
          remoteDate != null &&
          localDate.isAfter(remoteDate))
        return local;
      await storage.write(key: key, value: jsonEncode(remote));
      return remote;
    } on DioException catch (error) {
      if (local != null || error.response?.statusCode == 404) return local;
      rethrow;
    }
  }

  Future<void> saveLocal(Map<String, dynamic> snapshot) {
    final value = jsonEncode(snapshot);
    _localQueue = _localQueue
        .catchError((_) {})
        .then((_) => storage.write(key: key, value: value));
    return _localQueue;
  }

  Future<void> saveRemote(Map<String, dynamic> snapshot) {
    _remoteQueue = _remoteQueue.catchError((_) {}).then((_) async {
      if (!_active) return;
      await dio.put(
        '/me/profile/draft',
        cancelToken: _cancel,
        data: {'data': snapshot['data'], 'step': snapshot['step']},
      );
    });
    return _remoteQueue;
  }

  Future<void> flush(Map<String, dynamic> value) async {
    await saveLocal(value);
    await saveRemote(value);
  }

  Future<void> clear() async {
    await _localQueue.catchError((_) {});
    await _remoteQueue.catchError((_) {});
    await storage.delete(key: key);
    // The final profile save clears its server draft in the same SQL transaction.
  }
}
