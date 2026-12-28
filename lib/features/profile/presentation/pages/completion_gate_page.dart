import '../../../services/service_mode.dart';
import '../../../services/service_support.dart';
import '../../../venues/presentation/pages/business_owner_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../providers/profile_providers.dart';
import '../../../venues/providers/place_providers.dart';

final _completionRouteProvider = FutureProvider.autoDispose<String>((
  ref,
) async {
  final user = ref.watch(authControllerProvider).asData?.value.user;
  if (user == null) return '/login';
  if (user.isVenueOwner) {
    final owner = await ref.watch(businessOwnerProvider.future);
    if (owner['isComplete'] != true) return '/owner-profile';
    final place = await ref.watch(ownPlaceProvider.future);
    return place == null ? '/place' : '/home';
  }
  final preference = await ref.watch(servicePreferencesProvider.future);
  // تا قبل از انتخاب هدف، حتی اطلاعات پروفایل را از سرور نمی‌گیریم.
  if (preference['hasSelectedServices'] != true) return '/services';
  if (preference['discoveryEnabled'] != true) return '/home?section=venues';
  final profile = await ref.watch(profileProvider.future);
  return personalOnboardingRoute(
    hasSelectedServices: true,
    discoveryEnabled: true,
    profileComplete: profile?['profileDetails'] != null,
  );
});

class CompletionGatePage extends ConsumerWidget {
  const CompletionGatePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: ref
        .watch(_completionRouteProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(_completionRouteProvider),
              child: const Text('دریافت اطلاعات ناموفق بود؛ تلاش دوباره'),
            ),
          ),
          data: (route) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.go(route);
            });
            return const Center(child: CircularProgressIndicator());
          },
        ),
  );
}
