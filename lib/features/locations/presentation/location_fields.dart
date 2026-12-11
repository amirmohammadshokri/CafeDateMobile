import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../domain/location_selection.dart';
import '../providers/location_providers.dart';
import 'location_picker_page.dart';

class LocationFields extends ConsumerWidget {
  const LocationFields({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  final LocationSelection value;
  final ValueChanged<LocationSelection> onChanged;
  final bool enabled;
  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) => FormField<LocationSelection>(
    key: ValueKey(
      '${value.provincePublicId}/${value.cityPublicId}/${value.latitude}/${value.longitude}',
    ),
    initialValue: value,
    validator: (_) =>
        value.isComplete ? null : 'استان، شهر و نقطهٔ روی نقشه را انتخاب کنید.',
    builder: (field) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            const Text(
              'موقعیت مکانی',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            ref
                .watch(provincesProvider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(provincesProvider),
                    child: const Text('دریافت استان‌ها؛ تلاش دوباره'),
                  ),
                  data: (items) => DropdownButtonFormField<String>(
                    initialValue:
                        items.any((p) => p.publicId == value.provincePublicId)
                        ? value.provincePublicId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'استان'),
                    items: items
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.publicId,
                            child: Text(p.name),
                          ),
                        )
                        .toList(),
                    validator: (v) =>
                        v == null ? 'استان را انتخاب کنید.' : null,
                    onChanged: !enabled
                        ? null
                        : (v) =>
                              onChanged(LocationSelection(provincePublicId: v)),
                  ),
                ),
            if (value.provincePublicId == null)
              DropdownButtonFormField<String>(
                items: const [],
                onChanged: null,
                decoration: const InputDecoration(
                  labelText: 'شهر',
                  hintText: 'ابتدا استان را انتخاب کنید',
                ),
              )
            else
              ref
                  .watch(citiesProvider(value.provincePublicId!))
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(
                        citiesProvider(value.provincePublicId!),
                      ),
                      child: const Text('دریافت شهرها؛ تلاش دوباره'),
                    ),
                    data: (items) => DropdownButtonFormField<String>(
                      initialValue:
                          items.any((c) => c.publicId == value.cityPublicId)
                          ? value.cityPublicId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'شهر'),
                      items: items
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.publicId,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      validator: (v) =>
                          v == null ? 'شهر را انتخاب کنید.' : null,
                      onChanged: !enabled
                          ? null
                          : (v) => onChanged(
                              LocationSelection(
                                provincePublicId: value.provincePublicId,
                                cityPublicId: v,
                              ),
                            ),
                    ),
                  ),
            OutlinedButton.icon(
              icon: const Icon(Icons.map_outlined),
              label: const Text('انتخاب نقطه روی نقشه'),
              onPressed: !enabled || value.cityPublicId == null
                  ? null
                  : () async {
                      final point = await Navigator.of(context).push<LatLng>(
                        MaterialPageRoute(
                          builder: (_) => LocationPickerPage(
                            cityName: ref
                                .read(citiesProvider(value.provincePublicId!))
                                .asData
                                ?.value
                                .where((c) => c.publicId == value.cityPublicId)
                                .firstOrNull
                                ?.name,
                            provinceName: ref
                                .read(provincesProvider)
                                .asData
                                ?.value
                                .where(
                                  (p) => p.publicId == value.provincePublicId,
                                )
                                .firstOrNull
                                ?.name,
                            initialPoint:
                                value.latitude != null &&
                                    value.longitude != null
                                ? LatLng(value.latitude!, value.longitude!)
                                : null,
                          ),
                        ),
                      );
                      if (point != null && context.mounted)
                        onChanged(
                          LocationSelection(
                            provincePublicId: value.provincePublicId,
                            cityPublicId: value.cityPublicId,
                            latitude: double.parse(
                              point.latitude.toStringAsFixed(6),
                            ),
                            longitude: double.parse(
                              point.longitude.toStringAsFixed(6),
                            ),
                          ),
                        );
                    },
            ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'عرض جغرافیایی',
                    ),
                    child: Text(
                      value.latitude?.toStringAsFixed(6) ?? '—',
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
                Expanded(
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'طول جغرافیایی',
                    ),
                    child: Text(
                      value.longitude?.toStringAsFixed(6) ?? '—',
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
              ],
            ),
            if (field.hasError)
              Text(
                field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
  );
}
