// ابتدا هدف انتخاب می‌شود؛ بعد فقط در مسیر آشنایی، پروفایل لازم است.
String personalOnboardingRoute({
  required bool hasSelectedServices,
  required bool discoveryEnabled,
  required bool profileComplete,
}) {
  if (!hasSelectedServices) return '/services';
  if (!discoveryEnabled) return '/home?section=venues';
  if (!profileComplete) return '/profile';
  return '/home';
}
