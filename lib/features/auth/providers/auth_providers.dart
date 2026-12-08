import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/network_providers.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/usecases/request_otp.dart';
import '../domain/usecases/verify_otp.dart';
import '../domain/usecases/restore_session.dart';
import '../domain/usecases/logout.dart';
import '../data/datasources/remote/auth_remote_datasource.dart';
import '../data/datasources/remote/dio_auth_remote_datasource.dart';
import '../data/datasources/local/auth_local_datasource.dart';
import '../data/repositories/auth_repository_impl.dart';

final authRemoteProvider = Provider<AuthRemoteDataSource>((ref) {
  return DioAuthRemoteDataSource(ref.watch(dioProvider));
});
final authLocalProvider = Provider<AuthLocalDataSource>((ref) {
  return PlatformAuthLocalDataSource(ref.watch(sessionTransportProvider));
});
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authRemoteProvider),
    ref.watch(authLocalProvider),
  );
});
final requestOtpProvider = Provider<RequestOtp>((ref) {
  return RequestOtp(ref.watch(authRepositoryProvider));
});
final verifyOtpProvider = Provider<VerifyOtp>((ref) {
  return VerifyOtp(ref.watch(authRepositoryProvider));
});
final restoreSessionProvider = Provider<RestoreSession>((ref) {
  return RestoreSession(ref.watch(authRepositoryProvider));
});
final logoutProvider = Provider<Logout>((ref) {
  return Logout(ref.watch(authRepositoryProvider));
});
