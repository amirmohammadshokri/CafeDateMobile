import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';
import '../../../services/service_support.dart';
import '../../providers/profile_providers.dart';
import '../widgets/profile_summary_card.dart';
import '../widgets/like_notification_listener.dart';

class MyProfileViewPage extends ConsumerWidget {
  const MyProfileViewPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final value = profile.asData?.value;
    final birth = DateTime.tryParse(value?['birthDate'] as String? ?? '');
    return Scaffold(
      appBar: AppBar(title: const Text('نمایش پروفایل من')),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ServiceFailure(
          error: error,
          retry: () => ref.invalidate(profileProvider),
        ),
        data: (data) => data == null
            ? const Center(child: Text('هنوز پروفایلت را تکمیل نکرده‌ای.'))
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (data['profileDetails'] != null)
                    const LikeCountsOverview(),
                  const SizedBox(height: 12),
                  ProfileSummaryCard(profile: data),
                ],
              ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ProfileBirthdayActions(
            birth: birth,
            onEdit: () => context.push('/profile'),
          ),
        ),
      ),
    );
  }
}

class ProfileBirthdayActions extends StatelessWidget {
  const ProfileBirthdayActions({
    super.key,
    required this.birth,
    required this.onEdit,
  });
  final DateTime? birth;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        birth == null
            ? 'تاریخ تولد ثبت نشده'
            : 'تاریخ تولد: ${formatPersianDate(birth!)}',
        textAlign: TextAlign.center,
      ),
      if (birth != null)
        Text(
          'میلادی: ${formatPersianNumber('${birth!.year}/${birth!.month.toString().padLeft(2, '0')}/${birth!.day.toString().padLeft(2, '0')}')}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: onEdit,
        icon: const Icon(Icons.edit_outlined),
        label: const Text('ویرایش پروفایل'),
      ),
    ],
  );
}
