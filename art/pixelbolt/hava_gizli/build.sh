#!/usr/bin/env bash
# A4: gizli oda çizimleri ve ekipman ikonları (Pixelbolt 0.26.0, KARARLAR 43/44).
#   art/pixelbolt/hava_gizli/build.sh           tarifleri (python) yeniden yazar ve işler
# Çıktı:
#   assets/environment/secrets/<id>/<id>.png + <id>_frames.tres   (secret_wall, secret_hatch, secret_tunnel)
#   assets/ui/equipment/<ekipman>.png                              (16x16, 8 ikon)
#   önizleme: art/onizleme/hava_gizli/*.png (8x / 6x)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
PB="${PIXELBOLT:-npx -y pixelbolt@0.26.0}"
BG="#2b2b2e"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

python3 "$HERE/tarif_ikon.py" >/dev/null
python3 "$HERE/tarif_gizli.py" >/dev/null
PREV="$ROOT/art/onizleme/hava_gizli"
mkdir -p "$PREV"

for NAME in secret_wall secret_hatch secret_tunnel; do
	OUT="$ROOT/assets/environment/secrets/$NAME"
	mkdir -p "$OUT"
	$PB render "$HERE/$NAME.json" --out "$TMP/$NAME" --plain --name "$NAME" \
		--expect '{"width":48,"height":48,"transparent":true}' >"$TMP/$NAME.log" 2>&1 || { cat "$TMP/$NAME.log"; exit 1; }
	cp "$TMP/$NAME/$NAME.png" "$OUT/$NAME.png"
	node "$ROOT/tools/art/lib/godot_tres.mjs" "$TMP/$NAME/$NAME.tres" "$OUT/${NAME}_frames.tres" "res://assets/environment/secrets/$NAME/$NAME.png"
	$PB render "$HERE/$NAME.json" --out "$TMP/$NAME-6x" --plain --name "$NAME" --scale 6 \
		--changes "[{\"set\":\"background\",\"value\":\"$BG\"}]" >/dev/null 2>&1
	cp "$TMP/$NAME-6x/$NAME.png" "$PREV/$NAME.png"
	echo "environment/secrets/$NAME"
done

ICONS=(fener buyuk_canta durbun alet_cantasi saglam_botlar sahra_cantasi gaz_maskesi telsiz_yukseltici)
$PB render "$HERE/equipment_icons.json" --out "$TMP/icons" --plain --columns ${#ICONS[@]} \
	--expect '{"width":16,"height":16,"transparent":true}' >/dev/null
mkdir -p "$ROOT/assets/ui/equipment"
for n in "${ICONS[@]}"; do cp "$TMP/icons/frames/$n.png" "$ROOT/assets/ui/equipment/$n.png"; done
$PB render "$HERE/equipment_icons.json" --out "$TMP/icons8" --plain --columns ${#ICONS[@]} --scale 8 \
	--changes "[{\"set\":\"background\",\"value\":\"$BG\"}]" >/dev/null 2>&1
cp "$TMP/icons8/equipment_icons.png" "$PREV/equipment_icons.png"
echo "ui/equipment: ${#ICONS[@]} ikon"
