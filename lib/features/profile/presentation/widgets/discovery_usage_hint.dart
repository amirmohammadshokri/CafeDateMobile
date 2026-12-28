import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/discovery_activity_providers.dart';
import '../../../services/service_support.dart';

class DiscoveryUsageHint extends ConsumerWidget {
  const DiscoveryUsageHint({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(discoveryUsageProvider)
      .when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => const SizedBox.shrink(),
        data: (items) {
          final like = items
              .where((item) => item['code'] == 'LIKE')
              .firstOrNull;
          if (like == null) return const SizedBox.shrink();
          return Card(
            child: ListTile(
              leading: const Icon(Icons.favorite_border),
              title: Text(
                like['isUnlimited'] == true
                    ? 'لایک نامحدود'
                    : 'لایک باقی‌مانده امروز: ${formatPersianNumber(like['dailyRemaining'] ?? like['hourlyRemaining'] ?? 0)}',
              ),
              trailing: like['isUnlimited'] == true
                  ? null
                  : TextButton(
                      onPressed: () => context.push('/shop'),
                      child: const Text('پلن‌ها'),
                    ),
            ),
          );
        },
      );
}
