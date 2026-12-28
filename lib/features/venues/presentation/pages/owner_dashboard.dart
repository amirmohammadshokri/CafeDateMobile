import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../providers/place_providers.dart';
import 'owner_offer.dart';

class OwnerDashboard extends ConsumerWidget {
  const OwnerDashboard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(ownPlaceProvider)
      .when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => TextButton(
          onPressed: () => ref.invalidate(ownPlaceProvider),
          child: const Text('دریافت مکان؛ تلاش دوباره'),
        ),
        data: (place) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              place?['title'] as String? ?? 'کسب‌وکار شما',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'پرتال اختصاصی مکان‌های قرار',
              style: TextStyle(color: CafeColors.accent),
            ),
            const SizedBox(height: 24),
            if (place != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            color: CafeColors.accent,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            place['isClosed'] == true
                                ? 'اکنون بسته'
                                : 'اکنون باز',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(place['address'] as String? ?? ''),
                      const SizedBox(height: 12),
                      Text(
                        'ساعت کاری: ${place['openingTime']?.toString().substring(0, 5) ?? '—'} تا ${place['closingTime']?.toString().substring(0, 5) ?? '—'}',
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            ref
                .watch(ownerOfferProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(ownerOfferProvider),
                    child: const Text('دریافت آفرها؛ تلاش دوباره'),
                  ),
                  data: (offers) => Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          title: 'آفرهای ثبت‌شده',
                          value: offers.length,
                          icon: Icons.card_giftcard_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Metric(
                          title: 'آفرهای فعال',
                          value: offers
                              .where((o) => o['isActive'] == true)
                              .length,
                          icon: Icons.local_offer_outlined,
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push('/place'),
              icon: const Icon(Icons.edit_location_alt_outlined),
              label: const Text('ویرایش مکان و تصاویر'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push('/owner-profile'),
              icon: const Icon(Icons.badge_outlined),
              label: const Text('مشخصات مسئول مکان'),
            ),
          ],
        ),
      );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.title, required this.value, required this.icon});
  final String title;
  final int value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: CafeColors.accent),
          const SizedBox(height: 14),
          Text(
            '$value',
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: CafeColors.muted)),
        ],
      ),
    ),
  );
}
