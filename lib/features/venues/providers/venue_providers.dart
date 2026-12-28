import '../../locations/domain/nearby_filter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';
import '../data/venue_repository.dart';

final venueRepositoryProvider = Provider(
  (ref) => VenueRepository(ref.watch(dioProvider)),
);
final venueListProvider = FutureProvider.autoDispose
    .family<
      Map<String, dynamic>,
      ({
        String search,
        int skip,
        String? provincePublicId,
        String? cityPublicId,
        int? placeType,
        int? visitNumber,
        String? occasionPublicId,
        int? guests,
        NearbyFilter? nearby,
      })
    >(
      (ref, query) => ref
          .watch(venueRepositoryProvider)
          .list(
            query.search,
            query.skip,
            provincePublicId: query.provincePublicId,
            cityPublicId: query.cityPublicId,
            placeType: query.placeType,
            visitNumber: query.visitNumber,
            occasionPublicId: query.occasionPublicId,
            guests: query.guests,
            nearby: query.nearby,
          ),
    );
final placeAdvantagesProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.watch(venueRepositoryProvider).advantages(),
);

final venueOccasionsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async =>
      ((await ref
                      .watch(dioProvider)
                      .get<List<dynamic>>('/me/services/occasions'))
                  .data ??
              [])
          .cast<Map<String, dynamic>>(),
);
