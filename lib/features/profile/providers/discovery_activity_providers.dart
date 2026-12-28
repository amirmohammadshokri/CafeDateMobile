import '../../auth/presentation/controllers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';

final receivedLikesProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>(
      (ref, skip) async =>
          (await ref
                  .watch(dioProvider)
                  .get<Map<String, dynamic>>(
                    '/me/likes/received',
                    queryParameters: {'skip': skip, 'take': 20},
                  ))
              .data!,
    );
final discoveryUsageProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) async =>
          ((await ref
                          .watch(dioProvider)
                          .get<List<dynamic>>('/me/feature-usage'))
                      .data ??
                  [])
              .cast<Map<String, dynamic>>(),
    );

final receivedLikeCountProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      ref.watch(
        authControllerProvider.select(
          (state) => state.asData?.value.user?.publicId,
        ),
      );
      return (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>('/me/likes/received/count'))
          .data!;
    });
final markLikesReadProvider =
    Provider<Future<void> Function(List<Map<String, dynamic>>)>(
      (ref) => (items) async {
        await ref
            .read(dioProvider)
            .post('/me/likes/received/read', data: {'items': items});
        ref.invalidate(receivedLikeCountProvider);
      },
    );

final sentLikesProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>((ref, skip) async {
      ref.watch(
        authControllerProvider.select(
          (state) => state.asData?.value.user?.publicId,
        ),
      );
      return (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>(
                '/me/likes/sent',
                queryParameters: {'skip': skip, 'take': 20},
              ))
          .data!;
    });
