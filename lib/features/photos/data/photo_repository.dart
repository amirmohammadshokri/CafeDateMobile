import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

class PhotoItem {
  const PhotoItem(this.publicId);
  final String publicId;
  factory PhotoItem.fromJson(Map<String, dynamic> json) =>
      PhotoItem(json['publicId'] as String);
}

class PhotoRepository {
  const PhotoRepository(this._dio);
  final Dio _dio;
  Future<List<PhotoItem>> list(String category) async {
    final response = await _dio.get<List<dynamic>>(
      '/me/photos',
      queryParameters: {'category': category},
    );
    return (response.data ?? [])
        .map((p) => PhotoItem.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  Future<Uint8List> bytes(String publicId) async {
    final response = await _dio.get<List<int>>(
      '/me/photos/${Uri.encodeComponent(publicId)}',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data!);
  }

  Future<void> upload(String category, XFile file) async {
    final form = FormData.fromMap({
      'category': category,
      'file': MultipartFile.fromStream(
        () => file.openRead(),
        await file.length(),
        filename: file.name,
      ),
    });
    await _dio.post<void>('/me/photos', data: form);
  }

  Future<void> delete(String publicId) async {
    await _dio.delete<void>('/me/photos/${Uri.encodeComponent(publicId)}');
  }
}
