import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/location_providers.dart';

class LocationsPage extends ConsumerStatefulWidget {
  const LocationsPage({super.key});
  @override
  ConsumerState<LocationsPage> createState() => _LocationsPageState();
}

class _LocationsPageState extends ConsumerState<LocationsPage> {
  String? provinceId;
  @override
  Widget build(BuildContext context) {
    final provinces = ref.watch(provincesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('استان و شهر')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: provinces.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('دریافت استان‌ها ممکن نشد.'),
                TextButton(
                  onPressed: () => ref.invalidate(provincesProvider),
                  child: const Text('تلاش دوباره'),
                ),
              ],
            ),
          ),
          data: (items) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: provinceId,
                decoration: const InputDecoration(labelText: 'استان'),
                items: items
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.publicId,
                        child: Text(item.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => provinceId = value),
              ),
              const SizedBox(height: 16),
              if (provinceId != null)
                Expanded(
                  child: ref
                      .watch(citiesProvider(provinceId!))
                      .when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, _) => Center(
                          child: TextButton(
                            onPressed: () =>
                                ref.invalidate(citiesProvider(provinceId!)),
                            child: const Text(
                              'دریافت شهرها ناموفق بود؛ تلاش دوباره',
                            ),
                          ),
                        ),
                        data: (cities) => ListView.builder(
                          itemCount: cities.length,
                          itemBuilder: (_, index) =>
                              ListTile(title: Text(cities[index].name)),
                        ),
                      ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
