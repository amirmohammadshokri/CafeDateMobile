param([Parameter(Mandatory=$true)][string]$ApiBaseUrl, [switch]$Development)
$ErrorActionPreference='Stop'
# این تنظیم‌ها فقط برای همین اجرا هستند و نصب‌های سیستم را تغییر نمی‌دهند.
if (!$env:ANDROID_HOME -and (Test-Path -LiteralPath 'C:\src\android-sdk')) {
 $env:ANDROID_HOME='C:\src\android-sdk'
}
if (!$env:JAVA_HOME -or !(Test-Path -LiteralPath (Join-Path $env:JAVA_HOME 'bin\java.exe'))) {
 $javaRoot='C:\Program Files\Eclipse Adoptium'
 $javaInstallation=Get-ChildItem -LiteralPath $javaRoot -Directory -ErrorAction SilentlyContinue |
  Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'bin\javac.exe') } |
  Sort-Object Name -Descending | Select-Object -First 1
 if (!$javaInstallation) { throw 'Java JDK was not found. Configure JAVA_HOME to your JDK folder.' }
 $env:JAVA_HOME=$javaInstallation.FullName
}

if ($env:CAFE_DATE_MAVEN_MIRROR) {
 $gradleHome = if ($env:GRADLE_USER_HOME) { $env:GRADLE_USER_HOME } else { Join-Path $env:USERPROFILE '.gradle' }
 $initDirectory=Join-Path $gradleHome 'init.d'
 New-Item -ItemType Directory -Force $initDirectory | Out-Null
 $target=Join-Path $initDirectory 'cafedate-mirrors.gradle'
 $source=Join-Path $PSScriptRoot 'gradle-mirror.init.gradle'
 if ((Test-Path -LiteralPath $target) -and ([IO.File]::ReadAllText($target) -ne [IO.File]::ReadAllText($source))) { throw 'Existing CafeDate mirror configuration differs.' }
 Copy-Item -LiteralPath $source -Destination $target -Force
}
if (!$ApiBaseUrl.StartsWith('https://')) { throw 'Use an HTTPS API endpoint.' }
flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
dart run build_runner build --delete-conflicting-outputs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($Development) {
 $certificatePath=Join-Path $env:LOCALAPPDATA 'CafeDateFront/https/localhost.pem'
 if (!(Test-Path -LiteralPath $certificatePath)) { throw 'Export the local HTTPS public certificate first.' }
 $certificate=[Convert]::ToBase64String([IO.File]::ReadAllBytes($certificatePath))
 flutter build apk --debug --dart-define=API_BASE_URL=$ApiBaseUrl --dart-define=SHOW_TEST_OTP=true --dart-define=DEV_CERT_BASE64=$certificate
} else {
 if (!(Test-Path -LiteralPath 'android/key.properties')) { throw 'Configure your production signing key in android/key.properties first.' }
 flutter build apk --release --dart-define=API_BASE_URL=$ApiBaseUrl
}
exit $LASTEXITCODE
