import 'package:dio/dio.dart';
import '../../domain/failures/app_failure.dart';

AppFailure mapException(Object error) {
  if (error is! DioException) {
    return const AppFailure(
      FailureKind.unknown,
      'خطایی رخ داد. دوباره تلاش کنید.',
    );
  }
  if (error.response == null) {
    return const AppFailure(
      FailureKind.network,
      'ارتباط با سامانه برقرار نشد. اینترنت را بررسی کنید.',
    );
  }
  final status = error.response?.statusCode;
  final body = error.response?.data;
  final fields = <String, List<String>>{};
  if (body is Map && body['errors'] is Map) {
    for (final entry in (body['errors'] as Map).entries) {
      fields[entry.key.toString()] = (entry.value as List)
          .map((value) => value.toString())
          .toList();
    }
  }
  final kind = switch (status) {
    400 => FailureKind.validation,
    401 => FailureKind.unauthenticated,
    403 => FailureKind.forbidden,
    409 => FailureKind.conflict,
    429 || 503 => FailureKind.unavailable,
    _ => FailureKind.unknown,
  };
  final title = body is Map ? body['title']?.toString() : null;
  return AppFailure(kind, title ?? 'انجام درخواست ممکن نشد.', fields: fields);
}
