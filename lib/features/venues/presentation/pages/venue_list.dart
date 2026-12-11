import '../../../locations/providers/location_providers.dart';
import 'venue_photos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/venue_providers.dart';

class VenueList extends ConsumerStatefulWidget {
  const VenueList({super.key});
  @override
  ConsumerState<VenueList> createState() => _VenueListState();
}

class _VenueListState extends ConsumerState<VenueList> {
  String search = '';
  String? provincePublicId, cityPublicId;
  int skip = 0;
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = (
      search: search,
      skip: skip,
      provincePublicId: provincePublicId,
      cityPublicId: cityPublicId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ref
            .watch(provincesProvider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(provincesProvider),
                child: const Text('دریافت استان‌ها؛ تلاش دوباره'),
              ),
              data: (items) => DropdownButtonFormField<String>(
                key: ValueKey('province/$provincePublicId'),
                initialValue: provincePublicId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'استان',
                  hintText: 'همه استان‌ها',
                ),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('همه استان‌ها'),
                  ),
                  for (final item in items)
                    DropdownMenuItem(
                      value: item.publicId,
                      child: Text(item.name),
                    ),
                ],
                onChanged: (value) => setState(() {
                  provincePublicId = value;
                  cityPublicId = null;
                  skip = 0;
                }),
              ),
            ),
        const SizedBox(height: 16),
        if (provincePublicId != null) ...[
          ref
              .watch(citiesProvider(provincePublicId!))
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () =>
                      ref.invalidate(citiesProvider(provincePublicId!)),
                  child: const Text('دریافت شهرها؛ تلاش دوباره'),
                ),
                data: (items) => DropdownButtonFormField<String>(
                  key: ValueKey('city/$provincePublicId/$cityPublicId'),
                  initialValue: cityPublicId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'شهر',
                    hintText: 'همه شهرهای استان',
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('همه شهرهای استان'),
                    ),
                    for (final item in items)
                      DropdownMenuItem(
                        value: item.publicId,
                        child: Text(item.name),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    cityPublicId = value;
                    skip = 0;
                  }),
                ),
              ),
          const SizedBox(height: 16),
        ],
        if (provincePublicId != null || search.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() {
              provincePublicId = null;
              cityPublicId = null;
              search = '';
              input.clear();
              skip = 0;
            }),
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('پاک‌کردن فیلترها'),
          ),
        TextField(
          controller: input,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'جست‌وجوی مکان',
            suffixIcon: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => setState(() {
                search = input.text.trim();
                skip = 0;
              }),
            ),
          ),
          onSubmitted: (value) => setState(() {
            search = value.trim();
            skip = 0;
          }),
        ),
        const SizedBox(height: 16),
        ref
            .watch(venueListProvider(query))
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Column(
                children: [
                  Text(mapException(error).message),
                  TextButton(
                    onPressed: () => ref.invalidate(venueListProvider(query)),
                    child: const Text('تلاش دوباره'),
                  ),
                ],
              ),
              data: (page) {
                final items = (page['items'] as List)
                    .cast<Map<String, dynamic>>();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('${page['totalCount']} مکان')),
                        IconButton(
                          onPressed: () =>
                              ref.invalidate(venueListProvider(query)),
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'مکانی پیدا نشد.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final place in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _VenueCard(place),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: skip == 0
                              ? null
                              : () => setState(() => skip -= 20),
                          child: const Text('قبلی'),
                        ),
                        TextButton(
                          onPressed: page['hasNext'] == true
                              ? () => setState(() => skip += 20)
                              : null,
                          child: const Text('بعدی'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
      ],
    );
  }
}

class _VenueCard extends StatelessWidget {
  const _VenueCard(this.place);
  final Map<String, dynamic> place;
  @override
  Widget build(BuildContext context) {
    const types = {
      1: 'کافه',
      2: 'سینما',
      3: 'رستوران',
      4: 'کافه بازی',
      5: 'کافه رستوران',
    };
    final facilities = (place['advantages'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VenuePhotos(
              key: ValueKey(place['publicId']),
              placePublicId: place['publicId'] as String,
              photos: (place['photoPublicIds'] as List? ?? []).cast<String>(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.storefront_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    place['title'] as String,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${types[place['placeType']] ?? 'مکان قرار'} • ${place['provinceName'] ?? ''}، ${place['cityName'] ?? ''}',
            ),
            const SizedBox(height: 12),
            Text(place['address'] as String),
            if (place['openingTime'] != null && place['closingTime'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  place['openingTime'] == place['closingTime']
                      ? 'ساعت کاری هنوز تکمیل نشده'
                      : 'ساعت کاری: ${place['openingTime'].toString().substring(0, 5)} تا ${place['closingTime'].toString().substring(0, 5)} (به وقت ایران)',
                ),
              ),
            for (final number
                in (place['mobilePhones'] as List? ?? []).cast<String>())
              TextButton.icon(
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: number)),
                icon: const Icon(Icons.phone_android),
                label: Text(number, textDirection: TextDirection.ltr),
              ),
            if (place['isClosed'] == true)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'مکان فعلاً بسته است',
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            if (facilities.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in facilities)
                    Chip(label: Text(item['title'] as String)),
                ],
              ),
            ],
            if ((place['businessPhone'] as String?)?.isNotEmpty == true)
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri(scheme: 'tel', path: place['businessPhone'] as String),
                ),
                icon: const Icon(Icons.phone_outlined),
                label: Text(place['businessPhone'] as String),
              ),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(
                  'https://www.openstreetmap.org/?mlat=${place['latitude']}&mlon=${place['longitude']}#map=17/${place['latitude']}/${place['longitude']}',
                ),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.map_outlined),
              label: const Text('نمایش روی نقشه'),
            ),
          ],
        ),
      ),
    );
  }
}
