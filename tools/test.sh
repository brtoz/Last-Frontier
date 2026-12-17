#!/usr/bin/env bash
# tests/ altındaki tüm testleri ekransız çalıştırır. Önce tools/check.sh Godot'u indirir.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VER="4.4.1-stable"
BIN="${GODOT_BIN:-${GODOT_CACHE:-$HOME/.cache/godot}/Godot_v${VER}_linux.x86_64}"
[ -x "$BIN" ] || "$ROOT/tools/check.sh" 1 >/dev/null
"$BIN" --headless --path "$ROOT" --import >/dev/null 2>&1
"$BIN" --headless --path "$ROOT" res://tests/test_runner.tscn 2>&1 | grep -vE "^(Godot Engine|$)"
exit "${PIPESTATUS[0]}"
