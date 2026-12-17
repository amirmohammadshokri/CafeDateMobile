import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../photos/providers/photo_providers.dart';
import '../../../locations/providers/location_providers.dart';

class ProfileSummaryCard extends ConsumerWidget {
  const ProfileSummaryCard({super.key, required this.profile, this.onEdit});
  final Map<String, dynamic> profile;
  final VoidCallback? onEdit;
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
    final province = profile['provincePublicId'] as String?;
    final city = province == null
        ? null
        : ref
              .watch(citiesProvider(province))
              .asData
              ?.value
              .where((c) => c.publicId == profile['cityPublicId'])
              .firstOrNull
              ?.name;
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
                                loading: () =>
                                    const CircularProgressIndicator(),
                                error: (_, _) =>
                                    const Icon(Icons.person, size: 56),
                                data: (bytes) => Image.memory(
                                  bytes,
                                  fit: BoxFit.cover,
                                  cacheWidth: 300,
                                ),
                              )
                        : const ColoredBox(
                            color: CafeColors.elevated,
                            child: Icon(Icons.person, size: 56),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              age == null ? name : '$name، $age',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            if (city != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  city,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CafeColors.muted),
                ),
              ),
            if ((profile['bio'] as String?)?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Text(
                  profile['bio'] as String,
                  textAlign: TextAlign.center,
                  style: const TextStyle(height: 1.9),
                ),
              ),
            for (final entry in {
              'قد': details['heightCm'] == null
                  ? null
                  : '${details['heightCm']} سانتی‌متر',
              'وزن': details['weightKg'] == null
                  ? null
                  : '${details['weightKg']} کیلوگرم',
              'شغل': details['showJob'] == true ? profile['job'] : null,
              'محل کار': details['showWorkplace'] == true
                  ? details['workplace']
                  : null,
              'تحصیلات': details['showEducation'] == true
                  ? details['education']
                  : null,
              'دانشگاه': details['showUniversity'] == true
                  ? details['university']
                  : null,
            }.entries)
              if (entry.value != null && entry.value.toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          style: const TextStyle(color: CafeColors.muted),
                        ),
                      ),
                      Flexible(child: Text(entry.value.toString())),
                    ],
                  ),
                ),
            if (selections.any(
              (s) => s['sectionKey'] != 'PreferredPartnerTraits',
            )) ...[
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in selections.where(
                    (s) =>
                        s['sectionKey'] != 'PreferredPartnerTraits' &&
                        s['isActive'] != false,
                  ))
                    Chip(label: Text(s['title'] as String)),
                ],
              ),
            ],
            if (onEdit != null) ...[
              const SizedBox(height: 20),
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
