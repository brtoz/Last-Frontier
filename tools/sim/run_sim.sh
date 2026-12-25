#!/usr/bin/env bash
# Bot koşusu (B3): projeyi geçici bir kopyaya alır, kopyaya override.cfg yazar (SimStory + SimDenge autoload,
# ayrı kullanıcı klasörü), test_map'i ekransız çalıştırır. Depodaki asıl klasöre override.cfg YAZILMAZ;
# bu yüzden aynı anda birden çok koşu ve tools/test.sh güvenle çalışır.
# Kullanım: tools/sim/run_sim.sh <ad> [oyun argümanları...]
#   ör. tools/sim/run_sim.sh varsayilan_s1 days=30 seed=1
#       tools/sim/run_sim.sh zorla_s1 days=30 force surrender seed=1
#       tools/sim/run_sim.sh yardim12_s1 days=30 final_day=12 seed=1
#       tools/sim/run_sim.sh eko_s1 days=30 economy=1 seed=1
#       tools/sim/run_sim.sh eko_ikmalsiz_s1 days=30 economy=1 seed=1 ikmal=0   (bot ikmal ödemez, bonus seçmez; bonus=0 / destek=0 ayrı ayrı)
# Çıktı: ${SIM_OUT:-/tmp/son-sinir-sim}/<ad>.log  (DENGE_SONUC, GECE_OZET, GUN_OZET satırları)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VER="4.4.1-stable"
BIN="${GODOT_BIN:-${GODOT_CACHE:-$HOME/.cache/godot}/Godot_v${VER}_linux.x86_64}"
NAME="${1:?ad gerekli}"; shift
OUT="${SIM_OUT:-${TMPDIR:-/tmp}/son-sinir-sim}"
WORK="$OUT/work_$NAME"
[ -x "$BIN" ] || "$ROOT/tools/check.sh" 1 >/dev/null
mkdir -p "$OUT"
rm -rf "$WORK"
mkdir -p "$WORK"
( cd "$ROOT" && tar --exclude=.git --exclude=override.cfg -cf - . ) | ( cd "$WORK" && tar -xf - )
USERDIR="son-sinir-sim-$NAME"
cat > "$WORK/override.cfg" <<CFG
[application]
config/use_custom_user_dir=true
config/custom_user_dir_name="$USERDIR"

[autoload]
SimStory="*res://tools/sim/sim_story.gd"
SimDenge="*res://tools/sim/sim_denge.gd"
CFG
rm -rf "$HOME/.local/share/$USERDIR"
"$BIN" --headless --path "$WORK" --import >/dev/null 2>&1
timeout "${SIM_TIMEOUT:-3600}" "$BIN" --headless --path "$WORK" res://scenes/world/test_map.tscn -- "$@" >"$OUT/$NAME.log" 2>&1
CODE=$?
rm -rf "$WORK" "$HOME/.local/share/$USERDIR"
echo "$NAME bitti (kod $CODE): $(grep -m1 DENGE_SONUC "$OUT/$NAME.log" | cut -c1-200)"
grep -c "SCRIPT ERROR" "$OUT/$NAME.log" | sed "s/^/$NAME SCRIPT ERROR sayısı: /"
exit $CODE
