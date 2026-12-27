#!/usr/bin/env bash
# Yeni oyunun denetimi: içe aktarma, hatasız açılış, birim testleri ve üç oyuncu tipiyle bölgenin başından sonuna birer koşu (1-2 dakika).
# Kullanım: yeni/tools/check.sh        (GODOT_BIN ile Godot 4.4.1 gösterilir)
set -uo pipefail
PROJE="$(cd "$(dirname "$0")/.." && pwd)"
BIN="${GODOT_BIN:-${GODOT_CACHE:-$HOME/.cache/godot}/Godot_v4.4.1-stable_linux.x86_64}"
[ -x "$BIN" ] || { echo "Godot bulunamadı: GODOT_BIN ayarlayın"; exit 2; }
# Kapanıştaki motor uyarıları dışında her hata satırı denetimi düşürür.
HATA='SCRIPT ERROR|Parse Error|Failed to load|ERROR: '
SAY='resources still in use at exit'
kos() {
	local ad="$1"; shift
	local cikti kod
	cikti="$(timeout 400 "$BIN" --headless --audio-driver Dummy --path "$PROJE" "$@" 2>&1)"; kod=$?
	echo "== $ad"
	echo "$cikti" | grep -E "^(HATA|SONUÇ)|denetim," || true
	if echo "$cikti" | grep -E "$HATA" | grep -vE "$SAY" | head -20 | grep .; then echo "SONUÇ: HATA ($ad)"; return 1; fi
	if [ $kod -ne 0 ]; then echo "SONUÇ: HATA ($ad, çıkış $kod)"; return 1; fi
}
kos "içe aktarma" --import || exit 1
kos "açılış" --quit-after 200 || exit 1
kos "testler" --fixed-fps 60 res://tests/testler.tscn || exit 1
isler=()                                                    # üç oyuncu yan yana koşar; her biri kendi kaydına yazar
for tip in iyi izci acemi; do
	kos "sürücü $tip" --fixed-fps 60 res://tests/surucu/surucu.tscn -- tip=$tip tohum=1 &
	isler+=($!)
done
kod=0
for i in "${isler[@]}"; do wait "$i" || kod=1; done
[ $kod -eq 0 ] || exit 1
echo "SONUÇ: TEMİZ"
