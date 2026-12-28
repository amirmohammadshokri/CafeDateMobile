import '../../../../shared/presentation/widgets/approximate_distance.dart';
import '../../../locations/domain/nearby_filter.dart';
import '../../../../shared/presentation/widgets/nearby_filter_field.dart';
import '../../../services/booking_page.dart';
import 'package:flutter_map/flutter_map.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../locations/presentation/location_picker_page.dart';
import 'package:latlong2/latlong.dart';
import '../../../locations/providers/location_providers.dart';
import 'venue_photos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../providers/venue_providers.dart';

class VenueList extends ConsumerStatefulWidget {
  const VenueList({super.key, this.forDating = true, this.initialSearch = ''});
  final bool forDating;
  final String initialSearch;
  @override
  ConsumerState<VenueList> createState() => _VenueListState();
}

class _VenueListState extends ConsumerState<VenueList> {
  String search = '';
  NearbyFilter? nearby;
  @override
  void initState() {
    super.initState();
    search = widget.initialSearch;
    input.text = search;
  }

  String? provincePublicId, cityPublicId;
  int? placeType, visitNumber, guests;
  String? occasionPublicId;
  int skip = 0;
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit() => setState(() {
    search = input.text.trim();
    skip = 0;
  });
  @override
  Widget build(BuildContext context) {
    final query = (
      search: search,
      skip: skip,
      provincePublicId: provincePublicId,
      cityPublicId: cityPublicId,
      placeType: placeType,
      visitNumber: widget.forDating ? visitNumber : null,
      occasionPublicId: occasionPublicId,
      guests: guests,
      nearby: nearby,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: input,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            hintText: widget.forDating
                ? 'جست‌وجوی مکان مناسب قرار…'
                : 'جست‌وجوی مکان برای برنامهٔ تو…',
            suffixIcon: IconButton(
              onPressed: submit,
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in const <int?, String>{
                null: 'همه',
                1: 'کافه',
                3: 'رستوران',
                2: 'سینما',
                4: 'کافه بازی',
                5: 'کافه رستوران',
                6: 'شهربازی',
                7: 'فضای اختصاصی',
                8: 'مجموعه تفریحی',
              }.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: placeType == entry.key,
                    onSelected: (_) => setState(() {
                      placeType = entry.key;
                      skip = 0;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ref
            .watch(venueOccasionsProvider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(venueOccasionsProvider),
                child: const Text('دریافت دسته‌بندی برنامه‌ها؛ تلاش دوباره'),
              ),
              data: (items) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.forDating
                        ? 'نوع برنامهٔ قرار'
                        : 'برای چه برنامه‌ای مکان می‌خواهی؟',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('همه برنامه‌ها'),
                        selected: occasionPublicId == null,
                        onSelected: (_) => setState(() {
                          occasionPublicId = null;
                          skip = 0;
                        }),
                      ),
                      for (final item in items.where(
                        (item) => widget.forDating || item['dateStage'] == null,
                      ))
                        ChoiceChip(
                          label: Text(item['title'] as String),
                          selected: occasionPublicId == item['publicId'],
                          onSelected: (_) => setState(() {
                            occasionPublicId = item['publicId'] as String;
                            skip = 0;
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: guests,
          decoration: const InputDecoration(labelText: 'ظرفیت موردنیاز'),
          items: const [
            DropdownMenuItem(value: null, child: Text('هر تعداد')),
            DropdownMenuItem(value: 2, child: Text('۲ نفر')),
            DropdownMenuItem(value: 5, child: Text('۵ نفر')),
            DropdownMenuItem(value: 10, child: Text('۱۰ نفر')),
            DropdownMenuItem(value: 20, child: Text('۲۰ نفر')),
            DropdownMenuItem(value: 50, child: Text('۵۰ نفر')),
          ],
          key: ValueKey('guests/$guests'),
          onChanged: (value) => setState(() {
            guests = value;
            skip = 0;
          }),
        ),
        const SizedBox(height: 16),
        if (widget.forDating) ...[
          const Text(
            'آفر بر اساس مرحله مراجعه',
            style: TextStyle(color: CafeColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final entry in const <int?, String>{
                  null: 'همه',
                  1: 'قرار اول',
                  2: 'قرار دوم',
                  3: 'قرار سوم',
                }.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: visitNumber == entry.key,
                      onSelected: (_) => setState(() {
                        visitNumber = entry.key;
                        skip = 0;
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        NearbyFilterField(
          value: nearby,
          onChanged: (value) => setState(() {
            nearby = value;
            skip = 0;
          }),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            provincePublicId == null
                ? 'فیلتر استان و شهر'
                : 'فیلتر مکانی انتخاب شده',
          ),
          leading: const Icon(Icons.tune_outlined, color: CafeColors.accent),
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
                    decoration: const InputDecoration(labelText: 'استان'),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('همه استان‌ها'),
                      ),
                      for (final p in items)
                        DropdownMenuItem(
                          value: p.publicId,
                          child: Text(p.name),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      provincePublicId = value;
                      cityPublicId = null;
                      skip = 0;
                    }),
                  ),
                ),
            if (provincePublicId != null) ...[
              const SizedBox(height: 12),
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
                      decoration: const InputDecoration(labelText: 'شهر'),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('همه شهرهای استان'),
                        ),
                        for (final c in items)
                          DropdownMenuItem(
                            value: c.publicId,
                            child: Text(c.name),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        cityPublicId = value;
                        skip = 0;
                      }),
                    ),
                  ),
            ],
            const SizedBox(height: 12),
          ],
        ),
        if (provincePublicId != null ||
            placeType != null ||
            visitNumber != null ||
            nearby != null ||
            occasionPublicId != null ||
            guests != null ||
            search.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() {
              provincePublicId = null;
              cityPublicId = null;
              placeType = null;
              visitNumber = null;
              occasionPublicId = null;
              guests = null;
              nearby = null;
              search = '';
              input.clear();
              skip = 0;
            }),
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('پاک‌کردن فیلترها'),
          ),
        const SizedBox(height: 12),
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
                        OutlinedButton.icon(
                          onPressed: items.isEmpty
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => _VenueMap(places: items),
                                  ),
                                ),
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('نمای نقشه'),
                        ),
                        IconButton(
                          onPressed: () =>
                              ref.invalidate(venueListProvider(query)),
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'مکانی با این فیلترها پیدا نشد.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (final place in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: _VenueCard(place, selectedVisit: visitNumber),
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

class _VenueMap extends StatelessWidget {
  const _VenueMap({required this.places});
  final List<Map<String, dynamic>> places;
  @override
  Widget build(BuildContext context) {
    final points = places
        .map(
          (p) => LatLng(
            (p['latitude'] as num).toDouble(),
            (p['longitude'] as num).toDouble(),
          ),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('نقشه نتایج این صفحه')),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: points.first,
          initialZoom: 12,
          initialCameraFit: CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(50),
            maxZoom: 15,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'ir.cafedate.cafe_date_mobile',
          ),
          MarkerLayer(
            markers: [
              for (var i = 0; i < places.length; i++)
                Marker(
                  point: points[i],
                  width: 48,
                  height: 48,
                  child: IconButton(
                    tooltip: places[i]['title'] as String,
                    onPressed: () => _VenueCard(places[i]).details(context),
                    icon: const Icon(
                      Icons.location_on,
                      color: CafeColors.accent,
                      size: 40,
                    ),
                  ),
                ),
            ],
          ),
          RichAttributionWidget(
            attributions: [
              TextSourceAttribution(
                'OpenStreetMap contributors',
                onTap: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VenueCard extends StatelessWidget {
  const _VenueCard(this.place, {this.selectedVisit});
  final Map<String, dynamic> place;
  final int? selectedVisit;
  static const types = {
    1: 'کافه',
    2: 'سینما',
    3: 'رستوران',
    4: 'کافه بازی',
    5: 'کافه رستوران',
  };
  List<Map<String, dynamic>> get allOffers => (place['offers'] as List? ?? [])
      .cast<Map<String, dynamic>>()
      .where((o) => o['isActive'] == true)
      .toList();
  List<Map<String, dynamic>> get offers => selectedVisit == null
      ? allOffers
      : allOffers
            .where(
              (offer) =>
                  offer['visitNumber'] == null ||
                  offer['visitNumber'] == selectedVisit,
            )
            .toList();
  String get hours => place['openingTime'] == place['closingTime']
      ? 'ساعت کاری هنوز تکمیل نشده'
      : '${place['openingTime'].toString().substring(0, 5)} تا ${place['closingTime'].toString().substring(0, 5)}';
  void map(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => LocationPickerPage(
        viewOnly: true,
        initialPoint: LatLng(
          (place['latitude'] as num).toDouble(),
          (place['longitude'] as num).toDouble(),
        ),
      ),
    ),
  );
  String visitLabel(dynamic number) =>
      const {1: 'قرار اول', 2: 'قرار دوم', 3: 'قرار سوم'}[number] ??
      (number == null ? 'همه مراجعه‌ها' : 'مراجعه $number');
  Widget offerBanner(Map<String, dynamic> offer) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: CafeColors.accentSoft,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Icon(Icons.card_giftcard_outlined, color: CafeColors.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${visitLabel(offer['visitNumber'])}: ${offer['title']}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CafeColors.accent,
              fontWeight: FontWeight.w700,
              height: 1.7,
            ),
          ),
        ),
      ],
    ),
  );
  Widget offerCard(Map<String, dynamic> offer) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: CafeColors.elevated,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.card_giftcard_outlined, color: CafeColors.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                offer['title'] as String,
                style: const TextStyle(
                  color: CafeColors.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          offer['visitNumber'] == null
              ? 'همه مراجعه‌ها'
              : 'ویژه مراجعه شماره ${offer['visitNumber']}',
          style: const TextStyle(fontSize: 12),
        ),
        if ((offer['description'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          Text(
            offer['description'] as String,
            style: const TextStyle(height: 1.9),
          ),
        ],
      ],
    ),
  );
  void details(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(sheet).height * .85,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (place['isPromoted'] == true) ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Chip(
                    avatar: Icon(
                      place['advertisingType'] == 1
                          ? Icons.bolt
                          : Icons.campaign_outlined,
                      size: 18,
                      color: CafeColors.accent,
                    ),
                    label: Text(
                      place['advertisingType'] == 1 ? 'بوست مکان' : 'پروموشن',
                      style: const TextStyle(color: CafeColors.accent),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                place['title'] as String,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              Text(
                place['address'] as String,
                style: const TextStyle(height: 1.9),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.access_time,
                  color: CafeColors.accent,
                ),
                title: Text(hours),
                subtitle: const Text('به وقت ایران'),
              ),
              if ((place['advantages'] as List? ?? []).isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (place['distanceKm'] is num)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ApproximateDistance(
                          km: place['distanceKm'] as num,
                          beyond: place['isBeyondRadius'] == true,
                        ),
                      ),
                    for (final facility
                        in (place['advantages'] as List)
                            .cast<Map<String, dynamic>>())
                      Chip(label: Text(facility['title'] as String)),
                  ],
                ),
              const SizedBox(height: 18),
              Text(
                'آفرهای مراحل مختلف قرار',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (allOffers.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('در حال حاضر آفر فعالی ثبت نشده است.'),
                ),
              for (final offer in allOffers) offerCard(offer),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BookingPage(
                      placeId: place['publicId'] as String,
                      placeTitle: place['title'] as String,
                    ),
                  ),
                ),
                icon: const Icon(Icons.event_available_outlined),
                label: const Text('درخواست رزرو مکان'),
              ),
              const SizedBox(height: 20),
              for (final number in [
                ...(place['mobilePhones'] as List? ?? []).cast<String>(),
                if ((place['businessPhone'] as String?)?.isNotEmpty == true)
                  place['businessPhone'] as String,
              ])
                TextButton.icon(
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: number)),
                  icon: const Icon(Icons.phone_outlined),
                  label: Text(number, textDirection: TextDirection.ltr),
                ),
              FilledButton.icon(
                onPressed: () => map(sheet),
                icon: const Icon(Icons.map_outlined),
                label: const Text('نمایش مکان روی نقشه'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            VenuePhotos(
              placePublicId: place['publicId'] as String,
              photos: (place['photoPublicIds'] as List? ?? []).cast<String>(),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xdd291d34),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(types[place['placeType']] ?? 'مکان قرار'),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (place['isPromoted'] == true) ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Chip(
                    avatar: Icon(
                      place['advertisingType'] == 1
                          ? Icons.bolt
                          : Icons.campaign_outlined,
                      size: 18,
                      color: CafeColors.accent,
                    ),
                    label: Text(
                      place['advertisingType'] == 1 ? 'بوست مکان' : 'پروموشن',
                      style: const TextStyle(color: CafeColors.accent),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                place['title'] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: CafeColors.accent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${place['provinceName'] ?? ''}، ${place['cityName'] ?? ''}',
                      style: const TextStyle(height: 1.8),
                    ),
                  ),
                ],
              ),
              if (place['isClosed'] == true)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'اکنون بسته است',
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
              if (offers.isNotEmpty) ...[
                offerBanner(offers.first),
                if (offers.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${offers.length - 1} آفر دیگر در جزئیات مکان'),
                  ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => details(context),
                child: const Text('مشاهدهٔ جزئیات'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
