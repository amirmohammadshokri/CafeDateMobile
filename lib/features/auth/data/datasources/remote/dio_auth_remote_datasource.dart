import '../../../domain/entities/registration_path.dart';
import '../../models/requests/otp_request_model.dart';
import '../../models/requests/otp_verify_model.dart';
import 'package:dio/dio.dart';
import '../../models/responses/user_model.dart';
import '../../models/responses/otp_challenge_model.dart';
import 'auth_remote_datasource.dart';

class DioAuthRemoteDataSource implements AuthRemoteDataSource {
  const DioAuthRemoteDataSource(this.dio);
  final Dio dio;
  @override
  Future<OtpChallengeModel> requestOtp(String phone) async {
    final response = await dio.post<Map<String, dynamic>>(
      '/auth/mobile/request',
      data: OtpRequestModel(phone).toJson(),
    );
    return OtpChallengeModel.fromJson(response.data!);
  }

  @override
  Future<UserModel> verifyOtp(
    String phone,
    String challengeId,
    String code,
    RegistrationPath registrationPath,
  ) async {
    final response = await dio.post<Map<String, dynamic>>(
      '/auth/mobile/verify',
      data: OtpVerifyModel(
        phone,
        challengeId,
        code,
        registrationPath.value,
      ).toJson(),
    );
    return UserModel.fromJson(response.data!);
  }

  @override
  Future<UserModel> currentUser() async {
    final response = await dio.get<Map<String, dynamic>>('/auth/me');
    return UserModel.fromJson(response.data!);
  }

  @override
  Future<void> logout() async {
    await dio.post<void>('/auth/logout', data: {});
  }
}
