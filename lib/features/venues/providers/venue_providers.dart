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
      })
    >(
      (ref, query) => ref
          .watch(venueRepositoryProvider)
          .list(
            query.search,
            query.skip,
            provincePublicId: query.provincePublicId,
            cityPublicId: query.cityPublicId,
          ),
    );
final placeAdvantagesProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) => ref.watch(venueRepositoryProvider).advantages(),
);
