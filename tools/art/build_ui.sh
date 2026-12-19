#!/usr/bin/env bash
# X1: arayüz görsellerini tek komutla yeniden üretir (Pixelbolt 0.26.0, belirlenimci).
#   1) art/pixelbolt/ui/gen_ui.mjs -> art/pixelbolt/ui/*.json (tarifler)
#   2) Pixelbolt render            -> assets/ui/...
#   3) Önizlemeler (Pillow varsa)  -> art/onizleme/ui/ (8x)
# Kullanım: tools/art/build_ui.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PB="${PIXELBOLT:-npx -y pixelbolt@0.26.0}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
SRC="$ROOT/art/pixelbolt/ui"
PREV="$ROOT/art/onizleme/ui"
mkdir -p "$PREV" "$ROOT/assets/ui/portraits" "$ROOT/assets/ui/app_icon"
HAS_PIL=0
python3 -c "import PIL" 2>/dev/null && HAS_PIL=1

node "$SRC/gen_ui.mjs"

big() { # <png> <ölçek> <çıktı>
	[ $HAS_PIL = 1 ] || return 0
	python3 - "$1" "$2" "$3" <<'EOF'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGBA"); s = int(sys.argv[2])
bg = Image.new("RGBA", im.size, (40, 40, 44, 255)); bg.alpha_composite(im)
bg.resize((im.width * s, im.height * s), Image.NEAREST).save(sys.argv[3])
EOF
}

# Portreler (48x48)
PORTRAITS=(lider ece kemal leyla selim erdem telsiz genel leyla_notlari)
$PB render "$SRC/portraits.json" --out "$TMP/portraits" --plain --columns ${#PORTRAITS[@]} \
	--expect '{"width":48,"height":48}' >/dev/null
for n in "${PORTRAITS[@]}"; do cp "$TMP/portraits/frames/$n.png" "$ROOT/assets/ui/portraits/$n.png"; done
big "$TMP/portraits/portraits.png" 8 "$PREV/portraits_8x.png"

# Rol ve bina ikonları (16x16)
if [ -f "$SRC/icons_x1.json" ]; then
	NAMES=$(node -e 'const j=require(process.argv[1]);console.log(j.frames.map(f=>f.name).join(" "))' "$SRC/icons_x1.json")
	$PB render "$SRC/icons_x1.json" --out "$TMP/icons" --plain --columns 9 \
		--expect '{"width":16,"height":16,"transparent":true}' >/dev/null
	for n in $NAMES; do cp "$TMP/icons/frames/$n.png" "$ROOT/assets/ui/icon_$n.png"; done
	big "$TMP/icons/icons_x1.png" 8 "$PREV/icons_x1_8x.png"
fi

# Tek kareli görseller: <tarif> <çıktı>
still() {
	local name; name="$(basename "$1" .json)"
	[ -f "$1" ] || return 0
	$PB render "$1" --out "$TMP/$name" --plain >/dev/null
	cp "$TMP/$name/$name.png" "$2"
}
still "$SRC/menu_bg.json" "$ROOT/assets/ui/menu_bg.png"
still "$SRC/title.json" "$ROOT/assets/ui/title.png"
still "$SRC/panel.json" "$ROOT/assets/ui/panel_frame.png"
still "$SRC/app_icon_192.json" "$ROOT/assets/ui/app_icon/icon_192.png"
still "$SRC/app_icon_fg_432.json" "$ROOT/assets/ui/app_icon/icon_fg_432.png"
still "$SRC/app_icon_bg_432.json" "$ROOT/assets/ui/app_icon/icon_bg_432.png"
[ -f "$ROOT/assets/ui/menu_bg.png" ] && big "$ROOT/assets/ui/menu_bg.png" 2 "$PREV/menu_bg_2x.png"
[ -f "$ROOT/assets/ui/title.png" ] && big "$ROOT/assets/ui/title.png" 4 "$PREV/title_4x.png"
[ -f "$ROOT/assets/ui/app_icon/icon_192.png" ] && big "$ROOT/assets/ui/app_icon/icon_192.png" 2 "$PREV/app_icon_192_2x.png"
echo "tamam: arayüz görselleri üretildi"
