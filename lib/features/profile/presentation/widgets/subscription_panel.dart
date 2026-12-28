import '../../../../shared/presentation/widgets/subscription_badge.dart';
import 'package:go_router/go_router.dart';
import '../../../services/service_support.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';

final _subscriptions = membershipProvider;
final _plans = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async =>
      ((await ref.watch(dioProvider).get<List<dynamic>>('/subscription-plans'))
                  .data ??
              [])
          .cast<Map<String, dynamic>>(),
);

class SubscriptionPanel extends ConsumerWidget {
  const SubscriptionPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('اشتراک من', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      ref
          .watch(_subscriptions)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => TextButton(
              onPressed: () => ref.invalidate(_subscriptions),
              child: const Text('دریافت اشتراک؛ تلاش دوباره'),
            ),
            data: (items) {
              final current = items
                  .where((s) => s['isEffective'] == true)
                  .firstOrNull;
              final end = DateTime.tryParse(
                current?['expiresAt'] as String? ?? '',
              );
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: CafeColors.accent, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.workspace_premium_outlined,
                        color: CafeColors.accent,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        current == null
                            ? 'اشتراک فعالی ثبت نشده'
                            : const {
                                    1: 'پلن رایگان',
                                    2: 'پلن پلاس',
                                    3: 'پلن پرو',
                                  }[current['planCode']] ??
                                  'اشتراک فعال',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (current != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          end == null
                              ? 'بدون تاریخ انقضا'
                              : 'تا ${formatPersianDate(end)}',
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => context.push('/shop'),
        child: const Text('انتخاب و خرید اشتراک با کیف پول'),
      ),
      const SizedBox(height: 20),
      ref
          .watch(_plans)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => TextButton(
              onPressed: () => ref.invalidate(_plans),
              child: const Text('دریافت پلن‌ها؛ تلاش دوباره'),
            ),
            data: (plans) => Column(
              children: [
                for (final plan in plans)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            plan['title'] as String,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (plan['description'] != null)
                            Text(plan['description'] as String),
                          for (final price
                              in (plan['prices'] as List)
                                  .cast<Map<String, dynamic>>())
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                '${const {1: 'هفتگی', 2: 'ماهانه', 3: 'سالانه'}[price['period']]}: ${formatRialsAsTomans((price['price'] as num) * 10)}',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (plans.isEmpty)
                  const Text(
                    'هنوز پلن ارتقای قابل ارائه‌ای منتشر نشده است.',
                    style: TextStyle(color: CafeColors.muted),
                  ),
              ],
            ),
          ),
    ],
  );
}
