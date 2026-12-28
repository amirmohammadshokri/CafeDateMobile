import '../data/map_search_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/map_source_provider.dart';

class LocationPickerPage extends ConsumerStatefulWidget {
  const LocationPickerPage({
    super.key,
    this.initialPoint,
    this.cityName,
    this.provinceName,
    this.viewOnly = false,
  });
  final LatLng? initialPoint;
  final bool viewOnly;
  final String? cityName, provinceName;
  @override
  ConsumerState<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends ConsumerState<LocationPickerPage> {
  final controller = MapController();
  late final cityCenter = initialCityCenter(
    widget.cityName,
    widget.provinceName,
  );
  late LatLng? selected = widget.initialPoint;
  bool tileError = false, searching = false;
  bool pointChosen = false;
  int searchVersion = 0;
  String? searchError;
  final searchInput = TextEditingController();
  List<MapSearchResult> results = [];
  Future<void> search({bool city = false}) async {
    final query = city ? widget.cityName ?? '' : searchInput.text.trim();
    if (query.isEmpty || searching) return;
    final version = ++searchVersion;
    setState(() {
      searching = true;
      searchError = null;
      results = [];
    });
    try {
      final found = await ref
          .read(mapSearchRepositoryProvider)
          .search(
            query,
            cityOnly: city,
            near: city ? null : controller.camera.center,
          );
      if (!mounted || version != searchVersion) return;
      if (city) {
        final province = widget.provinceName?.replaceAll('استان ', '').trim();
        final preferred =
            found
                .where((r) => province != null && r.title.contains(province))
                .firstOrNull ??
            found.firstOrNull;
        if (preferred != null && !pointChosen) {
          controller.move(preferred.point, 12);
        } else if (preferred == null) {
          setState(
            () => searchError =
                'مرکز شهر پیدا نشد؛ نام شهر را جست‌وجو کنید یا نقشه را جابه‌جا کنید.',
          );
        }
      } else {
        setState(() {
          results = found;
          if (found.isEmpty) searchError = 'نتیجه‌ای پیدا نشد.';
        });
      }
    } catch (_) {
      if (mounted && version == searchVersion)
        setState(
          () => searchError =
              'جست‌وجو ناموفق بود؛ اتصال اینترنت را بررسی و دوباره تلاش کنید.',
        );
    } finally {
      if (mounted && version == searchVersion)
        setState(() => searching = false);
    }
  }

  @override
  void dispose() {
    searchInput.dispose();
    controller.dispose();
    super.dispose();
  }

  void zoom(double delta) {
    controller.move(
      controller.camera.center,
      (controller.camera.zoom + delta).clamp(3.0, 19.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = ref.watch(mapSourceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.viewOnly ? 'موقعیت مکان' : 'انتخاب موقعیت مکان'),
      ),
      body: Column(
        children: [
          if (!widget.viewOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: TextField(
                controller: searchInput,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => search(),
                decoration: InputDecoration(
                  labelText: 'جست‌وجوی شهر، خیابان یا مکان',
                  suffixIcon: IconButton(
                    onPressed: searching ? null : () => search(),
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
            ),
          if (searching) const LinearProgressIndicator(),
          if (searchError != null)
            if (!widget.viewOnly)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(searchError!),
              ),
          if (results.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final result in results)
                    ListTile(
                      dense: true,
                      title: Text(result.title),
                      leading: const Icon(Icons.place_outlined),
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        controller.move(result.point, 16);
                        setState(() {
                          results = [];
                        });
                      },
                    ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              widget.viewOnly
                  ? 'موقعیت ثبت‌شدهٔ مکان'
                  : 'نقشه را جابه‌جا کنید و روی محل دقیق مکان بزنید.',
            ),
          ),
          if (tileError)
            MaterialBanner(
              content: const Text(
                'دریافت نقشه ناموفق بود؛ اتصال اینترنت را بررسی کنید.',
              ),
              actions: [
                TextButton(
                  onPressed: () => setState(() => tileError = false),
                  child: const Text('بستن'),
                ),
              ],
            ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: controller,
                  options: MapOptions(
                    initialCenter:
                        widget.initialPoint ??
                        cityCenter ??
                        const LatLng(32.4279, 53.6880),
                    initialZoom: widget.initialPoint != null
                        ? 16
                        : cityCenter != null
                        ? 12
                        : 5,
                    onMapReady: () {
                      if (widget.initialPoint == null &&
                          cityCenter == null &&
                          widget.cityName != null)
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) search(city: true);
                        });
                    },
                    minZoom: 3,
                    maxZoom: 19,
                    onTap: widget.viewOnly
                        ? null
                        : (_, point) => setState(() {
                            selected = point;
                            pointChosen = true;
                          }),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: source.tileUrl,
                      userAgentPackageName: 'ir.cafedate.cafe_date_mobile',
                      errorTileCallback: (_, _, _) {
                        if (!tileError && mounted) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() => tileError = true);
                          });
                        }
                      },
                    ),
                    if (selected != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: selected!,
                            width: 48,
                            height: 48,
                            alignment: Alignment.topCenter,
                            child: Icon(
                              Icons.location_on,
                              size: 48,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Material(
                        color: Theme.of(context).colorScheme.surface,
                        child: TextButton(
                          onPressed: () => launchUrl(
                            Uri.parse(source.attributionUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: Text(
                            source.attribution,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'zoom-in',
                        onPressed: () => zoom(1),
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'zoom-out',
                        onPressed: () => zoom(-1),
                        child: const Icon(Icons.remove),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: selected == null
                        ? null
                        : () => Navigator.pop(
                            context,
                            widget.viewOnly ? null : selected,
                          ),
                    child: Text(
                      widget.viewOnly ? 'بازگشت' : 'تأیید این موقعیت',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
