import '../../../chat/presentation/widgets/start_chat_button.dart';
import 'discovery_usage_hint.dart';
import 'discovery_like_button.dart';
import '../../domain/discovery_filters.dart';
import 'discovery_filter_sheet.dart';
import 'discovery_photo_header.dart';
import '../../../../shared/presentation/widgets/profile_option_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/providers/network_providers.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/profile_providers.dart';

final _likeMindedProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, ({int skip, DiscoveryFilters filters})>((
      ref,
      query,
    ) async {
      ref.watch(profileProvider);
      return (await ref
              .watch(dioProvider)
              .get<Map<String, dynamic>>(
                '/me/profile/like-minded',
                queryParameters: query.filters.toQuery(query.skip),
              ))
          .data!;
    });

class DiscoveryList extends ConsumerStatefulWidget {
  const DiscoveryList({super.key, this.initialSearch});
  final String? initialSearch;
  @override
  ConsumerState<DiscoveryList> createState() => _DiscoveryListState();
}

class _DiscoveryListState extends ConsumerState<DiscoveryList> {
  bool filtersInitialized = false;
  int skip = 0;
  DiscoveryFilters filters = const DiscoveryFilters();
  Future<void> editFilters() async {
    final selected = await showModalBottomSheet<DiscoveryFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DiscoveryFilterSheet(initial: filters),
    );
    if (selected != null && mounted)
      setState(() {
        filters = selected;
        skip = 0;
      });
  }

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
    if (!filtersInitialized) {
      filters = DiscoveryFilters.forProfileGender(
        profile.asData?.value?['gender'] as int?,
        search: widget.initialSearch,
      );
      filtersInitialized = true;
    }
    return ref
        .watch(_likeMindedProvider((skip: skip, filters: filters)))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Column(
            children: [
              Text(mapException(error).message),
              TextButton(
                onPressed: () => ref.invalidate(
                  _likeMindedProvider((skip: skip, filters: filters)),
                ),
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
          data: (page) {
            final items = (page['items'] as List).cast<Map<String, dynamic>>();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DiscoveryUsageHint(),
                OutlinedButton.icon(
                  onPressed: editFilters,
                  icon: const Icon(Icons.tune),
                  label: Text(
                    filters.count == 0
                        ? 'فیلترهای کشف'
                        : 'فیلترهای کشف (${filters.count})',
                  ),
                ),
                const SizedBox(height: 12),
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
                            'فردی با فیلترهای انتخابی پیدا نشد؛ فیلترها را تغییر بده.',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () => ref.invalidate(
                              _likeMindedProvider((
                                skip: skip,
                                filters: filters,
                              )),
                            ),
                            child: const Text('بررسی دوباره'),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DiscoveryProfileCard(item),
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

class _DiscoveryProfileDetails extends StatelessWidget {
  const _DiscoveryProfileDetails(this.item);
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) {
    final p = item['profile'] as Map<String, dynamic>;
    final shared = [
      ...(item['sharedInterests'] as List? ?? []),
      ...(item['matchingPreferredTraits'] as List? ?? []),
    ].cast<Map<String, dynamic>>();
    final common = shared.map((o) => o['publicId']).toSet();
    final selections = (p['selections'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    void why() => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('چرا این هم‌سلیقگی؟'),
        content: Text(
          'هم‌سلیقگی از علایق مشترک و ویژگی‌های مورد علاقه‌ات محاسبه می‌شود؛ اگر هر دو را انتخاب کرده باشی سهم علایق ۷۰٪ و ویژگی‌ها ۳۰٪ است. این عدد تضمین سازگاری نیست.\n\nموارد مشترک: ${shared.map((o) => o['title']).join('، ')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
    Widget section(String title, String key) {
      final values = selections.where((o) => o['sectionKey'] == key).toList();
      if (values.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in values)
                  Chip(
                    backgroundColor: common.contains(option['optionPublicId'])
                        ? CafeColors.accent
                        : CafeColors.elevated,
                    avatar: Icon(
                      profileOptionIcon(
                        option['title'] as String,
                        type: option['type'] as int?,
                        iconCode: option['iconCode'] as String?,
                      ),
                      size: 17,
                      color: common.contains(option['optionPublicId'])
                          ? Colors.white
                          : CafeColors.muted,
                    ),
                    label: Text(
                      option['title'] as String,
                      style: TextStyle(
                        color: common.contains(option['optionPublicId'])
                            ? Colors.white
                            : CafeColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: why,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: CafeColors.accentSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome, color: CafeColors.accent),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'چرا این هم‌سلیقگی؟',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Icon(Icons.info_outline, color: CafeColors.accent),
                      ],
                    ),
                  ),
                ),
                if ((p['bio'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: 22),
                  Text(
                    p['bio'] as String,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, height: 1.9),
                  ),
                ],
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: CafeColors.elevated,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'هدف آشنایی',
                        style: TextStyle(color: CafeColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        const {
                              1: 'آشنایی',
                              2: 'همکاری',
                              3: 'رابطه بلندمدت',
                              4: 'تفریحی',
                              5: 'همسر زندگی',
                              6: 'دوستی ساده',
                            }[p['relationshipGoal']] ??
                            'ثبت نشده',
                        style: const TextStyle(
                          color: CafeColors.accent,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                ),
                section('علاقه‌مندی‌ها', 'Interests'),
                section('ویژگی‌ها', 'SelfTraits'),
                section('شخصیت', 'Personality'),
                section('زبان‌ها', 'Languages'),
                for (final field in ['job', 'education', 'university'])
                  if ((p[field] as String?)?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Row(
                        children: [
                          Icon(
                            field == 'job'
                                ? Icons.work_outline
                                : Icons.school_outlined,
                            color: CafeColors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(p[field] as String)),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// کارت فهرست فقط خلاصه را نشان می‌دهد؛ مشخصات کامل داخل پنجرهٔ جزئیات است.
class DiscoveryProfileCard extends StatelessWidget {
  const DiscoveryProfileCard(this.item, {super.key});
  final Map<String, dynamic> item;

  void showDetails(BuildContext context) {
    final profile = item['profile'] as Map<String, dynamic>;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .85,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'دربارهٔ ${profile['displayName']}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                      tooltip: 'بستن جزئیات',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _DiscoveryProfileDetails(item),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = item['profile'] as Map<String, dynamic>;
    final bio = profile['bio'] as String? ?? '';
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DiscoveryPhotoHeader(
            profile: profile,
            similarity: item['interestSimilarityPercent'] as int?,
            onWhy: () => showDetails(context),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bio.isNotEmpty) ...[
                  Text(
                    bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(height: 1.8),
                  ),
                  const SizedBox(height: 16),
                ],
                DiscoveryLikeButton(
                  key: ValueKey(profile['publicId']),
                  profileId: profile['publicId'] as String,
                  initiallyLiked: profile['isLiked'] == true,
                ),
                StartChatButton(
                  key: ValueKey('chat-${profile['publicId']}'),
                  peerId: profile['publicId'] as String,
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => showDetails(context),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('مشاهدهٔ جزئیات'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
