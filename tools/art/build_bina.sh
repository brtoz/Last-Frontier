#!/usr/bin/env bash
# V2 bina ve nesne varlıklarını Pixelbolt tariflerinden üretir.
#   tools/art/build_bina.sh            art/pixelbolt/{buildings,environment}/*.json tariflerini işler
#   tools/art/build_bina.sh --tarif    önce tarifleri yeniden yazar (tools/art/bina_tarif.mjs), sonra işler
#   tools/art/build_bina.sh [--tarif] storage wall ...   yalnızca bu kimlikler
# Çıktı: assets/<kat>/<id>/<id>.png + <id>_frames.tres, önizlemeler art/onizleme/<kat>/ (4x, koyu gri).
# X2: binalar için ayrıca pencere ışığı katmanı assets/buildings/<id>/<id>_light.png + <id>_light_frames.tres
#     (tools/art/bina_isik.mjs; tarifler art/pixelbolt/buildings/<id>_light.json).
# A2: Aşama 9 binaları tools/art/bina_binalar2.mjs'te; yönetim ekranı ikonları (16x16)
#     art/pixelbolt/buildings/icons_a2.icons.json -> assets/ui/icon_bld_<id>.png (kimlik: icons).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PIXELBOLT="${PIXELBOLT:-npx -y pixelbolt@0.26.0}"
export PIXELBOLT
BG="#2b2b2e"

TARIF=0
IDS=()
for a in "$@"; do
	if [ "$a" = "--tarif" ]; then TARIF=1; else IDS+=("$a"); fi
done
if [ "$TARIF" = 1 ]; then node "$ROOT/tools/art/bina_tarif.mjs" "${IDS[@]}"; fi
# X2: pencere ışığı katmanı tarifleri (<id>_light.json) bina tariflerinden türetilir.
node "$ROOT/tools/art/bina_isik.mjs" "${IDS[@]}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

want() {
	[ ${#IDS[@]} -eq 0 ] && return 0
	for i in "${IDS[@]}"; do [ "$i" = "$1" ] || [ "${i}_light" = "$1" ] && return 0; done
	return 1
}

for KAT in buildings environment; do
	for RECIPE in "$ROOT"/art/pixelbolt/$KAT/*.json; do
		NAME="$(basename "$RECIPE" .json)"
		case "$NAME" in *.bodies|*.autotile|*.scene|*.icons) continue ;; esac
		want "$NAME" || continue
		OUT="$ROOT/assets/$KAT/$NAME"
		# X2: ışık katmanı binanın kendi klasörüne (assets/buildings/<id>/<id>_light.png)
		case "$NAME" in *_light) OUT="$ROOT/assets/$KAT/${NAME%_light}" ;; esac
		PREV="$ROOT/art/onizleme/$KAT"
		mkdir -p "$OUT" "$PREV"
		$PIXELBOLT render "$RECIPE" --out "$TMP/$NAME" --plain --name "$NAME" >"$TMP/$NAME.log" 2>&1 \
			|| { cat "$TMP/$NAME.log"; exit 1; }
		cp "$TMP/$NAME/$NAME.png" "$OUT/$NAME.png"
		node "$ROOT/tools/art/lib/godot_tres.mjs" "$TMP/$NAME/$NAME.tres" "$OUT/${NAME}_frames.tres" "res://${OUT#$ROOT/}/$NAME.png"
		# önizleme: bütün sayfa 8x koyu gri üstünde + çok kareli animasyonların GIF'leri
		$PIXELBOLT render "$RECIPE" --out "$TMP/$NAME-8x" --plain --name "$NAME" --scale 4 \
			--changes "[{\"set\":\"background\",\"value\":\"$BG\"}]" >/dev/null 2>&1
		cp "$TMP/$NAME-8x/$NAME.png" "$PREV/$NAME.png"
		rm -f "$PREV/${NAME}_"*.gif
		node -e '
			const r = require(process.argv[1]);
			for (const [a, v] of Object.entries(r.animations)) if (v.frames.length > 1) console.log(a);
		' "$RECIPE" | while read -r ANIM; do
			$PIXELBOLT gif "$RECIPE" --animation "$ANIM" --scale 4 --background "$BG" --out "$PREV/${NAME}_${ANIM}.gif" >/dev/null 2>&1
		done
		echo "$KAT/$NAME"
	done
done

# zemin karoları (isteğe bağlı, Art Bible 7): Pixelbolt autotile kaynağından 16x16 tek kareler
if want ground; then
	G="$ROOT/art/pixelbolt/environment/ground/ground.autotile.json"
	GOUT="$ROOT/assets/environment/ground"
	mkdir -p "$GOUT" "$ROOT/art/onizleme/environment"
	$PIXELBOLT autotile "$G" --out "$TMP/ground.json" --preview "$TMP/ground_map.png" >/dev/null
	# blob maskeleri: üst = D+GD+G+GB+B (124), dolgu 255, sol uç 28, sağ uç 112
	for pair in top_a:124-a top_b:124-b top_c:124-c fill:255-a edge_l:28-a edge_r:112-a; do
		$PIXELBOLT still "$TMP/ground.json" --frame "ground-${pair#*:}" --out "$GOUT/ground_${pair%%:*}.png" --force >/dev/null
	done
	cp "$TMP/ground_map.png" "$ROOT/art/onizleme/environment/ground_harita.png"
	echo "environment/ground"
fi

# A2: Aşama 9 binalarının yönetim ekranı ikonları (16x16, X1 ikonlarıyla aynı palet ve kontur)
if want icons; then
	ICR="$ROOT/art/pixelbolt/buildings/icons_a2.icons.json"
	NAMES=$(node -e 'const j=require(process.argv[1]);console.log(j.frames.map(f=>f.name).join(" "))' "$ICR")
	$PIXELBOLT render "$ICR" --out "$TMP/icons_a2" --plain --columns 7 \
		--expect '{"width":16,"height":16,"transparent":true}' >"$TMP/icons_a2.log" 2>&1 || { cat "$TMP/icons_a2.log"; exit 1; }
	for n in $NAMES; do cp "$TMP/icons_a2/frames/$n.png" "$ROOT/assets/ui/icon_$n.png"; done
	$PIXELBOLT render "$ICR" --out "$TMP/icons_a2_8x" --plain --columns 7 --scale 8 \
		--changes "[{\"set\":\"background\",\"value\":\"$BG\"}]" >/dev/null 2>&1
	mkdir -p "$ROOT/art/onizleme/ui"
	cp "$TMP/icons_a2_8x/icons_a2.png" "$ROOT/art/onizleme/ui/icons_a2_8x.png"
	echo "ui/icons_a2"
fi
# Sonra ortamın renk ailesi (KARARLAR 118): python3 tools/art/renk_ailesi.py
