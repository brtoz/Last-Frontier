#!/usr/bin/env bash
# Android dışa aktarma (Aşama 8).
#   tools/export_android.sh apk            → export/son-sinir-debug.apk (debug imzalı, telefonda denemek için)
#   tools/export_android.sh aab            → export/son-sinir.aab (debug imzalı)
#   tools/export_android.sh aab-release    → export/son-sinir-release.aab (Google Play'e yüklenecek)
# Gerekenler (bkz. docs/YAYIN.md):
#  - Godot 4.4.1 + export şablonları (~/.local/share/godot/export_templates/4.4.1.stable/)
#  - Android SDK: platform-tools, build-tools;35.0.0, platforms;android-36; JDK 17 (gradle için)
#  - Editör ayarları: export/android/android_sdk_path, java_sdk_path (JDK 17), debug_keystore
#  - aab-release için ortam değişkenleri (şifre depoya girmez):
#      GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER, GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
MODE="${1:-apk}"
TPL="$HOME/.local/share/godot/export_templates/4.4.1.stable"
mkdir -p export

# Gradle derleme şablonu (depoya girmez): yoksa kur ve hedef SDK 36 / AGP 8.10.1 / Gradle 8.11.1'e yükselt.
if [ "$MODE" != "apk" ] && [ ! -f android/build/config.gradle ]; then
  mkdir -p android/build
  unzip -q "$TPL/android_source.zip" -d android/build
  echo "4.4.1.stable" > android/.build_version
  touch android/build/.gdignore
  sed -i "s/androidGradlePlugin: '8.2.0'/androidGradlePlugin: '8.10.1'/; s/compileSdk         : 34/compileSdk         : 36/; s/targetSdk          : 34/targetSdk          : 36/; s/buildTools         : '34.0.0'/buildTools         : '35.0.0'/" android/build/config.gradle
  sed -i 's/gradle-8.2-bin.zip/gradle-8.11.1-bin.zip/' android/build/gradle/wrapper/gradle-wrapper.properties
fi

"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
PRESETS_BAK=""
if [ "$MODE" = "apk" ]; then
  # APK: gradle'sız hazır şablon (hızlı). Ayarları geçici olarak değiştir.
  PRESETS_BAK="$(mktemp)"; cp export_presets.cfg "$PRESETS_BAK"
  sed -i 's/gradle_build\/use_gradle_build=true/gradle_build\/use_gradle_build=false/; s/gradle_build\/export_format=1/gradle_build\/export_format=0/; s/gradle_build\/min_sdk="24"/gradle_build\/min_sdk=""/; s/gradle_build\/target_sdk="36"/gradle_build\/target_sdk=""/' export_presets.cfg
  trap 'cp "$PRESETS_BAK" export_presets.cfg; rm -f "$PRESETS_BAK"' EXIT
  "$GODOT_BIN" --headless --path . --export-debug "Android" export/son-sinir-debug.apk
  ls -la export/son-sinir-debug.apk
elif [ "$MODE" = "aab" ]; then
  "$GODOT_BIN" --headless --path . --export-debug "Android" export/son-sinir.aab
  ls -la export/son-sinir.aab
elif [ "$MODE" = "aab-release" ]; then
  : "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?yayın anahtarı yolu gerekli}"
  "$GODOT_BIN" --headless --path . --export-release "Android" export/son-sinir-release.aab
  ls -la export/son-sinir-release.aab
else
  echo "Kullanım: $0 apk|aab|aab-release"; exit 2
fi
