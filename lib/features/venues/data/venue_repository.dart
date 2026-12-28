import '../../locations/domain/nearby_filter.dart';
import 'package:dio/dio.dart';

class VenueRepository {
  VenueRepository(this.dio);
  final Dio dio;
  Future<Map<String, dynamic>> list(
    String search,
    int skip, {
    String? provincePublicId,
    String? cityPublicId,
    int? placeType,
    int? visitNumber,
    String? occasionPublicId,
    int? guests,
    NearbyFilter? nearby,
  }) async => (await dio.get<Map<String, dynamic>>(
    '/appointment-places',
    queryParameters: {
      'search': search,
      ...?nearby?.query,
      'skip': skip,
      'take': 20,
      if (provincePublicId != null) 'provincePublicId': provincePublicId,
      if (cityPublicId != null) 'cityPublicId': cityPublicId,
      if (placeType != null) 'placeType': placeType,
      if (visitNumber != null) 'visitNumber': visitNumber,
      if (occasionPublicId != null) 'occasionPublicId': occasionPublicId,
      if (guests != null) 'guests': guests,
    },
  )).data!;
  Future<List<Map<String, dynamic>>> advantages() async =>
      ((await dio.get<List<dynamic>>('/appointment-places/advantages')).data ??
              [])
          .cast<Map<String, dynamic>>();
}
