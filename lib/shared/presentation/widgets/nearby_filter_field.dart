import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import '../../../features/locations/domain/nearby_filter.dart';
import '../../../features/locations/presentation/location_picker_page.dart';

class NearbyFilterField extends StatefulWidget {
  const NearbyFilterField({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowCompatibility = false,
  });
  final bool allowCompatibility;
  final NearbyFilter? value;
  final ValueChanged<NearbyFilter?> onChanged;
  @override
  State<NearbyFilterField> createState() => _NearbyFilterFieldState();
}

class _NearbyFilterFieldState extends State<NearbyFilterField> {
  bool busy = false;
  Future<void> locate() async {
    setState(() => busy = true);
    try {
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        throw PlatformException(
          code: 'unsupported',
          message: 'در این دستگاه، نقطه را روی نقشه انتخاب کن.',
        );
      }
      final point = await const MethodChannel(
        'ir.cafedate/location',
      ).invokeMapMethod<String, dynamic>('current');
      if (mounted && point != null)
        widget.onChanged(
          NearbyFilter(
            latitude: (point['latitude'] as num).toDouble(),
            longitude: (point['longitude'] as num).toDouble(),
            radiusKm: widget.value?.radiusKm ?? 5,
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is PlatformException
                  ? error.message ?? 'موقعیت دریافت نشد.'
                  : 'موقعیت دریافت نشد.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick() async {
    final point = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          initialPoint: widget.value == null
              ? null
              : LatLng(widget.value!.latitude, widget.value!.longitude),
        ),
      ),
    );
    if (mounted && point != null)
      widget.onChanged(
        NearbyFilter(
          latitude: point.latitude,
          longitude: point.longitude,
          radiusKm: widget.value?.radiusKm ?? 5,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('نزدیک‌ترین‌ها'),
      Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: busy ? null : locate,
            icon: const Icon(Icons.my_location),
            label: Text(busy ? 'دریافت موقعیت…' : 'موقعیت فعلی من'),
          ),
          TextButton.icon(
            onPressed: busy ? null : pick,
            icon: const Icon(Icons.map_outlined),
            label: const Text('انتخاب روی نقشه'),
          ),
        ],
      ),
      if (widget.value != null) ...[
        const Text(
          'ابتدا بازه انتخابی و سپس بازه‌های بعدی؛ فاصله مستقیم و تقریبی است.',
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final km in <double, String>{
              5: '۵ کیلومتر',
              10: '۱۰ کیلومتر',
              25: '۲۵ کیلومتر',
              50: '۵۰ کیلومتر',
              100: '۱۰۰ کیلومتر',
              200: '۲۰۰ کیلومتر',
            }.entries)
              ChoiceChip(
                label: Text(km.value),
                selected: widget.value!.radiusKm == km.key,
                onSelected: (_) =>
                    widget.onChanged(widget.value!.copyWith(radiusKm: km.key)),
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final item in {
              'farthest': 'دورترین در هر بازه',
              'nearest': 'نزدیک‌ترین',
              if (widget.allowCompatibility)
                'recommended': 'هم‌سلیقگی در هر بازه',
            }.entries)
              ChoiceChip(
                label: Text(item.value),
                selected: widget.value!.distanceOrder == item.key,
                onSelected: (_) => widget.onChanged(
                  widget.value!.copyWith(distanceOrder: item.key),
                ),
              ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('نمایش بازه‌های دورتر بعد از این محدوده'),
          value: widget.value!.includeBeyondRadius,
          onChanged: (value) => widget.onChanged(
            widget.value!.copyWith(includeBeyondRadius: value),
          ),
        ),
        TextButton(
          onPressed: () => widget.onChanged(null),
          child: const Text('حذف محدودیت فاصله'),
        ),
      ],
      const SizedBox(height: 12),
    ],
  );
}
