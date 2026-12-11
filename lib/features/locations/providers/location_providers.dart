import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';
import '../data/location_repository.dart';

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepository(ref.watch(dioProvider)),
);
final provincesProvider = FutureProvider<List<LocationItem>>(
  (ref) => ref.watch(locationRepositoryProvider).provinces(),
);
final citiesProvider = FutureProvider.family<List<LocationItem>, String>(
  (ref, provinceId) => ref.watch(locationRepositoryProvider).cities(provinceId),
);

