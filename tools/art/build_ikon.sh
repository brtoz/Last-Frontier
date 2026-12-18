#!/usr/bin/env bash
# V3: UI ikonlarını (16x16) tek komutla yeniden üretir.
#   art/pixelbolt/ui/icons.json (elle yazılmış tarif, her kare bir ikon) -> assets/ui/icon_<ad>.png
#   Önizleme (Pillow varsa): art/onizleme/ui/icons_8x.png
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PB="${PIXELBOLT:-npx -y pixelbolt@latest}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ICONS=(wood metal food ammo medicine fuel health day night build upgrade)
$PB render "$ROOT/art/pixelbolt/ui/icons.json" --out "$TMP/r" --plain --columns ${#ICONS[@]} \
	--expect '{"width":16,"height":16,"transparent":true}' >/dev/null
mkdir -p "$ROOT/assets/ui" "$ROOT/art/onizleme/ui"
for n in "${ICONS[@]}"; do cp "$TMP/r/frames/$n.png" "$ROOT/assets/ui/icon_$n.png"; done
if python3 -c "import PIL" 2>/dev/null; then
	python3 "$ROOT/tools/art/onizleme.py" serit "$TMP/r/icons.png" 16 16 "$ROOT/art/onizleme/ui/icons_8x.png"
fi
echo "tamam: ${#ICONS[@]} ikon"
