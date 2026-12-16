#!/usr/bin/env bash
# Compila el APK en una PC (Linux/Mac) que ya tiene Flutter y Android SDK.
set -euo pipefail
cd "$(dirname "$0")"
bash tool/preparar_android.sh
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
echo
echo "Listo. El APK está en: build/app/outputs/flutter-apk/app-release.apk"
