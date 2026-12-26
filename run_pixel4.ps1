# Talaash: one-command safe Android bootstrap + run on a connected emulator/phone.
# Existing source files are NEVER overwritten by flutter create.
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (!(Test-Path '.\pubspec.yaml') -or !(Test-Path '.\lib\main.dart')) {
  throw 'Wrong folder. Open the folder with pubspec.yaml and lib/main.dart.'
}
if (!(Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter is not in PATH. Configure Flutter SDK in Android Studio first.'
}
$main = Get-Content '.\lib\main.dart' -Raw
if ($main -notmatch 'TalaashApp') { throw 'Not the Talaash source. Stop and check lib/main.dart.' }

if (!(Test-Path '.\android\app\build.gradle.kts')) {
  Write-Host 'Step 1: Creating Android support in a SAFE temporary directory...' -ForegroundColor Cyan
  $tempRoot = Join-Path $env:TEMP ('talaash_android_' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tempRoot | Out-Null
  try {
    & flutter create --platforms=android --project-name=talaash_app $tempRoot
    if ($LASTEXITCODE -ne 0) {throw 'Flutter Android platform creation failed.'}
    Copy-Item -Path (Join-Path $tempRoot 'android') -Destination '.\android' -Recurse -Force
  } finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
  }
}
$manifestPath = '.\android\app\src\main\AndroidManifest.xml'
if (Test-Path $manifestPath) {
  $manifest = Get-Content $manifestPath -Raw
  if ($manifest -notmatch 'android.permission.INTERNET') {
    $replacement = '$1' + "`r`n    <uses-permission android:name=`"android.permission.INTERNET`"/>"
    $manifest = $manifest -replace '(<manifest[^>]*>)', $replacement
    [System.IO.File]::WriteAllText((Resolve-Path $manifestPath).Path,$manifest,(New-Object System.Text.UTF8Encoding($false)))
  }
}
$gradlePath = '.\android\app\build.gradle.kts'
if (Test-Path $gradlePath) {
  $gradle = Get-Content $gradlePath -Raw
  if ($gradle -match 'minSdk\s*=\s*flutter.minSdkVersion') {
    $gradle = $gradle -replace 'minSdk\s*=\s*flutter.minSdkVersion','minSdk = 24'
    [System.IO.File]::WriteAllText((Resolve-Path $gradlePath).Path,$gradle,(New-Object System.Text.UTF8Encoding($false)))
  }
}
Write-Host 'Step 2: Installing dependencies...' -ForegroundColor Cyan
& flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed. Check internet and Flutter version.' }
Write-Host 'Step 3: Looking for a running Android device...' -ForegroundColor Cyan
$deviceId = $null
try {
  $devicesJson = (& flutter devices --machine | Out-String)
  $devices = $devicesJson | ConvertFrom-Json
  $android = $devices | Where-Object { $_.platformType -eq 'android' -or $_.id -match '^emulator-' } | Select-Object -First 1
  if ($android) { $deviceId = $android.id }
} catch { Write-Host 'Automatic device selection unavailable; listing devices.' -ForegroundColor Yellow }
if (!$deviceId) {
  & flutter devices
  & flutter emulators
  throw 'Start Pixel 4 from Android Studio > Tools > Device Manager, then run this script again.'
}
Write-Host "Step 4: Running Talaash on $deviceId" -ForegroundColor Green
& flutter run -d $deviceId
if ($LASTEXITCODE -ne 0) { throw 'Flutter build/run failed. Send the FULL terminal error for diagnosis.' }
