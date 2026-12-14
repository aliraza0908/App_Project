$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (!(Test-Path '.\pubspec.yaml')) { throw 'Open the root containing pubspec.yaml.' }
if (!(Test-Path '.\web')) {
  Copy-Item '.\lib\main.dart' '.\talaash_main_backup.dart' -Force
  flutter create . --platforms=web --project-name talaash_app
  if ($LASTEXITCODE -ne 0) { throw 'flutter create failed.' }
  Copy-Item '.\talaash_main_backup.dart' '.\lib\main.dart' -Force
  Remove-Item '.\talaash_main_backup.dart'
}
flutter pub get
flutter run -d chrome
