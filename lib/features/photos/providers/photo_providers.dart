import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../data/photo_repository.dart';

final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => PhotoRepository(ref.watch(dioProvider)),
);
final photosProvider = FutureProvider.autoDispose
    .family<List<PhotoItem>, String>((ref, category) {
      final id = ref.watch(
        authControllerProvider.select(
          (state) => state.asData?.value.user?.publicId,
        ),
      );
      if (id == null) return Future.value([]);
      return ref.watch(photoRepositoryProvider).list(category);
    });
final photoBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, publicId) {
    ref.watch(
      authControllerProvider.select(
        (state) => state.asData?.value.user?.publicId,
      ),
    );
    return ref.watch(photoRepositoryProvider).bytes(publicId);
  },
);
