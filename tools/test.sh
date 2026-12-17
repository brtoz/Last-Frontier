#!/usr/bin/env bash
# tests/ altındaki tüm testleri ekransız çalıştırır. Önce tools/check.sh Godot'u indirir.
# Bir test başarısız olursa VEYA çalışırken betik hatası (SCRIPT ERROR) çıkarsa hata koduyla biter.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VER="4.4.1-stable"
BIN="${GODOT_BIN:-${GODOT_CACHE:-$HOME/.cache/godot}/Godot_v${VER}_linux.x86_64}"
[ -x "$BIN" ] || "$ROOT/tools/check.sh" 1 >/dev/null
"$BIN" --headless --path "$ROOT" --import >/dev/null 2>&1
OUT="$("$BIN" --headless --path "$ROOT" res://tests/test_runner.tscn 2>&1)"
CODE=$?
echo "$OUT" | grep -vE "^(Godot Engine|$)"
if echo "$OUT" | grep -qE "SCRIPT ERROR|Parse Error"; then
  echo "SONUÇ: HATA (testler sırasında betik hatası)"
  exit 1
fi
exit "$CODE"
