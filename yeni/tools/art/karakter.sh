#!/usr/bin/env bash
# Köylü ve Ece şeritlerini üretir (Pixelbolt; ilk çalıştırmada ağ ister). Kök çizim araçları bir geçici kopyada
# genişletilir, kök dosyalar değişmez. Çıktı: yeni/assets/karakter/{villager,ece}_<anim>.png
set -euo pipefail
BURASI="$(cd "$(dirname "$0")" && pwd)"; KOK="$(cd "$BURASI/../../.." && pwd)"
IS="$(mktemp -d)"; trap 'rm -rf "$IS"' EXIT
mkdir -p "$IS/tools"; cp -r "$KOK/tools/art" "$IS/tools/art"
python3 - "$IS/tools/art" "$BURASI/karakter_ek.mjs" <<'P'
import sys, re
d, ek = sys.argv[1:]
y = d + '/karakter_kaynak.mjs'; s = open(y).read()
# unit() gövdesinin iskelet bölümü ayrı işlev olur: govde(id, R)
i = s.index('function unit(id) {'); j = s.index('\tconst A = ANIM.unit;', i)
g = s[i:j].replace('function unit(id) {\n\tconst R = UNIT_ROLES[id];', 'function govde(id, R) {') + '\treturn { src, rig };\n}\n'
g = g.replace('angle: -110 });', 'angle: id === "ece" ? -80 : -110 });')
k = s.index('export function buildAll')
s = s[:k] + g + open(ek).read() + '\n' + s[k:]
open(y, 'w').write(s)
p = d + '/karakter_paketle.mjs'; s = open(p).read()
s = s.replace('player: "player",', 'player: "player", villager: "villager", ece: "ece",')
i = s.index('\tfor (const r of rows) {'); j = s.index('\treturn report;', i)   # önizleme gif'i gerekmez
open(p, 'w').write(s[:i] + s[j:])
P
"$IS/tools/art/build_karakter.sh" villager ece
mkdir -p "$KOK/yeni/assets/karakter"
cp "$IS"/assets/units/villager/villager_*.png "$IS"/assets/units/ece/ece_*.png "$KOK/yeni/assets/karakter/"
