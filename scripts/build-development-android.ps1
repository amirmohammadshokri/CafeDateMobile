param([string]$ApiBaseUrl='https://localhost:7083/api')
$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $project

# تنظیم فقط برای همین اجرا؛ هیچ فایل یا نصب سیستمی حذف نمی‌شود.
$env:ANDROID_HOME='C:\src\android-sdk'
$java=Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory |
 Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'bin\javac.exe') } |
 Sort-Object Name -Descending | Select-Object -First 1
if (!$java) { throw 'Java JDK was not found.' }
$env:JAVA_HOME=$java.FullName

# فایل‌های قبلاً دریافت‌شدهٔ Flutter را برای ساخت محلی آماده می‌کنیم.
$cache=Join-Path $env:USERPROFILE '.gradle\caches\modules-2\files-2.1\io.flutter'
$localRepository=Join-Path $project 'build\local-flutter-maven'
Get-ChildItem -LiteralPath $cache -Directory | ForEach-Object {
 $artifact=$_
 Get-ChildItem -LiteralPath $artifact.FullName -Directory | ForEach-Object {
  $version=$_
  $target=Join-Path $localRepository ('io\flutter\'+$artifact.Name+'\'+$version.Name)
  New-Item -ItemType Directory -Force -Path $target | Out-Null
  Get-ChildItem -LiteralPath $version.FullName -Recurse -File |
   Where-Object { $_.Extension -in '.jar','.pom','.module' } |
   ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $target -Force }
 }
}
$env:CAFE_DATE_FLUTTER_MAVEN=$localRepository
$env:CAFE_DATE_OFFLINE_BUILD='true'
$certificateFile=Join-Path $env:LOCALAPPDATA 'CafeDateFront\https\localhost.pem'
$certificate=[Convert]::ToBase64String([IO.File]::ReadAllBytes($certificateFile))
flutter build apk --debug --no-pub --target-platform android-arm64 --dart-define=API_BASE_URL=$ApiBaseUrl --dart-define=SHOW_TEST_OTP=true --dart-define=DEV_CERT_BASE64=$certificate
exit $LASTEXITCODE
