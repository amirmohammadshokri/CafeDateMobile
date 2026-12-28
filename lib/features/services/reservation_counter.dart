import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers/network_providers.dart';
import '../auth/presentation/controllers/auth_controller.dart';
import 'service_support.dart';

final reservationCountsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, bool>((ref, venue) async {
      ref.watch(
        authControllerProvider.select(
          (state) => state.asData?.value.user?.publicId,
        ),
      );
      final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
      final timer = Timer.periodic(const Duration(seconds: 30), (_) {
        final state = WidgetsBinding.instance.lifecycleState;
        if (state == null || state == AppLifecycleState.resumed)
          ref.invalidateSelf();
      });
      ref.onDispose(timer.cancel);
      ref.onDispose(lifecycle.dispose);
      return (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>(
                '/me/services/reservations/count',
                queryParameters: {'venue': venue},
              ))
          .data!;
    });

class ReservationCountBadge extends ConsumerWidget {
  const ReservationCountBadge({
    super.key,
    required this.child,
    this.venue = false,
  });
  final Widget child;
  final bool venue;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(reservationCountsProvider(venue)).asData?.value;
    final count = data?[venue ? 'pendingCount' : 'activeCount'] as int? ?? 0;
    return Tooltip(
      message: venue ? 'درخواست‌های در انتظار بررسی' : 'رزروهای فعال',
      child: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '۹۹+' : formatPersianNumber(count)),
        child: child,
      ),
    );
  }
}
