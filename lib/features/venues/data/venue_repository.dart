import 'package:dio/dio.dart';

class VenueRepository {
  VenueRepository(this.dio);
  final Dio dio;
  Future<Map<String, dynamic>> list(
    String search,
    int skip, {
    String? provincePublicId,
    String? cityPublicId,
  }) async => (await dio.get<Map<String, dynamic>>(
    '/appointment-places',
    queryParameters: {
      'search': search,
      'skip': skip,
      'take': 20,
      if (provincePublicId != null) 'provincePublicId': provincePublicId,
      if (cityPublicId != null) 'cityPublicId': cityPublicId,
    },
  )).data!;
  Future<List<Map<String, dynamic>>> advantages() async =>
      ((await dio.get<List<dynamic>>('/appointment-places/advantages')).data ??
              [])
          .cast<Map<String, dynamic>>();
}
