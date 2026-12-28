import 'dart:async';
import '../../data/profile_draft_repository.dart';
import '../widgets/profile_question_pages.dart';
import '../../../services/service_support.dart';
import '../../../../shared/presentation/widgets/profile_option_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../../../shared/presentation/widgets/persian_date_field.dart';
import '../../../../shared/presentation/widgets/setup_wizard.dart';
import '../../../locations/domain/location_selection.dart';
import '../../../locations/presentation/location_fields.dart';
import '../../../photos/presentation/widgets/photo_gallery.dart';
import '../../data/profile_setup_repository.dart';
import '../../providers/profile_providers.dart';
import '../widgets/profile_summary_card.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: const Text('پروفایل من'),
      leading: IconButton(
        tooltip: 'بازگشت به خانه',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/home'),
      ),
    ),
    body: ref
        .watch(profileProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _Retry(
            message: mapException(error).message,
            retry: () => ref.invalidate(profileProvider),
          ),
          data: (profile) => ref
              .watch(profileSetupProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _Retry(
                  message: mapException(error).message,
                  retry: () => ref.invalidate(profileSetupProvider),
                ),
                data: (setup) => ref
                    .watch(profileDraftProvider)
                    .when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => _Retry(
                        message: mapException(error).message,
                        retry: () => ref.invalidate(profileDraftProvider),
                      ),
                      data: (draft) => ProfileForm(
                        profile: profile,
                        setup: setup,
                        initialDraft: draft,
                      ),
                    ),
              ),
        ),
  );
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: retry, child: const Text('تلاش دوباره')),
        ],
      ),
    ),
  );
}

class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({
    super.key,
    required this.profile,
    required this.setup,
    this.initialDraft,
  });
  final Map<String, dynamic>? profile;
  final ProfileSetupData setup;
  final Map<String, dynamic>? initialDraft;
  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm>
    with WidgetsBindingObserver {
  late final ProfileDraftRepository drafts;
  Timer? draftTimer;
  bool draftReady = false, completed = false;
  int currentStep = 0;
  String draftStatus = 'پاسخ‌ها به‌صورت خصوصی ذخیره می‌شوند.';
  void changed() {
    if (!draftReady || completed || saving) return;
    final value = drafts.snapshot(draft(), currentStep);
    unawaited(drafts.saveLocal(value).catchError((_) {}));
    draftTimer?.cancel();
    draftTimer = Timer(const Duration(milliseconds: 600), () => persist(value));
  }

  Future<void> persist([Map<String, dynamic>? value]) async {
    if (completed || saving) return;
    try {
      await drafts.saveRemote(value ?? drafts.snapshot(draft(), currentStep));
      if (mounted && !completed)
        super.setState(
          () => draftStatus = 'ذخیره شد؛ هر وقت خواستی از همین‌جا ادامه بده.',
        );
    } catch (_) {
      if (mounted && !completed)
        super.setState(
          () => draftStatus =
              'نسخهٔ خصوصی روی گوشی ذخیره شد؛ همگام‌سازی پس از اتصال.',
        );
    }
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    changed();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        draftReady &&
        !completed &&
        !saving) {
      draftTimer?.cancel();
      changed();
      unawaited(persist());
    }
  }

  final fields = <String, TextEditingController>{};
  final selected = <String, Set<String>>{};
  final searches = <String, String>{};
  late LocationSelection location;
  DateTime? birthDate;
  int? gender, marriage, goal;
  bool saving = false, exists = false;
  bool showJob = false,
      showWorkplace = false,
      showEducation = false,
      showUniversity = false;
  String? failure;
  @override
  void initState() {
    super.initState();
    drafts = ref.read(profileDraftRepositoryProvider);
    WidgetsBinding.instance.addObserver(this);
    currentStep = (widget.initialDraft?['step'] as int?) ?? 0;
    final p =
        (widget.initialDraft?['data'] as Map?)?.cast<String, dynamic>() ??
        widget.profile ??
        <String, dynamic>{};
    exists = widget.profile != null;
    final details = p['profileDetails'] as Map<String, dynamic>? ?? {};
    for (final name in ['firstName', 'lastName', 'nickName', 'bio', 'job']) {
      fields[name] = TextEditingController(text: p[name] as String?);
    }
    for (final name in [
      'workplace',
      'university',
      'education',
      'heightCm',
      'weightKg',
    ]) {
      fields[name] = TextEditingController(
        text: details[name]?.toString() ?? '',
      );
    }
    birthDate = DateTime.tryParse(p['birthDate'] as String? ?? '');
    gender = p['gender'] as int?;
    marriage = p['marriageStatus'] as int?;
    goal = details['relationshipGoal'] as int?;
    location = LocationSelection.fromJson(p);
    showJob = details['showJob'] == true;
    showWorkplace = details['showWorkplace'] == true;
    showEducation = details['showEducation'] == true;
    showUniversity = details['showUniversity'] == true;
    for (final selection
        in (p['selections'] as List? ?? []).cast<Map<String, dynamic>>()) {
      final id = selection['optionPublicId'] as String?;
      if (id != null && id.isNotEmpty)
        (selected[selection['sectionKey'] as String] ??= {}).add(id);
    }
    for (final controller in fields.values) {
      controller.addListener(changed);
    }
    draftReady = true;
  }

  @override
  void dispose() {
    draftTimer?.cancel();
    if (draftReady && !completed && !saving) {
      final value = drafts.snapshot(draft(), currentStep);
      unawaited(drafts.saveLocal(value).catchError((_) {}));
      unawaited(drafts.saveRemote(value).catchError((_) {}));
    }
    WidgetsBinding.instance.removeObserver(this);

    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  String text(String name) => fields[name]!.text.trim();
  Map<String, dynamic> draft() => {
    ...location.toJson(),
    'firstName': text('firstName'),
    'lastName': text('lastName'),
    'nickName': text('nickName'),
    'birthDate': birthDate?.toIso8601String(),
    'gender': gender,
    'marriageStatus': marriage,
    'job': text('job'),
    'bio': text('bio'),
    'profileImageGuid': widget.profile?['profileImageGuid'],
    'profileDetails': {
      'relationshipGoal': goal,
      'heightCm': int.tryParse(text('heightCm')),
      'weightKg': double.tryParse(text('weightKg')),
      'education': text('education'),
      'university': text('university'),
      'workplace': text('workplace'),
      'showJob': showJob,
      'showWorkplace': showWorkplace,
      'showEducation': showEducation,
      'showUniversity': showUniversity,
    },
    'selectionPublicIds': {
      for (final section in [
        'EyeColor',
        'SkinColor',
        'Personality',
        'SelfTraits',
        'PreferredPartnerTraits',
        'Interests',
        'Languages',
      ])
        section: (selected[section] ?? {}).toList(),
    },
    'selections': [
      for (final entry in selected.entries)
        for (final id in entry.value)
          {
            'sectionKey': entry.key,
            'optionPublicId': id,
            'title':
                widget.setup.options
                    .where((o) => o.publicId == id)
                    .firstOrNull
                    ?.title ??
                '',
            'isActive': true,
            'iconCode': widget.setup.options
                .where((o) => o.publicId == id)
                .firstOrNull
                ?.iconCode,
          },
    ],
  };
  Future<void> save() async {
    setState(() {
      saving = true;
      failure = null;
    });
    try {
      draftTimer?.cancel();
      await drafts.flush(drafts.snapshot(draft(), currentStep));
      final input = draft()..remove('selections');
      final savedProfile = await ref
          .read(profileRepositoryProvider)
          .save(input, exists: exists);
      exists = true;
      completed = true;
      await drafts.clear().catchError((_) {});
      final reward = savedProfile?['completionReward'] as Map<String, dynamic>?;
      // فقط نتیجهٔ تأییدشدهٔ سرور را نشان می‌دهیم؛ در ویرایش دوباره هدیه تکرار نمی‌شود.
      if (mounted && reward?['giftGranted'] == true) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('هدیهٔ تکمیل پروفایل'),
            icon: const Icon(Icons.card_giftcard_outlined),
            content: Text(
              '${formatRialsAsTomans(reward!['giftAmountRials'])} اعتبار هدیه به کیف پولت اضافه شد.'
              '${reward['freePlanActive'] == true ? '\nپلن رایگان هم برایت فعال است.' : ''}'
              '\nهدیه قابل برداشت نیست و می‌توانی آن را برای خدمات داخل برنامه استفاده کنی.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('ادامه'),
              ),
            ],
          ),
        );
      }
      if (mounted) {
        context.go('/home');
        ref.invalidate(profileProvider);
        ref.invalidate(profileDraftProvider);
        showServiceMessage(context, 'پروفایل شما ذخیره شد.');
      }
    } catch (error) {
      if (mounted) setState(() => failure = mapException(error).message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget field(
    String name,
    String label, {
    bool required = false,
    int lines = 1,
    int maxLength = 200,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: fields[name],
    enabled: !saving,
    maxLines: lines,
    maxLength: maxLength,
    keyboardType: keyboard,
    decoration: InputDecoration(labelText: label, counterText: ''),
    validator:
        validator ??
        (value) => required && (value?.trim().isEmpty ?? true)
            ? '$label را وارد کنید.'
            : null,
  );
  Widget choices(
    String title,
    List<({int value, String title})> items,
    int? value,
    ValueChanged<int> changed,
  ) => FormField<int>(
    key: ValueKey('$title/$value'),
    initialValue: value,
    validator: (_) => value == null ? '$title را انتخاب کنید.' : null,
    builder: (state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SetupChoice(
              title: item.title,
              selected: value == item.value,
              onTap: saving ? null : () => setState(() => changed(item.value)),
            ),
          ),
        if (state.hasError)
          Text(
            state.errorText!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
  );
  Widget visibility(String label, bool value, ValueChanged<bool> changed) =>
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(
          'نمایش $label در پروفایل',
          style: const TextStyle(fontSize: 13),
        ),
        value: value,
        onChanged: saving ? null : (v) => setState(() => changed(v)),
      );
  Widget options(String section, String title, List<int> types) {
    final options = widget.setup.options
        .where(
          (o) =>
              types.contains(o.type) &&
              o.title.contains(searches[section] ?? ''),
        )
        .toList();
    final ids = selected[section] ?? <String>{};
    final min = widget.setup.min(section), max = widget.setup.max(section);
    return FormField<Set<String>>(
      key: ValueKey('$section/${ids.join(',')}'),
      initialValue: ids,
      validator: (_) => ids.length < min || ids.length > max
          ? 'بین $min تا $max مورد انتخاب کنید.'
          : null,
      builder: (state) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${ids.length} / $max',
                    style: const TextStyle(color: CafeColors.accent),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                min > 0
                    ? 'حداقل $min و حداکثر $max انتخاب'
                    : 'اختیاری؛ حداکثر $max انتخاب',
                style: const TextStyle(color: CafeColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              if (options.isEmpty)
                const Text(
                  'گزینه‌های این بخش هنوز آماده نشده‌اند.',
                  style: TextStyle(color: CafeColors.muted),
                ),
              if (types.any(
                (type) =>
                    widget.setup.options.where((o) => o.type == type).length >
                    10,
              )) ...[
                TextFormField(
                  key: ValueKey('$section-search'),
                  initialValue: searches[section] ?? '',
                  decoration: InputDecoration(
                    labelText: 'جست‌وجو در $title',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      setState(() => searches[section] = value.trim()),
                ),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (final option in options)
                    FilterChip(
                      label: Text(option.title),
                      avatar: Icon(
                        profileOptionIcon(
                          option.title,
                          type: option.type,
                          iconCode: option.iconCode,
                        ),
                        size: 18,
                      ),
                      selected: ids.contains(option.publicId),
                      onSelected:
                          saving ||
                              (!ids.contains(option.publicId) &&
                                  ids.length >= max)
                          ? null
                          : (value) => setState(() {
                              final set = selected[section] ??= {};
                              if (value) {
                                set.add(option.publicId);
                              } else {
                                set.remove(option.publicId);
                              }
                            }),
                    ),
                ],
              ),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    state.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SetupWizard(
    saving: saving,
    error: failure,
    onSave: save,
    initialStep: currentStep,
    draftStatus: draftStatus,
    onStepIndexChanged: (step) {
      currentStep = step;
      changed();
      setState(() {});
    },
    steps: profileQuestionPages([
      SetupStep(
        title: 'از خودت بگو',
        description: 'با چند پاسخ ساده، پروفایلی بساز که شبیه خودت باشد.',
        icon: Icons.waving_hand_outlined,
        children: [
          field('firstName', 'نام', required: true, maxLength: 64),
          field('lastName', 'نام خانوادگی', required: true, maxLength: 64),
          field('nickName', 'نام نمایشی', maxLength: 64),
          FormField<DateTime>(
            key: const ValueKey('birth-date'),
            initialValue: birthDate,
            validator: (_) =>
                birthDate == null ? 'تاریخ تولد را انتخاب کنید.' : null,
            builder: (state) => Column(
              children: [
                PersianDateField(
                  value: birthDate,
                  enabled: !saving,
                  onChanged: (value) => setState(() => birthDate = value),
                ),
                if (state.hasError)
                  Text(
                    state.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
          const Text(
            'تاریخ تولد را شمسی انتخاب کن؛ در پیش‌نمایش، سن نمایش داده می‌شود.',
            style: TextStyle(color: CafeColors.muted),
          ),
        ],
      ),
      SetupStep(
        title: 'دنبال چه آشنایی هستی؟',
        description: 'این انتخاب‌ها کمک می‌کنند خودت را روشن‌تر معرفی کنی.',
        icon: Icons.favorite_border,
        children: [
          choices(
            'جنسیت',
            [
              (value: 0, title: 'مرد'),
              (value: 1, title: 'زن'),
              (value: 2, title: 'سایر'),
            ],
            gender,
            (v) => gender = v,
          ),
          choices(
            'وضعیت رابطه',
            [(value: 0, title: 'مجرد'), (value: 1, title: 'در رابطه')],
            marriage,
            (v) => marriage = v,
          ),
          choices(
            'هدف آشنایی',
            [
              for (final item in widget.setup.goals)
                (value: item['id'] as int, title: item['title'] as String),
            ],
            goal,
            (v) => goal = v,
          ),
        ],
      ),
      SetupStep(
        title: 'دنیای تو',
        description:
            'شغل، تحصیلات و مشخصات تکمیلی اختیاری‌اند. خودت انتخاب کن چه چیزهایی دیده شوند.',
        icon: Icons.work_outline,
        children: [
          field('job', 'عنوان شغل'),
          visibility('شغل', showJob, (v) => showJob = v),
          field('workplace', 'محل کار'),
          visibility('محل کار', showWorkplace, (v) => showWorkplace = v),
          field('education', 'تحصیلات'),
          visibility('تحصیلات', showEducation, (v) => showEducation = v),
          field('university', 'دانشگاه'),
          visibility('دانشگاه', showUniversity, (v) => showUniversity = v),
          field(
            'heightCm',
            'قد (سانتی‌متر)',
            keyboard: TextInputType.number,
            validator: (v) =>
                v == null ||
                    v.trim().isEmpty ||
                    (int.tryParse(v.trim()) ?? 0) > 0
                ? null
                : 'قد را با عدد مثبت وارد کنید.',
          ),
          field(
            'weightKg',
            'وزن (کیلوگرم)',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final number = double.tryParse(v);
              return number == null ||
                      number <= 0 ||
                      number > 999.99 ||
                      !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v.trim())
                  ? 'وزن مثبت با حداکثر دو رقم اعشار وارد کنید.'
                  : null;
            },
          ),
        ],
      ),
      SetupStep(
        title: 'کدام شهر زندگی می‌کنی؟',
        description:
            'استان و شهر را انتخاب کن، سپس موقعیت دقیق را روی نقشه مشخص کن.',
        icon: Icons.map_outlined,
        children: [
          LocationFields(
            value: location,
            enabled: !saving,
            onChanged: (v) => setState(() => location = v),
          ),
        ],
      ),
      SetupStep(
        title: 'چه چیزهایی تو را توصیف می‌کنند؟',
        description:
            'ویژگی‌ها و مشخصات خودت را انتخاب کن؛ هر زمان خواستی می‌توانی ویرایششان کنی.',
        icon: Icons.auto_awesome_outlined,
        children: [
          options('SelfTraits', 'ویژگی‌های من', [2]),
          options('Personality', 'شخصیت من', [1]),
          options('EyeColor', 'رنگ چشم', [5]),
          options('SkinColor', 'رنگ پوست', [6]),
        ],
      ),
      SetupStep(
        title: 'چه چیزهایی دوست داری؟',
        description: 'علاقه‌های واقعی‌ات، شروع خوبی برای یک گفت‌وگو هستند.',
        icon: Icons.interests_outlined,
        children: [
          options('Interests', 'علاقه‌مندی‌ها', [3]),
          field('bio', 'درباره من', lines: 4, maxLength: 1000),
        ],
      ),
      SetupStep(
        title: 'نقطه‌های مشترک',
        description:
            'زبان‌هایی که بلدی و ویژگی‌هایی که برایت ارزشمندند را انتخاب کن.',
        icon: Icons.translate_rounded,
        children: [
          options('Languages', 'زبان‌ها', [4]),
          options('PreferredPartnerTraits', 'ویژگی‌های فرد مورد علاقه', [1, 2]),
        ],
      ),
      const SetupStep(
        title: 'پروفایلت را با عکس کامل کن',
        description:
            'عکس‌های روشن و واضح انتخاب کن. تعداد عکس‌ها محدود نشده و افزودن یا حذف آن‌ها همان لحظه ذخیره می‌شود.',
        icon: Icons.add_photo_alternate_outlined,
        children: [PhotoGallery(category: 'users')],
      ),
      SetupStep(
        title: 'این پروفایل توست',
        description:
            'قبل از ذخیره یک بار مرور کن؛ برای اصلاح هر قسمت از دکمهٔ قبلی استفاده کن.',
        icon: Icons.check_circle_outline,
        children: [ProfileSummaryCard(profile: draft(), previewOnly: true)],
      ),
    ]),
  );
}
