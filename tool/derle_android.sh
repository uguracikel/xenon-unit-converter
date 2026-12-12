#!/usr/bin/env bash
# XENON UNIT CONVERTER — Android APK yerel derleme (Linux/macOS/Git Bash)
# Gereksinimler: Flutter (stable), Android SDK (Android Studio), JDK 17, Python 3.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${XENON_VERSION:-1.0.0}"
flutter create --platforms=android,windows --org com.uguracikel --project-name xenon_unit_converter .
rm -f test/widget_test.dart
python3 ci/patch_platforms.py
flutter pub get
(cd packages/xenon_units_core && dart pub get && dart test)
flutter build apk --release --split-per-abi --build-name="$VERSION" --dart-define=APP_VERSION="$VERSION"
mkdir -p dist && cp build/app/outputs/flutter-apk/app-*-release.apk dist/
echo "Hazır: dist/"
