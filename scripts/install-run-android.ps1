param(
    [ValidateSet('Usb','Wifi')][string]$Connection = 'Usb',
    [string]$WirelessAddress,
    [string]$DeviceId
)
$ErrorActionPreference = 'Stop'
$adb = if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe' } else { 'C:\src\android-sdk\platform-tools\adb.exe' }
if (!(Test-Path -LiteralPath $adb)) { throw 'Android platform-tools were not found.' }
if ($Connection -eq 'Wifi' -and $WirelessAddress) {
    & $adb connect $WirelessAddress
    if ($LASTEXITCODE -ne 0) { throw 'Wireless connection failed.' }
    $DeviceId = $WirelessAddress
}
if (!$DeviceId) {
    $devices = @(& $adb devices | Where-Object { $_ -match '^\S+\s+device$' } | ForEach-Object { ($_ -split '\s+')[0] } | Where-Object {
        if ($Connection -eq 'Wifi') { $_ -match ':\d+$|_adb-tls-connect' } else { $_ -notmatch ':|^emulator-' }
    })
    if ($devices.Count -ne 1) { throw 'Connect one authorized phone or supply -DeviceId.' }
    $DeviceId = $devices[0]
}
$project = Split-Path $PSScriptRoot -Parent
$apk = Join-Path $project 'build\app\outputs\flutter-apk\app-debug.apk'
if (!(Test-Path -LiteralPath $apk)) { throw 'The debug APK is not built yet.' }
& $adb -s $DeviceId reverse tcp:7083 tcp:7083
if ($LASTEXITCODE -ne 0) { throw 'Backend port forwarding failed.' }
& $adb -s $DeviceId install -r -t $apk
if ($LASTEXITCODE -ne 0) { throw 'APK installation failed.' }
& $adb -s $DeviceId shell am start -n ir.cafedate.cafe_date_mobile/.MainActivity
if ($LASTEXITCODE -ne 0) { throw 'App launch failed.' }
Write-Output "CafeDate launched on $DeviceId ($Connection). Backend must be running on https://localhost:7083."