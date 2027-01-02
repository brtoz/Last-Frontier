#!/usr/bin/env bash
# Telefonda denemek için debug imzalı APK üretir (gradle'sız hazır şablon).
# Kullanım: yeni/tools/export_apk.sh [çıktı.apk]      varsayılan: yeni/export/son-sinir-yeni.apk (depoya girmez)
# TEST=1 ile sınırsız hurdalı test paketi (com.sonsinir.yeni.test): ayrı uygulamadır, asıl kayda dokunmaz.
# Paket adı eski oyundan ayrıdır (com.sonsinir.yeni): yanına kurulur, onun kaydına dokunmaz.
# Gerekenler kökteki tools/export_android.sh ile aynıdır: Godot 4.4.1 ve şablonları, JDK 17 (JAVA_HOME),
# Android SDK (ANDROID_HOME); editör ayarlarında export/android/{android_sdk_path,java_sdk_path,debug_keystore}.
set -euo pipefail
PROJE="$(cd "$(dirname "$0")/.." && pwd)"
BIN="${GODOT_BIN:-godot}"
ON_AYAR="Android"; EK=""
[ "${TEST:-0}" = 1 ] && { ON_AYAR="Android Test"; EK="-test"; }
CIKTI="$(realpath -m "${1:-$PROJE/export/son-sinir-yeni$EK.apk}")"
ISARET="$(mktemp)"; trap 'rm -f "$ISARET"' EXIT
mkdir -p "$(dirname "$CIKTI")"
"$BIN" --headless --path "$PROJE" --import >/dev/null 2>&1 || true
"$BIN" --headless --path "$PROJE" --export-debug "$ON_AYAR" "$CIKTI"
# Godot hatada da 0 dönebilir: dosyanın bu koşuda yazıldığına bak.
[ "$CIKTI" -nt "$ISARET" ] || { echo "HATA: APK üretilmedi"; exit 1; }
ls -la "$CIKTI"
