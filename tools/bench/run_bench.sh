#!/usr/bin/env bash
# Ölçüm sahnesini (scenes/bench/bench.tscn) çalıştırır: önce ekransız, sonra (varsa) xvfb ile çizimli.
# Kullanım: tools/bench/run_bench.sh [saniye] [çıktı_klasörü]
#   Ek ayar: QUALITY=0|1|2 (düşük/orta/yüksek), MODES="headless xvfb", LEGACY=1 (T optimizasyonları kapalı)
#   B3: SCENARIO=night|explore, REGIONS=chunk|region|off (bölgesel yükleme), TAG=ad (çıktı dosyası eki)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VER="4.4.1-stable"
BIN="${GODOT_BIN:-${GODOT_CACHE:-$HOME/.cache/godot}/Godot_v${VER}_linux.x86_64}"
SECS="${1:-15}"
OUT="${2:-${TMPDIR:-/tmp}/son-sinir-bench}"
MODES="${MODES:-headless xvfb}"
QARG=()
[ -n "${LEGACY:-}" ] && QARG+=("--legacy")
[ -n "${QUALITY:-}" ] && QARG+=("--quality=$QUALITY")
[ -n "${SCENARIO:-}" ] && QARG+=("--scenario=$SCENARIO")
[ -n "${REGIONS:-}" ] && QARG+=("--regions=$REGIONS")
TAG="${TAG:-}"
[ -x "$BIN" ] || "$ROOT/tools/check.sh" 1 >/dev/null
mkdir -p "$OUT"
"$BIN" --headless --path "$ROOT" --import >/dev/null 2>&1
CODE=0
for mode in $MODES; do
  json="$OUT/bench_${mode}${TAG}.json"
  log="$OUT/bench_${mode}${TAG}.log"
  rm -f "$json"
  case "$mode" in
    headless)
      "$BIN" --headless --path "$ROOT" res://scenes/bench/bench.tscn -- --seconds="$SECS" --out="$json" "${QARG[@]}" >"$log" 2>&1 ;;
    xvfb)
      if ! command -v xvfb-run >/dev/null; then echo "xvfb-run yok, çizimli koşu atlandı"; continue; fi
      xvfb-run -a -s "-screen 0 1280x720x24" "$BIN" --path "$ROOT" --rendering-driver opengl3 \
        res://scenes/bench/bench.tscn -- --seconds="$SECS" --out="$json" "${QARG[@]}" >"$log" 2>&1 ;;
  esac
  if [ -f "$json" ]; then
    echo "== $mode =="; cat "$json"; echo
  else
    echo "== $mode: SONUÇ YOK (günlük: $log) =="; tail -20 "$log"; CODE=1
  fi
  if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then echo "$mode: betik hatası (günlük: $log)"; CODE=1; fi
done
exit $CODE
