#!/usr/bin/env bash
# Genera la carpeta android/ (si no existe) y la ajusta para esta app.
# Se usa tanto en GitHub Actions como en una PC con Flutter instalado.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -d android ]; then
  flutter create --platforms=android --org bo.eebol --project-name diesel_eebol .
  rm -f test/widget_test.dart
fi

MANIFEST=android/app/src/main/AndroidManifest.xml
# Nombre visible de la app en el teléfono.
sed -i.bak -E 's/android:label="[^"]*"/android:label="Diésel EEBOL"/' "$MANIFEST" && rm -f "$MANIFEST.bak"

# Versión de Kotlin compatible con los plugins usados.
for f in android/settings.gradle android/settings.gradle.kts; do
  if [ -f "$f" ]; then
    sed -i.bak -E 's/(org\.jetbrains\.kotlin\.android"?\)? version )"[0-9.]+"/\1"1.9.24"/' "$f" && rm -f "$f.bak"
  fi
done

# Firma fija: así cada APK nuevo se instala encima del anterior sin borrar
# los datos de Harold.
mkdir -p "$HOME/.android"
if [ -n "${CI:-}" ] || [ ! -f "$HOME/.android/debug.keystore" ]; then
  cp tool/firma_app.keystore "$HOME/.android/debug.keystore"
fi

echo "Proyecto Android listo."
