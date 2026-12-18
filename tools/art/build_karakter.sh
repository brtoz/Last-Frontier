#!/usr/bin/env bash
# V1 karakter varlıklarını Pixelbolt kaynaklarından yeniden üretir.
# Kullanım: tools/art/build_karakter.sh [id ...]   (boşsa hepsi: player, worker, ..., denek0)
# Gerekenler: Node 22+, ağ (ilk çalıştırmada npx pixelbolt paketini indirir). Anahtar gerekmez.
# Adımlar: karakter_kaynak.mjs → art/pixelbolt/<kat>/<id>.json
#          pixelbolt compile + render → geçici klasör
#          karakter_paketle.mjs → assets/<kat>/<id>/ ve art/onizleme/<kat>/
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
export PIXELBOLT="${PIXELBOLT:-pixelbolt@0.26.0}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$ROOT"
node tools/art/karakter_kaynak.mjs "$@" | while IFS=/ read -r CAT ID; do
	SRC="art/pixelbolt/$CAT/$ID.json"
	npx -y "$PIXELBOLT" compile "$SRC" --out "$WORK/$ID.recipe.json" > "$WORK/$ID.compile.log"
	if ! grep -q '"ok": *true' "$WORK/$ID.compile.log"; then cat "$WORK/$ID.compile.log"; exit 1; fi
	if ! grep -q '"warnings": *\[\]' "$WORK/$ID.compile.log"; then echo "UYARI ($ID):"; grep -A50 '"warnings"' "$WORK/$ID.compile.log" | head -20; fi
	npx -y "$PIXELBOLT" render "$WORK/$ID.recipe.json" --out "$WORK/$ID" --scale 1 --plain > /dev/null
	node tools/art/karakter_paketle.mjs "$CAT" "$ID" "$WORK/$ID.recipe.json" "$WORK/$ID/frames"
done
