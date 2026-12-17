import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/profile_providers.dart';

final _likeMindedProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>((ref, skip) async {
      ref.watch(profileProvider);
      return (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>(
                '/me/profile/like-minded',
                queryParameters: {'skip': skip, 'take': 20},
              ))
          .data!;
    });

class DiscoveryList extends ConsumerStatefulWidget {
  const DiscoveryList({super.key});
  @override
  ConsumerState<DiscoveryList> createState() => _DiscoveryListState();
}

class _DiscoveryListState extends ConsumerState<DiscoveryList> {
  int skip = 0;
  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    if (profile.isLoading)
      return const Center(child: CircularProgressIndicator());
    if (profile.hasError)
      return Column(
        children: [
          const Text('دریافت پروفایل ناموفق بود.'),
          TextButton(
            onPressed: () => ref.invalidate(profileProvider),
            child: const Text('تلاش دوباره'),
          ),
        ],
      );
    if (profile.asData?.value?['profileDetails'] == null)
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(
                Icons.favorite_outline,
                size: 48,
                color: CafeColors.accent,
              ),
              const SizedBox(height: 18),
              const Text(
                'از نقطه‌های مشترک شروع کن',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'پروفایلت را تکمیل کن تا افراد هم‌علاقه را ببینی.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => context.push('/profile'),
                child: const Text('تکمیل پروفایل'),
              ),
            ],
          ),
        ),
      );
    return ref
        .watch(_likeMindedProvider(skip))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Column(
            children: [
              Text(mapException(error).message),
              TextButton(
                onPressed: () => ref.invalidate(_likeMindedProvider(skip)),
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
          data: (page) {
            final items = (page['items'] as List).cast<Map<String, dynamic>>();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'آدم‌هایی با نقطه‌های مشترک',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'پیشنهادها بر اساس علایق و ویژگی‌هایی هستند که انتخاب کرده‌ای.',
                  style: TextStyle(color: CafeColors.muted),
                ),
                const SizedBox(height: 18),
                if (items.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(26),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.people_outline,
                            size: 44,
                            color: CafeColors.accent,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'هنوز فرد هم‌علاقه‌ای پیدا نشده است.',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(_likeMindedProvider(skip)),
                            child: const Text('بررسی دوباره'),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _DiscoveryCard(item),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: skip == 0
                          ? null
                          : () => setState(() => skip -= 20),
                      child: const Text('قبلی'),
                    ),
                    TextButton(
                      onPressed: page['hasNext'] == true
                          ? () => setState(() => skip += 20)
                          : null,
                      child: const Text('بعدی'),
                    ),
                  ],
                ),
              ],
            );
          },
        );
  }
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard(this.item);
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) {
    final p = item['profile'] as Map<String, dynamic>;
    final shared = [
      ...(item['sharedInterests'] as List? ?? []),
      ...(item['matchingPreferredTraits'] as List? ?? []),
    ].cast<Map<String, dynamic>>();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 25,
                  child: Icon(Icons.person_outline),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '${p['displayName']}، ${p['age']}',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            if (p['bio'] != null) ...[
              const SizedBox(height: 16),
              Text(p['bio'] as String, style: const TextStyle(height: 1.9)),
            ],
            for (final name in ['job', 'education', 'university'])
              if ((p[name] as String?)?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(p[name] as String),
                ),
            if (shared.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'نقطه‌های مشترک',
                style: TextStyle(color: CafeColors.accent),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in shared)
                    Chip(label: Text(option['title'] as String)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
