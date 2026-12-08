import 'package:flutter/foundation.dart';

class AppConfiguration {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '/api',
  );
  static const showTestOtp = bool.fromEnvironment(
    'SHOW_TEST_OTP',
    defaultValue: false,
  );
  static bool get canShowTestOtp {
    return kDebugMode && showTestOtp;
  }

  static void validate() {
    if (!kIsWeb && !Uri.parse(apiBaseUrl).isAbsolute) {
      throw StateError('Android requires an absolute HTTPS API_BASE_URL.');
    }
    if (kReleaseMode &&
        Uri.parse(apiBaseUrl).isAbsolute &&
        !apiBaseUrl.startsWith('https://')) {
      throw StateError('Release API must use HTTPS.');
    }
  }
}
