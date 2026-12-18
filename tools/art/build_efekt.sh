#!/usr/bin/env bash
# V3: efektleri tek komutla yeniden üretir.
#   1) Tarif: Pixelbolt ön ayarından (compile --preset ... --size --frames [--recolor]) ya da elle yazılmış
#      kaynaktan (art/pixelbolt/effects/<id>.fx.json) -> art/pixelbolt/effects/<id>.json
#   2) Pixelbolt render -> assets/effects/<id>/<id>.png (tek satır şerit) + <id>_frames.tres
#   3) Önizleme (Pillow varsa) -> art/onizleme/effects/<id>_8x.png ve <id>.gif
# Kare sayısı, FPS ve döngü ART-BIBLE 5 ve V3 görev tanımına göre.
# Kullanım: tools/art/build_efekt.sh [id ...]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PB="${PIXELBOLT:-npx -y pixelbolt@latest}"
SRC="$ROOT/art/pixelbolt/effects"
PREV="$ROOT/art/onizleme/effects"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$SRC" "$PREV"

# id | boyut | kare | fps | döngü | kaynak (preset:<ad> [ek seçenekler] ya da src) | son işlem
SPECS=(
	"campfire|16x24|4|6|true|preset:campfire|"
	"lamp_flame|16x24|4|6|true|preset:torch|--strip-stamps --ground"
	"build_sparkle|48x48|4|10|false|preset:coin-sparkle|"
	"dust|48x48|6|12|false|preset:smoke-puff --recolor earth greys|--ground"
	"hit_spark|16x16|3|16|false|src|"
	"spit|16x16|4|12|false|src|"
	"muzzle_flash|16x16|3|24|false|src|"
	"explosion|48x48|8|16|false|preset:explosion|"
	"blood_zombie|16x16|4|14|false|src|"
	"blood_human|16x16|4|14|false|src|"
)

HAS_PIL=0
python3 -c "import PIL" 2>/dev/null && HAS_PIL=1
for spec in "${SPECS[@]}"; do
	IFS='|' read -r id size frames fps loop source post <<<"$spec"
	if [ $# -gt 0 ] && [[ " $* " != *" $id "* ]]; then continue; fi
	recipe="$SRC/$id.json"
	if [ "$source" = src ]; then
		$PB compile "$SRC/$id.fx.json" --size "$size" --frames "$frames" --out "$TMP/$id.json" >/dev/null
	else
		preset="${source#preset:}"
		name="${preset%% *}"
		extra=""
		[ "$preset" != "$name" ] && extra="${preset#* }"
		if [[ "$extra" == --recolor* ]]; then
			$PB compile --preset "$name" --recolor "${extra#--recolor }" --size "$size" --frames "$frames" --name "$id" --out "$TMP/$id.json" >/dev/null
		else
			$PB compile --preset "$name" --size "$size" --frames "$frames" --name "$id" --out "$TMP/$id.json" >/dev/null
		fi
	fi
	# shellcheck disable=SC2086
	[ -n "$post" ] && node "$ROOT/tools/art/fx_post.mjs" recipe "$TMP/$id.json" $post
	cp "$TMP/$id.json" "$recipe"
	dst="$ROOT/assets/effects/$id"
	mkdir -p "$dst"
	$PB render "$recipe" --out "$TMP/r_$id" --plain --name "$id" --columns "$frames" \
		--expect "{\"width\":${size%x*},\"height\":${size#*x},\"frames\":$frames,\"transparent\":true}" >"$TMP/$id.render.json"
	if grep -q '"misses"' "$TMP/$id.render.json"; then cat "$TMP/$id.render.json"; exit 1; fi
	cp "$TMP/r_$id/$id.png" "$dst/$id.png"
	cp "$TMP/r_$id/$id.tres" "$dst/${id}_frames.tres"
	node "$ROOT/tools/art/fx_post.mjs" tres "$dst/${id}_frames.tres" "res://assets/effects/$id/$id.png" "$fps" "$loop"
	if [ $HAS_PIL = 1 ]; then
		python3 "$ROOT/tools/art/onizleme.py" serit "$dst/$id.png" "${size%x*}" "${size#*x}" "$PREV/${id}_8x.png"
		python3 "$ROOT/tools/art/onizleme.py" gif "$dst/$id.png" "${size%x*}" "${size#*x}" "$fps" "$PREV/$id.gif"
	fi
	echo "tamam: $id ($size, $frames kare @$fps, döngü $loop)"
done
