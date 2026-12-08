param([switch]$Development)
$ErrorActionPreference = 'Stop'
flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
dart run build_runner build --delete-conflicting-outputs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($Development) {
 flutter build web --debug --output=build/web-debug --no-web-resources-cdn --dart-define=API_BASE_URL=/api --dart-define=SHOW_TEST_OTP=true
} else {
 flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=/api
}
exit $LASTEXITCODE
