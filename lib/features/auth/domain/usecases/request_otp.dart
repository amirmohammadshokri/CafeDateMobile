import '../../../../core/domain/failures/app_failure.dart';
import '../value_objects/mobile_number.dart';
import '../../../../core/domain/result/result.dart';
import '../repositories/auth_repository.dart';
import '../entities/otp_challenge.dart';

class RequestOtp {
  const RequestOtp(this.repository);
  final AuthRepository repository;
  Future<Result<OtpChallenge>> call(String phone) {
    try {
      return repository.requestOtp(MobileNumber.normalize(phone));
    } on FormatException catch (error) {
      return Future.value(
        Failure(AppFailure(FailureKind.validation, error.message)),
      );
    }
  }
}
