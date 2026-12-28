import 'package:dio/dio.dart';

class ProfileOption {
  ProfileOption.fromJson(Map<String, dynamic> json)
    : publicId = json['publicId'] as String,
      type = json['type'] as int,
      title = json['title'] as String,
      iconCode = json['iconCode'] as String?;
  final String publicId, title;
  final String? iconCode;
  final int type;
}

class ProfileSetupData {
  const ProfileSetupData(this.options, this.rules, this.goals);
  final List<ProfileOption> options;
  final List<Map<String, dynamic>> rules, goals;
  int min(String section) =>
      (rules
              .where((r) => r['sectionKey'] == section)
              .firstOrNull?['minSelections']
          as int?) ??
      0;
  int max(String section) =>
      (rules
              .where((r) => r['sectionKey'] == section)
              .firstOrNull?['maxSelections']
          as int?) ??
      0;
}

class ProfileSetupRepository {
  const ProfileSetupRepository(this.dio);
  final Dio dio;
  Future<ProfileSetupData> load() async {
    final responses = await Future.wait([
      _options(),
      dio.get<List<dynamic>>('/me/profile/selection-rules'),
      dio.get<List<dynamic>>('/me/profile/relationship-goals'),
    ]);
    return ProfileSetupData(
      responses[0] as List<ProfileOption>,
      ((responses[1] as Response<List<dynamic>>).data ?? [])
          .cast<Map<String, dynamic>>(),
      ((responses[2] as Response<List<dynamic>>).data ?? [])
          .cast<Map<String, dynamic>>(),
    );
  }

  Future<List<ProfileOption>> _options() async {
    final result = <ProfileOption>[];
    var skip = 0;
    while (true) {
      final response = await dio.get<Map<String, dynamic>>(
        '/me/profile/mobile-options',
        queryParameters: {'skip': skip, 'take': 100},
      );
      final items = (response.data!['items'] as List)
          .cast<Map<String, dynamic>>();
      result.addAll(items.map(ProfileOption.fromJson));
      if (response.data!['hasNext'] != true || items.isEmpty) break;
      skip += items.length;
    }
    return result;
  }
}
