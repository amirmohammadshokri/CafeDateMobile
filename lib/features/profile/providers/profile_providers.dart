import '../data/profile_setup_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(dioProvider)),
);
final profileProvider = FutureProvider<Map<String, dynamic>?>((ref) {
  final publicId = ref.watch(
    authControllerProvider.select(
      (state) => state.asData?.value.user?.publicId,
    ),
  );
  final owner = ref.watch(
    authControllerProvider.select(
      (state) => state.asData?.value.user?.isVenueOwner ?? false,
    ),
  );
  if (publicId == null || owner) return Future.value(null);
  return ref.watch(profileRepositoryProvider).load();
});

final profileSetupProvider = FutureProvider<ProfileSetupData>((ref) {
  ref.watch(
    authControllerProvider.select(
      (state) => state.asData?.value.user?.publicId,
    ),
  );
  return ProfileSetupRepository(ref.watch(dioProvider)).load();
});
