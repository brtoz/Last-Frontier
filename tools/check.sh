#!/usr/bin/env bash
# Projeyi Godot'da ekransız açar, betik hatalarını yakalar ve ana sahneyi birkaç saniye çalıştırır.
# Kullanım: tools/check.sh [kare_sayısı]   (varsayılan 300 kare ≈ 5 sn)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VER="4.4.1-stable"
CACHE="${GODOT_CACHE:-$HOME/.cache/godot}"
BIN="${GODOT_BIN:-$CACHE/Godot_v${VER}_linux.x86_64}"
FRAMES="${1:-300}"

if [ ! -x "$BIN" ]; then
  mkdir -p "$CACHE"
  echo "Godot $VER indiriliyor..."
  curl -sSL -o "$CACHE/godot.zip" "https://github.com/godotengine/godot/releases/download/$VER/Godot_v${VER}_linux.x86_64.zip" \
    && unzip -oq "$CACHE/godot.zip" -d "$CACHE" && rm -f "$CACHE/godot.zip" || { echo "Godot indirilemedi"; exit 2; }
fi

IMPORT_LOG="$(mktemp)"
LOG="$(mktemp)"
echo "== İçe aktarma =="
"$BIN" --headless --path "$ROOT" --import >"$IMPORT_LOG" 2>&1
# İçe aktarmada yalnızca betik/yükleme hataları önemlidir; editörün çıkıştaki sızıntı uyarıları değil.
if grep -E "SCRIPT ERROR|Parse Error|Failed to load" "$IMPORT_LOG"; then
  echo "SONUÇ: HATA (içe aktarma günlüğü: $IMPORT_LOG)"
  exit 1
fi
echo "== Çalıştırma ($FRAMES kare) =="
"$BIN" --headless --path "$ROOT" --quit-after "$FRAMES" >"$LOG" 2>&1

if grep -E "SCRIPT ERROR|Parse Error|ERROR:|Failed to load" "$LOG"; then
  echo "SONUÇ: HATA (tam günlük: $LOG)"
  exit 1
fi
echo "SONUÇ: TEMİZ"
