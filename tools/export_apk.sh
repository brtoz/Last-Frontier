#!/usr/bin/env bash
# Debug APK dışa aktarma (Aşama 7). Gerekenler:
#  - Godot 4.4.1 ve export şablonları: ~/.local/share/godot/export_templates/4.4.1.stable/android_*.apk
#  - Android SDK (platform-tools, build-tools;34.0.0, platforms;android-34) ve JDK 17+
#  - Godot editör ayarlarında export/android/android_sdk_path, java_sdk_path, debug_keystore
#    (debug keystore: keytool -genkeypair -keystore debug.keystore -storepass android
#     -alias androiddebugkey -keypass android -keyalg RSA -validity 10000 -dname "CN=Android Debug")
# Kullanım: GODOT_BIN=/yol/godot tools/export_apk.sh   → export/son-sinir-debug.apk
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
mkdir -p export
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT_BIN" --headless --path . --export-debug "Android" export/son-sinir-debug.apk
ls -la export/son-sinir-debug.apk
