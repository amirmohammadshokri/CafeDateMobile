import '../../../locations/domain/nearby_filter.dart';
import '../../../../shared/presentation/widgets/nearby_filter_field.dart';
import '../../../../shared/presentation/widgets/subscription_filter_badges.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../locations/providers/location_providers.dart';
import '../../domain/discovery_filters.dart';
import '../../providers/profile_providers.dart';
import '../../../services/service_support.dart';

class DiscoveryFilterSheet extends ConsumerStatefulWidget {
  const DiscoveryFilterSheet({super.key, required this.initial});
  final DiscoveryFilters initial;
  @override
  ConsumerState<DiscoveryFilterSheet> createState() =>
      _DiscoveryFilterSheetState();
}

class _DiscoveryFilterSheetState extends ConsumerState<DiscoveryFilterSheet> {
  late bool limitAge, onlyPhoto, onlyShared;
  late RangeValues age;
  NearbyFilter? nearby;
  int? gender, goal, plan;
  String? province, city, interest, language;
  @override
  void initState() {
    super.initState();
    final filters = widget.initial;
    limitAge = filters.minAge != null || filters.maxAge != null;
    age = RangeValues(
      (filters.minAge ?? 18).toDouble(),
      (filters.maxAge ?? 80).toDouble(),
    );
    onlyPhoto = filters.onlyWithPhoto;
    onlyShared = filters.onlySharedInterests;
    nearby = filters.nearby;
    gender = filters.gender;
    goal = filters.goal;
    plan = filters.planCode;
    province = filters.provinceId;
    city = filters.cityId;
    interest = filters.interestId;
    language = filters.languageId;
  }

  Widget choice<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> changed,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<T>(
      key: ValueKey('$label/$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem<T>(value: null, child: const Text('همه')),
        ...items,
      ],
      onChanged: changed,
    ),
  );
  void apply() => Navigator.pop(
    context,
    DiscoveryFilters(
      search: widget.initial.search,
      nearby: nearby,
      minAge: limitAge ? age.start.round() : null,
      maxAge: limitAge ? age.end.round() : null,
      gender: gender,
      provinceId: province,
      cityId: city,
      goal: goal,
      planCode: plan,
      interestId: interest,
      languageId: language,
      onlyWithPhoto: onlyPhoto,
      onlySharedInterests: onlyShared,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final provinces = ref.watch(provincesProvider);
    final cities = province == null
        ? null
        : ref.watch(citiesProvider(province!));
    final setup = ref.watch(profileSetupProvider);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .87,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'فیلترهای کشف',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, const DiscoveryFilters()),
                    child: const Text('پاک‌کردن'),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: 'بستن',
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('محدودکردن بازهٔ سن'),
                    value: limitAge,
                    onChanged: (value) => setState(() => limitAge = value),
                  ),
                  if (limitAge) ...[
                    Text(
                      '${formatPersianNumber(age.start.round())} تا ${formatPersianNumber(age.end.round())} سال',
                    ),
                    RangeSlider(
                      values: age,
                      min: 18,
                      max: 100,
                      divisions: 82,
                      labels: RangeLabels(
                        formatPersianNumber(age.start.round()),
                        formatPersianNumber(age.end.round()),
                      ),
                      onChanged: (value) => setState(() => age = value),
                    ),
                  ],
                  NearbyFilterField(
                    allowCompatibility: true,
                    value: nearby,
                    onChanged: (value) => setState(() => nearby = value),
                  ),
                  choice<int>('جنسیت', gender, const [
                    DropdownMenuItem(value: 0, child: Text('مرد')),
                    DropdownMenuItem(value: 1, child: Text('زن')),
                    DropdownMenuItem(value: 2, child: Text('سایر')),
                  ], (value) => setState(() => gender = value)),
                  SubscriptionFilterBadges(
                    value: plan,
                    onChanged: (value) => setState(() => plan = value),
                  ),
                  if (provinces.isLoading) const LinearProgressIndicator(),
                  if (provinces.hasError)
                    TextButton(
                      onPressed: () => ref.invalidate(provincesProvider),
                      child: const Text('دریافت استان‌ها؛ تلاش دوباره'),
                    ),
                  if (provinces.hasValue)
                    choice<String>(
                      'استان',
                      province,
                      [
                        for (final item in provinces.asData!.value)
                          DropdownMenuItem(
                            value: item.publicId,
                            child: Text(item.name),
                          ),
                      ],
                      (value) => setState(() {
                        province = value;
                        city = null;
                      }),
                    ),
                  if (cities?.isLoading == true)
                    const LinearProgressIndicator(),
                  if (cities?.hasError == true)
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(citiesProvider(province!)),
                      child: const Text('دریافت شهرها؛ تلاش دوباره'),
                    ),
                  if (cities?.hasValue == true)
                    choice<String>('شهر', city, [
                      for (final item in cities!.asData!.value)
                        DropdownMenuItem(
                          value: item.publicId,
                          child: Text(item.name),
                        ),
                    ], (value) => setState(() => city = value)),
                  choice<int>('هدف آشنایی', goal, const [
                    DropdownMenuItem(value: 1, child: Text('آشنایی')),
                    DropdownMenuItem(value: 2, child: Text('همکاری')),
                    DropdownMenuItem(value: 3, child: Text('رابطه بلندمدت')),
                    DropdownMenuItem(value: 4, child: Text('تفریحی')),
                    DropdownMenuItem(value: 5, child: Text('همسر زندگی')),
                    DropdownMenuItem(value: 6, child: Text('دوستی ساده')),
                  ], (value) => setState(() => goal = value)),
                  if (setup.hasValue) ...[
                    choice<String>('علاقه‌مندی', interest, [
                      for (final item in setup.asData!.value.options.where(
                        (option) => option.type == 3,
                      ))
                        DropdownMenuItem(
                          value: item.publicId,
                          child: Text(item.title),
                        ),
                    ], (value) => setState(() => interest = value)),
                    choice<String>('زبان', language, [
                      for (final item in setup.asData!.value.options.where(
                        (option) => option.type == 4,
                      ))
                        DropdownMenuItem(
                          value: item.publicId,
                          child: Text(item.title),
                        ),
                    ], (value) => setState(() => language = value)),
                  ],
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('فقط پروفایل‌های دارای عکس'),
                    value: onlyPhoto,
                    onChanged: (value) => setState(() => onlyPhoto = value!),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'فقط افراد دارای علایق یا ویژگی‌های مشترک',
                    ),
                    value: onlyShared,
                    onChanged: (value) => setState(() => onlyShared = value!),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: apply,
                  child: const Text('اعمال فیلترها'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
