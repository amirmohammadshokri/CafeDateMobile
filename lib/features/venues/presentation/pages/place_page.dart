import 'package:go_router/go_router.dart';
import '../../providers/venue_providers.dart';
import '../../../../shared/presentation/widgets/setup_wizard.dart';
import '../../../locations/domain/location_selection.dart';
import '../../../locations/presentation/location_fields.dart';
import '../../../photos/presentation/widgets/photo_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/place_providers.dart';

class PlacePage extends ConsumerWidget {
  const PlacePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: const Text('مکان من'),
      leading: IconButton(
        tooltip: 'بازگشت به خانه',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/home'),
      ),
    ),
    body: ref
        .watch(ownPlaceProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(ownPlaceProvider),
              child: const Text('دریافت اطلاعات ناموفق بود؛ تلاش دوباره'),
            ),
          ),
          data: (place) => PlaceForm(place: place),
        ),
  );
}

class PlaceForm extends ConsumerStatefulWidget {
  const PlaceForm({super.key, required this.place});
  final Map<String, dynamic>? place;
  @override
  ConsumerState<PlaceForm> createState() => _PlaceFormState();
}

class _PlaceFormState extends ConsumerState<PlaceForm> {
  late bool exists;
  late final TextEditingController title, address, phone;
  String? failure;
  late LocationSelection location;
  late Set<String> advantageIds;
  TimeOfDay? opening, closing;
  final mobiles = <TextEditingController>[];
  int type = 1;
  bool isClosed = false, saving = false;
  @override
  void initState() {
    super.initState();
    final p = widget.place;
    exists = p != null;
    advantageIds = (p?['advantagePublicIds'] as List? ?? [])
        .cast<String>()
        .toSet();
    location = LocationSelection.fromJson(p);
    title = TextEditingController(text: p?['title'] as String?);
    address = TextEditingController(text: p?['address'] as String?);
    phone = TextEditingController(text: p?['businessPhone'] as String?);
    type = p?['placeType'] as int? ?? 1;
    isClosed = p?['isManuallyClosed'] as bool? ?? false;
    TimeOfDay? parse(dynamic value) {
      final parts = value?.toString().split(':');
      if (parts == null || parts.length < 2) return null;
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }

    opening = parse(p?['openingTime']);
    closing = parse(p?['closingTime']);
    if (opening == closing) {
      opening = null;
      closing = null;
    }
    for (final number in p?['mobilePhones'] as List? ?? []) {
      mobiles.add(TextEditingController(text: number as String));
    }
  }

  @override
  void dispose() {
    for (final mobile in mobiles) {
      mobile.dispose();
    }
    title.dispose();
    address.dispose();
    phone.dispose();
    super.dispose();
  }

  String clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';
  Widget timeField(
    String label,
    TimeOfDay? value,
    ValueChanged<TimeOfDay> changed,
  ) => TextFormField(
    key: ValueKey('$label/$value'),
    readOnly: true,
    initialValue: value == null ? '' : clock(value).substring(0, 5),
    textDirection: TextDirection.ltr,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: const Icon(Icons.access_time),
    ),
    validator: (_) => value == null
        ? 'ساعت را انتخاب کنید.'
        : opening == closing
        ? 'ساعت باز و بسته‌شدن باید متفاوت باشد.'
        : null,
    onTap: saving
        ? null
        : () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: value ?? const TimeOfDay(hour: 9, minute: 0),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(alwaysUse24HourFormat: true),
                child: child!,
              ),
            );
            if (picked != null && mounted) setState(() => changed(picked));
          },
  );
  Future<void> save() async {
    if (opening == null ||
        closing == null ||
        !location.isComplete ||
        title.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      setState(
        () => failure = 'اطلاعات ضروری مکان را در مراحل قبل تکمیل کنید.',
      );
      return;
    }
    setState(() {
      saving = true;
      failure = null;
    });
    try {
      await ref.read(placeRepositoryProvider).save({
        'advantagePublicIds': advantageIds.toList(),
        'openingTime': clock(opening!),
        'closingTime': clock(closing!),
        'mobilePhones': mobiles.map((m) => m.text.trim()).toList(),
        'placeType': type,
        ...location.toJson(),
        'title': title.text.trim(),
        'address': address.text.trim(),
        'businessPhone': phone.text.trim().isEmpty ? null : phone.text.trim(),
        'isClosed': isClosed,
      }, exists: exists);
      exists = true;
      if (mounted) context.go('/home?section=advertising');
      ref.invalidate(ownPlaceProvider);
      ref.invalidate(venueListProvider);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('اطلاعات مکان ذخیره شد.')));
    } catch (error) {
      if (mounted) setState(() => failure = mapException(error).message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SetupWizard(
    saving: saving,
    error: failure,
    onSave: save,
    onStepChanged: () => setState(() {}),
    saveLabel: 'ذخیره اطلاعات مکان',
    steps: [
      SetupStep(
        title: 'مکانت را معرفی کن',
        description:
            'نام و نوع مکان را مشخص کن تا کاربران راحت‌تر پیدایت کنند.',
        icon: Icons.storefront_outlined,
        children: [
          TextFormField(
            controller: title,
            enabled: !saving,
            decoration: const InputDecoration(labelText: 'نام مکان'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'نام مکان را وارد کنید.' : null,
          ),
          DropdownButtonFormField<int>(
            initialValue: type,
            decoration: const InputDecoration(labelText: 'نوع مکان'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('کافه')),
              DropdownMenuItem(value: 2, child: Text('سینما')),
              DropdownMenuItem(value: 3, child: Text('رستوران')),
              DropdownMenuItem(value: 4, child: Text('کافه بازی')),
              DropdownMenuItem(value: 5, child: Text('کافه رستوران')),
              DropdownMenuItem(value: 6, child: Text('شهربازی')),
              DropdownMenuItem(value: 7, child: Text('فضای اختصاصی')),
              DropdownMenuItem(value: 8, child: Text('مجموعه تفریحی')),
            ],
            onChanged: saving ? null : (v) => setState(() => type = v ?? 1),
          ),
        ],
      ),
      SetupStep(
        title: 'آدرس دقیق مکان',
        description:
            'استان و شهر را انتخاب کن و سپس روی نقطهٔ دقیق مکان در نقشه بزن.',
        icon: Icons.map_outlined,
        children: [
          TextFormField(
            controller: address,
            enabled: !saving,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'نشانی کامل'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'نشانی را وارد کنید.' : null,
          ),
          LocationFields(
            value: location,
            enabled: !saving,
            onChanged: (v) => setState(() => location = v),
          ),
        ],
      ),
      SetupStep(
        title: 'چه ساعتی باز هستی؟',
        description:
            'ساعت کاری به وقت ایران است؛ زمان پایان می‌تواند پس از نیمه‌شب باشد.',
        icon: Icons.access_time,
        children: [
          Row(
            children: [
              Expanded(
                child: timeField('ساعت بازشدن', opening, (v) => opening = v),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: timeField('ساعت بسته‌شدن', closing, (v) => closing = v),
              ),
            ],
          ),
          SwitchListTile.adaptive(
            title: const Text('تعطیلی دستی مکان'),
            subtitle: const Text(
              'با فعال‌کردن این گزینه، مکان فعلاً بسته نمایش داده می‌شود.',
            ),
            value: isClosed,
            onChanged: saving ? null : (v) => setState(() => isClosed = v),
          ),
          TextFormField(
            controller: phone,
            enabled: !saving,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'تلفن ثابت مکان'),
          ),
          for (var index = 0; index < mobiles.length; index++)
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: ObjectKey(mobiles[index]),
                    controller: mobiles[index],
                    enabled: !saving,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: 'موبایل ${index + 1}',
                    ),
                    validator: (v) =>
                        !RegExp(r'^09[0-9]{9}$').hasMatch(v?.trim() ?? '')
                        ? 'شماره موبایل معتبر وارد کنید.'
                        : mobiles
                                  .where((m) => m.text.trim() == v!.trim())
                                  .length >
                              1
                        ? 'شماره تکراری است.'
                        : null,
                  ),
                ),
                IconButton(
                  onPressed: saving
                      ? null
                      : () => setState(() {
                          final removed = mobiles.removeAt(index);
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => removed.dispose(),
                          );
                        }),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
          if (mobiles.length < 3)
            OutlinedButton.icon(
              onPressed: saving
                  ? null
                  : () => setState(() => mobiles.add(TextEditingController())),
              icon: const Icon(Icons.add_call),
              label: const Text('افزودن شماره موبایل'),
            ),
        ],
      ),
      SetupStep(
        title: 'امکانات مکانت چیست؟',
        description: 'فقط امکاناتی را انتخاب کن که در این مکان ارائه می‌شوند.',
        icon: Icons.checklist_rounded,
        children: [
          ref
              .watch(placeAdvantagesProvider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(placeAdvantagesProvider),
                  child: const Text('دریافت امکانات؛ تلاش دوباره'),
                ),
                data: (items) => Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  children: [
                    for (final item in items)
                      FilterChip(
                        label: Text(item['title'] as String),
                        selected: advantageIds.contains(item['publicId']),
                        onSelected: saving
                            ? null
                            : (selected) => setState(() {
                                final id = item['publicId'] as String;
                                if (selected) {
                                  advantageIds.add(id);
                                } else {
                                  advantageIds.remove(id);
                                }
                              }),
                      ),
                  ],
                ),
              ),
        ],
      ),
      const SetupStep(
        title: 'فضای مکان را نشان بده',
        description:
            'با چند عکس روشن از فضا و ورودی، انتخاب را برای مهمان‌ها راحت‌تر کن. تغییر عکس‌ها بلافاصله ذخیره می‌شود.',
        icon: Icons.add_photo_alternate_outlined,
        children: [PhotoGallery(category: 'appointment-places')],
      ),
      SetupStep(
        title: 'برای معرفی آماده‌ای؟',
        description:
            'این اطلاعات در فهرست مکان‌ها نمایش داده می‌شود. قبل از ذخیره یک بار مرور کن.',
        icon: Icons.task_alt_rounded,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.storefront, size: 52),
                  const SizedBox(height: 18),
                  Text(
                    title.text,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(address.text),
                  const SizedBox(height: 14),
                  Text(
                    opening == null || closing == null
                        ? 'ساعت کاری انتخاب نشده'
                        : 'ساعت کاری: ${clock(opening!).substring(0, 5)} تا ${clock(closing!).substring(0, 5)}',
                  ),
                  if (isClosed) const Text('فعلاً بسته است'),
                  if (phone.text.isNotEmpty)
                    Text(phone.text, textDirection: TextDirection.ltr),
                  for (final mobile in mobiles)
                    Text(mobile.text, textDirection: TextDirection.ltr),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item
                          in ref.watch(placeAdvantagesProvider).asData?.value ??
                              <Map<String, dynamic>>[])
                        if (advantageIds.contains(item['publicId']))
                          Chip(label: Text(item['title'] as String)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
