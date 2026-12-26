$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
if (!(Get-Command flutter -ErrorAction SilentlyContinue)) {throw 'Flutter not found in PATH'}
flutter pub get
if ($LASTEXITCODE -ne 0) {throw 'pub get failed'}
flutter analyze
if ($LASTEXITCODE -ne 0) {throw 'analyze failed. Fix issues before exam.'}
flutter test
if ($LASTEXITCODE -ne 0) {throw 'tests failed. Fix issues before exam.'}
Write-Host 'Static analysis and tests passed. Android DEVICE check is still required.' -ForegroundColor Green
