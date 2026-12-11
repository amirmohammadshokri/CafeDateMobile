import 'package:flutter_riverpod/flutter_riverpod.dart';

class MapSource {
  const MapSource({
    required this.tileUrl,
    required this.attribution,
    required this.attributionUrl,
  });
  final String tileUrl;
  final String attribution;
  final String attributionUrl;
}

// Override this provider to integrate a different tile service or its credentials.
final mapSourceProvider = Provider<MapSource>(
  (ref) => const MapSource(
    tileUrl: String.fromEnvironment(
      'MAP_TILE_URL',
      defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    ),
    attribution: String.fromEnvironment(
      'MAP_ATTRIBUTION',
      defaultValue: '© OpenStreetMap contributors',
    ),
    attributionUrl: String.fromEnvironment(
      'MAP_ATTRIBUTION_URL',
      defaultValue: 'https://www.openstreetmap.org/copyright',
    ),
  ),
);
