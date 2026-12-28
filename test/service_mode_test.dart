import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_date_mobile/features/services/service_mode.dart';

void main() {
  test('قبل از ثبت انتخاب، حتی با پروفایل کامل هم ابتدا هدف پرسیده می‌شود', () {
    expect(
      personalOnboardingRoute(
        hasSelectedServices: false,
        discoveryEnabled: true,
        profileComplete: true,
      ),
      '/services',
    );
  });
  test('کاربر فقط مکان، بدون پروفایل وارد مکان‌ها می‌شود', () {
    expect(
      personalOnboardingRoute(
        hasSelectedServices: true,
        discoveryEnabled: false,
        profileComplete: false,
      ),
      '/home?section=venues',
    );
  });
  test('کاربر آشنایی با پروفایل ناقص به تکمیل پروفایل می‌رود', () {
    expect(
      personalOnboardingRoute(
        hasSelectedServices: true,
        discoveryEnabled: true,
        profileComplete: false,
      ),
      '/profile',
    );
  });
  test('انتخاب ذخیره‌شده برای کاربر تکمیل‌شده دوباره پرسیده نمی‌شود', () {
    expect(
      personalOnboardingRoute(
        hasSelectedServices: true,
        discoveryEnabled: true,
        profileComplete: true,
      ),
      '/home',
    );
  });
}
