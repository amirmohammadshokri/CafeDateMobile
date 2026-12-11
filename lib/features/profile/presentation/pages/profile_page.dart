import '../../../../shared/presentation/widgets/spaced_form_list.dart';
import '../../../locations/domain/location_selection.dart';
import '../../../locations/presentation/location_fields.dart';
import '../../../photos/presentation/widgets/photo_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/profile_providers.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('پروفایل')),
    body: ref
        .watch(profileProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(profileProvider),
              child: const Text('دریافت اطلاعات ناموفق بود؛ تلاش دوباره'),
            ),
          ),
          data: (profile) => ProfileForm(profile: profile),
        ),
  );
}

class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({super.key, required this.profile});
  final Map<String, dynamic>? profile;
  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController first, last, nickname, bio, job;
  DateTime? birthDate;
  late LocationSelection location;
  int? gender, marriage;
  bool saving = false;
  String? failure;
  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    location = LocationSelection.fromJson(p);
    first = TextEditingController(text: p?['firstName'] as String?);
    last = TextEditingController(text: p?['lastName'] as String?);
    nickname = TextEditingController(text: p?['nickName'] as String?);
    bio = TextEditingController(text: p?['bio'] as String?);
    job = TextEditingController(text: p?['job'] as String?);
    birthDate = DateTime.tryParse(p?['birthDate'] as String? ?? '');
    gender = p?['gender'] as int?;
    marriage = p?['marriageStatus'] as int?;
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    nickname.dispose();
    bio.dispose();
    job.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate() || birthDate == null) {
      if (birthDate == null)
        setState(() => failure = 'تاریخ تولد را انتخاب کنید.');
      return;
    }
    setState(() {
      saving = true;
      failure = null;
    });
    try {
      await ref.read(profileRepositoryProvider).save({
        ...location.toJson(),
        'firstName': first.text.trim(),
        'lastName': last.text.trim(),
        'nickName': nickname.text.trim(),
        'birthDate': birthDate!.toIso8601String(),
        'gender': gender,
        'marriageStatus': marriage,
        'bio': bio.text.trim(),
        'job': job.text.trim(),
        'profileImageGuid': widget.profile?['profileImageGuid'],
      }, exists: widget.profile != null);
      ref.invalidate(profileProvider);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('پروفایل ذخیره شد.')));
    } catch (error) {
      if (mounted) setState(() => failure = mapException(error).message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: SpacedFormList(
      children: [
        if (failure != null)
          Text(
            failure!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        TextFormField(
          controller: first,
          decoration: const InputDecoration(labelText: 'نام'),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'نام را وارد کنید' : null,
        ),
        TextFormField(
          controller: last,
          decoration: const InputDecoration(labelText: 'نام خانوادگی'),
          validator: (v) => v == null || v.trim().isEmpty
              ? 'نام خانوادگی را وارد کنید'
              : null,
        ),
        TextFormField(
          controller: nickname,
          decoration: const InputDecoration(labelText: 'نام نمایشی'),
        ),
        TextFormField(
          controller: job,
          decoration: const InputDecoration(labelText: 'شغل'),
        ),
        TextFormField(
          controller: bio,
          decoration: const InputDecoration(labelText: 'درباره من'),
          maxLines: 3,
        ),
        PersianDateField(
          value: birthDate,
          enabled: !saving,
          onChanged: (date) {
            if (mounted) setState(() => birthDate = date);
          },
        ),
        DropdownButtonFormField<int>(
          initialValue: gender,
          decoration: const InputDecoration(labelText: 'جنسیت'),
          items: const [
            DropdownMenuItem(value: 0, child: Text('مرد')),
            DropdownMenuItem(value: 1, child: Text('زن')),
            DropdownMenuItem(value: 2, child: Text('سایر')),
          ],
          validator: (v) => v == null ? 'جنسیت را انتخاب کنید' : null,
          onChanged: (v) => setState(() => gender = v),
        ),
        DropdownButtonFormField<int>(
          initialValue: marriage,
          decoration: const InputDecoration(labelText: 'وضعیت رابطه'),
          items: const [
            DropdownMenuItem(value: 0, child: Text('مجرد')),
            DropdownMenuItem(value: 1, child: Text('در رابطه')),
          ],
          validator: (v) => v == null ? 'وضعیت رابطه را انتخاب کنید' : null,
          onChanged: (v) => setState(() => marriage = v),
        ),
        LocationFields(
          value: location,
          enabled: !saving,
          onChanged: (value) => setState(() => location = value),
        ),
        PhotoGallery(category: 'users'),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(saving ? 'در حال ذخیره...' : 'ذخیره'),
        ),
      ],
    ),
  );
}
