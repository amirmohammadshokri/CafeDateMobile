import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'media_format.dart';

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
    final size = await file.length();
    if (size == 0) throw const FormatException('عکس را انتخاب کنید.');
    final header = await file
        .openRead(0, size < 12 ? size : 12)
        .fold<List<int>>(<int>[], (bytes, chunk) => bytes..addAll(chunk));
    final format = MediaFormat.identify(header);
    if (format == null || format == MediaFormat.pdf) {
      throw const FormatException('فقط عکس JPEG، PNG یا WebP مجاز است.');
    }
    final form = FormData.fromMap({
      'category': category,
      'file': MultipartFile.fromStream(
        () => file.openRead(),
        size,
        filename: 'photo.${format.extension}',
        contentType: DioMediaType.parse(format.mimeType),
      ),
    });
    await _dio.post<void>('/me/photos', data: form);
  }

  Future<void> delete(String publicId) async {
    await _dio.delete<void>('/me/photos/${Uri.encodeComponent(publicId)}');
  }
}
