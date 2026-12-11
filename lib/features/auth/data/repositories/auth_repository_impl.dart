import '../../domain/entities/registration_path.dart';
import '../../../../core/domain/failures/app_failure.dart';
import '../../../../core/domain/result/result.dart';
import '../../../../core/network/error_mapping/map_exception.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../datasources/local/auth_local_datasource.dart';
import '../mappers/auth_mapper.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this.remote, this.local);
  final AuthRemoteDataSource remote;
  final AuthLocalDataSource local;
  @override
  Future<Result<OtpChallenge>> requestOtp(String phone) async {
    try {
      return Success(mapChallenge(await remote.requestOtp(phone)));
    } catch (error) {
      return Failure(mapException(error));
    }
  }

  @override
  Future<Result<AuthenticatedUser>> verifyOtp(
    String phone,
    String challengeId,
    String code,
    RegistrationPath registrationPath,
  ) async {
    try {
      return Success(
        mapUser(
          await remote.verifyOtp(phone, challengeId, code, registrationPath),
        ),
      );
    } catch (error) {
      return Failure(mapException(error));
    }
  }

  @override
  Future<Result<AuthenticatedUser?>> restoreSession() async {
    try {
      return Success(mapUser(await remote.currentUser()));
    } catch (error) {
      final failure = mapException(error);
      if (failure.kind == FailureKind.unauthenticated) {
        await local.clearSession();
        return const Success(null);
      }
      return Failure(failure);
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await remote.logout();
      await local.clearSession();
      return const Success(null);
    } catch (error) {
      return Failure(mapException(error));
    }
  }
}
