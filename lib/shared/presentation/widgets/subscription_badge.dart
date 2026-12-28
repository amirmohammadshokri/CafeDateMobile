import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';
import '../../../features/auth/presentation/controllers/auth_controller.dart';

final membershipProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      ref.watch(
        authControllerProvider.select(
          (state) => state.asData?.value.user?.publicId,
        ),
      );
      return ((await ref
                      .watch(dioProvider)
                      .get<List<dynamic>>('/me/subscriptions'))
                  .data ??
              [])
          .cast<Map<String, dynamic>>();
    });

// نشان اشتراک فقط نوع پلن فعال را بیان می‌کند؛ نشان احراز هویت نیست.
class SubscriptionBadge extends StatelessWidget {
  const SubscriptionBadge({super.key, required this.planCode});
  final int planCode;
  @override
  Widget build(BuildContext context) {
    if (planCode != 2 && planCode != 3) return const SizedBox.shrink();
    final color = planCode == 3
        ? const Color(0xffffd477)
        : const Color(0xffcbb5ff);
    return Semantics(
      label: planCode == 3 ? 'اشتراک پرو' : 'اشتراک پلاس',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .14),
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_outlined, color: color, size: 18),
            const SizedBox(width: 5),
            Text(
              planCode == 3 ? 'پرو' : 'پلاس',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MySubscriptionBadge extends ConsumerWidget {
  const MySubscriptionBadge({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref
        .watch(membershipProvider)
        .asData
        ?.value
        .where((row) => row['isEffective'] == true)
        .firstOrNull;
    return SubscriptionBadge(planCode: current?['planCode'] as int? ?? 1);
  }
}
