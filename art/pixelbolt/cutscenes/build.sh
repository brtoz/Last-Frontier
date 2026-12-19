#!/usr/bin/env bash
# B2: ara sahne panolarını yeniden üretir.
#   1) gen_panolar.mjs            -> art/pixelbolt/cutscenes/<sahne>_<n>.json (tarifler)
#   2) Pixelbolt render           -> assets/story/cutscenes/<sahne>_<n>.png (704x396)
#   3) Önizlemeler (Pillow varsa) -> art/onizleme/cutscenes/<sahne>.png (sahnenin panoları alt alta, 640x360 kesit)
# Kullanım: art/pixelbolt/cutscenes/build.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
PB="${PIXELBOLT:-npx -y pixelbolt@0.26.0}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
node "$HERE/gen_panolar.mjs"
DST="$ROOT/assets/story/cutscenes"
mkdir -p "$DST"
for recipe in "$HERE"/*.json; do
	name="$(basename "$recipe" .json)"
	$PB render "$recipe" --out "$TMP/$name" --plain --name "$name" >/dev/null
	cp "$TMP/$name/$name.png" "$DST/$name.png"
	echo "tamam: $name"
done
if python3 -c "import PIL" 2>/dev/null; then
	python3 "$HERE/onizleme.py" "$DST" "$ROOT/art/onizleme/cutscenes"
else
	echo "uyarı: Pillow yok, önizlemeler atlandı"
fi
