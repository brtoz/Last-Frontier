#!/usr/bin/env bash
# V3: parallax katmanlarını tek komutla yeniden üretir.
#   1) tools/art/gen_arkaplan.mjs  -> art/pixelbolt/environment/<bölge>_layer_<n>.json (tarifler)
#   2) Pixelbolt render            -> assets/environment/<bölge>/layer_<n>.png
#   3) Önizlemeler (Pillow varsa)  -> art/onizleme/environment/
# Kullanım: tools/art/build_arkaplan.sh [bölge ...]   (boşsa 9 bölge)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PB="${PIXELBOLT:-npx -y pixelbolt@latest}"
REGIONS=("$@")
[ ${#REGIONS[@]} -gt 0 ] || REGIONS=(orman baslangic kasaba askeri yeralti hastane sanayi sehir siginak)
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

node "$ROOT/tools/art/gen_arkaplan.mjs"
PREV="$ROOT/art/onizleme/environment"
mkdir -p "$PREV"
HAS_PIL=0
python3 -c "import PIL" 2>/dev/null && HAS_PIL=1
for r in "${REGIONS[@]}"; do
	dst="$ROOT/assets/environment/$r"
	mkdir -p "$dst"
	for n in 1 2 3; do
		recipe="$ROOT/art/pixelbolt/environment/${r}_layer_${n}.json"
		$PB render "$recipe" --out "$TMP/${r}_$n" --plain --name "layer_$n" >/dev/null
		cp "$TMP/${r}_$n/layer_$n.png" "$dst/layer_$n.png"
		[ $HAS_PIL = 1 ] && python3 "$ROOT/tools/art/onizleme.py" katman "$dst/layer_$n.png" "$PREV/${r}_layer_${n}_8x.png"
	done
	[ $HAS_PIL = 1 ] && python3 "$ROOT/tools/art/onizleme.py" bilesik "$dst" "$PREV/${r}_bilesik.png"
	echo "tamam: $r"
done
[ $HAS_PIL = 1 ] || echo "uyarı: Pillow yok, önizlemeler atlandı"
