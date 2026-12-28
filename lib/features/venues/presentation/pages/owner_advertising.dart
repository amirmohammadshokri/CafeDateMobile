import '../../../services/service_support.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';

final ownerAdvertisingProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>(
      (ref) async =>
          (await ref
                  .watch(dioProvider)
                  .get<Map<String, dynamic>>(
                    '/me/appointment-place/advertising',
                  ))
              .data!,
    );

class OwnerAdvertising extends ConsumerStatefulWidget {
  const OwnerAdvertising({super.key});
  @override
  ConsumerState<OwnerAdvertising> createState() => _OwnerAdvertisingState();
}

class _OwnerAdvertisingState extends ConsumerState<OwnerAdvertising> {
  bool busy = false;
  String? error;
  Future<void> select(Map<String, dynamic> plan) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (await payFromWallet(
        context,
        ref.read(dioProvider),
        kind: 'VenueAdvertising',
        productId: plan['publicId'] as String,
        venue: true,
      ))
        ref.invalidate(ownerAdvertisingProvider);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    return parsed == null
        ? '—'
        : formatPersianDate(
            parsed.toUtc().add(const Duration(hours: 3, minutes: 30)),
          );
  }

  @override
  Widget build(BuildContext context) => ref
      .watch(ownerAdvertisingProvider)
      .when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => Column(
          children: [
            const Text(
              'ابتدا اطلاعات مکان را تکمیل کنید. اگر مکان ثبت شده است، دوباره تلاش کنید.',
            ),
            TextButton(
              onPressed: () => context.push('/place'),
              child: const Text('اطلاعات مکان'),
            ),
            TextButton(
              onPressed: () => ref.invalidate(ownerAdvertisingProvider),
              child: const Text('تلاش دوباره'),
            ),
          ],
        ),
        data: (data) {
          final plans = (data['plans'] as List)
              .cast<Map<String, dynamic>>()
              .where((p) => p['rankingStrategy'] != 3)
              .toList();
          final id = data['selectedPlanPublicId'];
          final expires = DateTime.tryParse(data['expiresAt'] as String? ?? '');
          final active =
              data['activatedAt'] != null &&
              expires != null &&
              expires.isAfter(DateTime.now());
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'برای دیده‌شدن مکان، بوست یا پروموشن انتخاب کنید. برنامه نمایش و قیمت هر پلن توسط مدیریت تعیین می‌شود.',
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text('تأیید هویت پیش از فعال‌سازی تبلیغ'),
                subtitle: const Text('مدارک مکان باید به تأیید مدیریت برسد.'),
                onTap: () => context.push('/venue-services'),
              ),
              if (id != null)
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.campaign_outlined,
                      color: CafeColors.accent,
                    ),
                    title: Text(
                      active
                          ? 'تبلیغ انتخاب‌شده فعال یا زمان‌بندی شده است'
                          : data['activatedAt'] == null
                          ? 'انتخاب شما ثبت شده؛ فعال‌سازی پس از پرداخت'
                          : 'زمان تبلیغ انتخاب‌شده پایان یافته',
                    ),
                    subtitle: expires == null
                        ? null
                        : Text('پایان اعتبار: ${date(data['expiresAt'])}'),
                  ),
                ),
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (plans.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'هنوز پلن قابل انتخابی توسط مدیریت عرضه نشده است.',
                  ),
                ),
              for (final type in const [1, 2])
                if (plans.any((p) => p['type'] == type)) ...[
                  const SizedBox(height: 20),
                  Text(
                    type == 1 ? 'بوست مکان' : 'پروموشن / کمپین',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final plan in plans.where((p) => p['type'] == type))
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                        side: BorderSide(
                          color: id == plan['publicId']
                              ? CafeColors.accent
                              : CafeColors.border,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  type == 1
                                      ? Icons.bolt_outlined
                                      : Icons.campaign_outlined,
                                  color: CafeColors.accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    plan['title'] as String,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            if (plan['description'] != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                plan['description'] as String,
                                style: const TextStyle(height: 1.8),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Text(
                              'روش نمایش: ${const {1: 'چرخشی', 2: 'کاهش اولویت با زمان', 3: 'چرخشی'}[plan['rankingStrategy']] ?? 'تعیین‌شده توسط مدیر'}',
                            ),
                            if (plan['durationInMinutes'] != null)
                              Text('مدت: ${plan['durationInMinutes']} دقیقه'),
                            if (type == 2)
                              Text(
                                'زمان نمایش: ${date(plan['startDate'])} تا ${date(plan['endDate'])}',
                              ),
                            const SizedBox(height: 12),
                            Text(
                              (plan['price'] as num) == 0
                                  ? 'رایگان · بدون پرداخت'
                                  : formatRialsAsTomans(
                                      (plan['price'] as num) * 10,
                                    ),
                              style: const TextStyle(
                                color: CafeColors.accent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed:
                                  busy ||
                                      (id == plan['publicId'] &&
                                          (active ||
                                              data['activatedAt'] == null))
                                  ? null
                                  : () => select(plan),
                              child: Text(
                                id == plan['publicId'] &&
                                        (active || data['activatedAt'] == null)
                                    ? 'انتخاب‌شده'
                                    : 'انتخاب این پلن',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  onTap: () => context.push('/wallet'),
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: CafeColors.accent,
                  ),
                  title: Text('کیف پول'),
                  subtitle: const Text(
                    'موجودی، اعتبار هدیه و تاریخچه پرداخت‌ها',
                  ),
                ),
              ),
            ],
          );
        },
      );
}
