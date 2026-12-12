# XENON UNIT CONVERTER — Windows'ta yerel derleme (PowerShell)
# Gereksinimler: Flutter (stable), Visual Studio 2022 "Desktop development with C++",
#                isteğe bağlı Inno Setup 6 (kurulum .exe'si için), Python 3.
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)
$version = if ($env:XENON_VERSION) { $env:XENON_VERSION } else { "1.0.0" }
flutter create --platforms=windows,android --org com.uguracikel --project-name xenon_unit_converter .
Remove-Item -ErrorAction SilentlyContinue test\widget_test.dart
python ci\patch_platforms.py
flutter pub get
Push-Location packages\xenon_units_core; dart pub get; dart test; Pop-Location
flutter build windows --release --build-name=$version --dart-define=APP_VERSION=$version
New-Item -ItemType Directory -Force dist | Out-Null
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\iscc.exe"
if (Test-Path $iscc) { $env:XENON_VERSION = $version; & $iscc ci\installer.iss }
Compress-Archive -Force -Path build\windows\x64\runner\Release\* -DestinationPath "dist\XenonUnitConverter-Tasinabilir-$version.zip"
Write-Host "Hazir: dist klasoru"
