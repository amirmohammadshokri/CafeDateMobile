import '../../providers/venue_providers.dart';
import '../../../../shared/presentation/widgets/spaced_form_list.dart';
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
    appBar: AppBar(title: const Text('مکان من')),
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
  final form = GlobalKey<FormState>();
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
    if (!form.currentState!.validate()) return;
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
      }, exists: widget.place != null);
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
          controller: title,
          decoration: const InputDecoration(labelText: 'نام مکان'),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'نام مکان را وارد کنید' : null,
        ),
        TextFormField(
          controller: address,
          decoration: const InputDecoration(labelText: 'نشانی'),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'نشانی را وارد کنید' : null,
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
          ],
          onChanged: (v) => setState(() => type = v ?? 1),
        ),
        TextFormField(
          controller: phone,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'تلفن مکان'),
        ),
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
        const Text(
          'ساعت‌ها به وقت ایران هستند. ساعت پایان می‌تواند مربوط به بعد از نیمه‌شب باشد.',
        ),
        for (var index = 0; index < mobiles.length; index++)
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: mobiles[index],
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'شماره موبایل ${index + 1}',
                  ),
                  validator: (value) =>
                      !RegExp(r'^09[0-9]{9}$').hasMatch(value?.trim() ?? '')
                      ? 'شماره معتبر مثل 09123456789 وارد کنید.'
                      : mobiles
                                .where((m) => m.text.trim() == value!.trim())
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
        SwitchListTile(
          value: isClosed,
          title: const Text('تعطیلی دستی مکان'),
          onChanged: (v) => setState(() => isClosed = v),
        ),
        LocationFields(
          value: location,
          enabled: !saving,
          onChanged: (value) => setState(() => location = value),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'امکانات مکان',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ref
                    .watch(placeAdvantagesProvider)
                    .when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => TextButton(
                        onPressed: () =>
                            ref.invalidate(placeAdvantagesProvider),
                        child: const Text('دریافت امکانات؛ تلاش دوباره'),
                      ),
                      data: (items) => items.isEmpty
                          ? const Text(
                              'هنوز امکاناتی توسط مدیر تعریف نشده است.',
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final item in items)
                                  FilterChip(
                                    label: Text(item['title'] as String),
                                    selected: advantageIds.contains(
                                      item['publicId'],
                                    ),
                                    onSelected: saving
                                        ? null
                                        : (selected) => setState(() {
                                            final id =
                                                item['publicId'] as String;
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
          ),
        ),
        PhotoGallery(category: 'appointment-places'),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(saving ? 'در حال ذخیره...' : 'ذخیره'),
        ),
      ],
    ),
  );
}
