import '../../../../shared/presentation/widgets/subscription_badge.dart';
import '../../../../shared/presentation/widgets/profile_option_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';
import '../../../photos/providers/photo_providers.dart';
import '../../../locations/providers/location_providers.dart';

class ProfileSummaryCard extends ConsumerWidget {
  const ProfileSummaryCard({
    super.key,
    required this.profile,
    this.onEdit,
    this.previewOnly = false,
  });
  final Map<String, dynamic> profile;
  final VoidCallback? onEdit;
  final bool previewOnly;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = profile['profileDetails'] as Map<String, dynamic>? ?? {};
    final nickname = profile['nickName'] as String?;
    final name = nickname?.trim().isNotEmpty == true
        ? nickname!
        : profile['firstName'] as String? ?? '';
    final birth = DateTime.tryParse(profile['birthDate'] as String? ?? '');
    final now = DateTime.now();
    final age = birth == null
        ? null
        : now.year -
              birth.year -
              (now.month < birth.month ||
                      now.month == birth.month && now.day < birth.day
                  ? 1
                  : 0);
    final selections = (profile['selections'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final photos = ref.watch(photosProvider('users')).asData?.value;
    final provinceId = profile['provincePublicId'] as String?;
    final province = ref
        .watch(provincesProvider)
        .asData
        ?.value
        .where((p) => p.publicId == provinceId)
        .firstOrNull
        ?.name;
    final city = provinceId == null
        ? null
        : ref
              .watch(citiesProvider(provinceId))
              .asData
              ?.value
              .where((c) => c.publicId == profile['cityPublicId'])
              .firstOrNull
              ?.name;
    const goals = {
      1: 'آشنایی',
      2: 'همکاری',
      3: 'رابطه بلندمدت',
      4: 'تفریحی',
      5: 'همسر زندگی',
      6: 'دوستی ساده',
    };
    Widget row(
      IconData icon,
      String label,
      Object? value, {
      bool private = false,
    }) {
      final text = value?.toString().trim();
      if (previewOnly && (private || text == null || text.isEmpty))
        return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: CafeColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: CafeColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text?.isNotEmpty == true ? text! : 'هنوز ثبت نشده',
                    style: const TextStyle(height: 1.6),
                  ),
                ],
              ),
            ),
            if (private)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 8),
                child: Tooltip(
                  message: 'فقط برای خودت نمایش داده می‌شود',
                  child: Icon(
                    Icons.visibility_off_outlined,
                    size: 16,
                    color: CafeColors.muted,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    Widget section(String title, IconData icon, List<Widget> children) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Divider(color: CafeColors.border, height: 1),
            ),
            Row(
              children: [
                Icon(icon, size: 20, color: CafeColors.accent),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        );
    Widget chips(String sectionKey, String title, IconData icon) {
      final values = selections
          .where((s) => s['sectionKey'] == sectionKey && s['isActive'] != false)
          .map((s) => s['title'] as String)
          .where((v) => v.isNotEmpty)
          .toSet();
      if (previewOnly &&
          (sectionKey == 'PreferredPartnerTraits' || values.isEmpty))
        return const SizedBox.shrink();
      return section(title, icon, [
        if (values.isEmpty)
          const Text(
            'هنوز انتخاب نشده',
            style: TextStyle(color: CafeColors.muted),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              for (final value in values)
                Chip(
                  backgroundColor: CafeColors.elevated,
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  label: Text(value),
                  avatar: Icon(
                    profileOptionIcon(
                      value,
                      iconCode:
                          selections
                                  .where(
                                    (s) =>
                                        s['sectionKey'] == sectionKey &&
                                        s['title'] == value,
                                  )
                                  .firstOrNull?['iconCode']
                              as String?,
                      type: sectionKey == "Languages"
                          ? 4
                          : sectionKey == "Personality"
                          ? 1
                          : sectionKey == "Interests"
                          ? 3
                          : 2,
                    ),
                    size: 18,
                    color: CafeColors.accent,
                  ),
                ),
            ],
          ),
      ]);
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: CafeColors.accent,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: photos?.isNotEmpty == true
                        ? ref
                              .watch(photoBytesProvider(photos!.first.publicId))
                              .when(
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (_, _) =>
                                    const Icon(Icons.person_outline, size: 56),
                                data: (bytes) => Image.memory(
                                  bytes,
                                  fit: BoxFit.cover,
                                  cacheWidth: 300,
                                ),
                              )
                        : const ColoredBox(
                            color: CafeColors.elevated,
                            child: Icon(Icons.person_outline, size: 56),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (!previewOnly) const MySubscriptionBadge(),
            Text(
              age == null ? name : '$name، $age',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            if (!previewOnly)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'پروفایل من',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: CafeColors.muted),
                ),
              ),
            section('درباره من', Icons.person_outline, [
              if (!previewOnly)
                row(
                  Icons.badge_outlined,
                  'نام و نام خانوادگی',
                  '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'
                      .trim(),
                  private: true,
                ),
              if (!previewOnly)
                row(Icons.alternate_email, 'نام نمایشی', nickname),
              row(
                Icons.location_on_outlined,
                'محل زندگی',
                [province, city].whereType<String>().join('، '),
              ),
              row(
                Icons.person_outline,
                'جنسیت',
                const {0: 'مرد', 1: 'زن', 2: 'سایر'}[profile['gender']],
              ),
              row(
                Icons.favorite_border,
                'وضعیت رابطه',
                const {0: 'مجرد', 1: 'در رابطه'}[profile['marriageStatus']],
              ),
              if (!previewOnly)
                row(
                  Icons.cake_outlined,
                  'تاریخ تولد',
                  birth == null
                      ? null
                      : '${formatPersianDate(birth)} — ${birth.year}/${birth.month.toString().padLeft(2, '0')}/${birth.day.toString().padLeft(2, '0')}',
                  private: true,
                ),
              row(Icons.notes_rounded, 'درباره من', profile['bio']),
            ]),
            section('شغل و تحصیلات', Icons.work_outline, [
              row(
                Icons.work_outline,
                'شغل',
                profile['job'],
                private: details['showJob'] != true,
              ),
              row(
                Icons.business_outlined,
                'محل کار',
                details['workplace'],
                private: details['showWorkplace'] != true,
              ),
              row(
                Icons.school_outlined,
                'تحصیلات',
                details['education'],
                private: details['showEducation'] != true,
              ),
              row(
                Icons.account_balance_outlined,
                'دانشگاه',
                details['university'],
                private: details['showUniversity'] != true,
              ),
            ]),
            section('هدف آشنایی', Icons.favorite_outline, [
              row(
                Icons.search_rounded,
                'به دنبال',
                goals[details['relationshipGoal']],
              ),
            ]),
            section('مشخصات ظاهری', Icons.straighten_rounded, [
              row(
                Icons.height,
                'قد',
                details['heightCm'] == null
                    ? null
                    : '${details['heightCm']} سانتی‌متر',
              ),
              row(
                Icons.monitor_weight_outlined,
                'وزن',
                details['weightKg'] == null
                    ? null
                    : '${details['weightKg']} کیلوگرم',
              ),
              for (final entry in {
                'EyeColor': 'رنگ چشم',
                'SkinColor': 'رنگ پوست',
              }.entries)
                row(
                  entry.key == 'EyeColor'
                      ? Icons.visibility_outlined
                      : Icons.palette_outlined,
                  entry.value,
                  selections
                      .where(
                        (s) =>
                            s['sectionKey'] == entry.key &&
                            s['isActive'] != false,
                      )
                      .map((s) => s['title'])
                      .join('، '),
                ),
            ]),
            chips('Interests', 'علاقه‌مندی‌ها', Icons.interests_outlined),
            chips('SelfTraits', 'ویژگی‌های من', Icons.auto_awesome_outlined),
            chips('Personality', 'شخصیت من', Icons.person_outline),
            chips('Languages', 'زبان‌هایی که بلدم', Icons.language_rounded),
            chips(
              'PreferredPartnerTraits',
              'چه ویژگی‌هایی برایم ارزشمند است؟',
              Icons.favorite_border,
            ),
            if (!previewOnly)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Text(
                  'علامت چشم خط‌خورده یعنی این اطلاعات فقط برای خودت نمایش داده می‌شود.',
                  style: TextStyle(
                    fontSize: 11,
                    color: CafeColors.muted,
                    height: 1.8,
                  ),
                ),
              ),
            if (onEdit != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('ویرایش پروفایل'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
