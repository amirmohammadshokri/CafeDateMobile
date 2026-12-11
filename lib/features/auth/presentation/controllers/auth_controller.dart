import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/result/result.dart';
import '../../domain/value_objects/mobile_number.dart';
import '../../providers/auth_providers.dart';
import '../states/auth_state.dart';
import '../../domain/entities/registration_path.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final result = await ref.read(restoreSessionProvider)();
    switch (result) {
      case Success(:final value):
        return AuthState(user: value);
      case Failure(:final failure):
        throw failure;
    }
  }

  Future<bool> requestOtp(
    String phone, {
    RegistrationPath? registrationPath,
  }) async {
    final current = state.asData?.value ?? const AuthState();
    if (current.busy) {
      return false;
    }
    state = AsyncData(current.pending());
    final result = await ref.read(requestOtpProvider)(phone);
    switch (result) {
      case Success(:final value):
        state = AsyncData(
          AuthState(
            challenge: value,
            phone: MobileNumber.normalize(phone),
            registrationPath: registrationPath ?? current.registrationPath,
          ),
        );
        return true;
      case Failure(:final failure):
        state = AsyncData(current.failed(failure));
        return false;
    }
  }

  Future<void> verifyOtp(String code) async {
    final current = state.asData?.value;
    if (current == null || current.challenge == null || current.busy) {
      return;
    }
    state = AsyncData(current.pending());
    final result = await ref.read(verifyOtpProvider)(
      current.phone,
      current.challenge!.id,
      code,
      current.registrationPath,
    );
    switch (result) {
      case Success(:final value):
        state = AsyncData(AuthState(user: value));
      case Failure(:final failure):
        state = AsyncData(current.failed(failure));
    }
  }

  Future<void> logout() async {
    final current = state.asData?.value ?? const AuthState();
    if (current.busy) {
      return;
    }
    state = AsyncData(current.pending());
    final result = await ref.read(logoutProvider)();
    switch (result) {
      case Success():
        state = const AsyncData(AuthState());
      case Failure(:final failure):
        state = AsyncData(current.failed(failure));
    }
  }

  void resetChallenge() {
    state = const AsyncData(AuthState());
  }
}
