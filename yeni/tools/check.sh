#!/usr/bin/env bash
# Yeni oyunun denetimi: içe aktarma, hatasız açılış, birim testleri ve sürücüyle üç günlük bir koşu (1-2 dakika).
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
	local cikti kod i
	for i in 1 2; do                                        # motorun ses iş parçacığı hızlı koşuda ara sıra çöküyor (139): bir kez yinelenir
		cikti="$(timeout 400 "$BIN" --headless --audio-driver Dummy --path "$PROJE" "$@" 2>&1)"; kod=$?
		[ $kod -eq 139 ] || break
	done
	echo "== $ad"
	echo "$cikti" | grep -E "^(HATA|SONUÇ)|denetim," || true
	if echo "$cikti" | grep -E "$HATA" | grep -vE "$SAY" | head -20 | grep .; then echo "SONUÇ: HATA ($ad)"; exit 1; fi
	if [ $kod -ne 0 ]; then echo "SONUÇ: HATA ($ad, çıkış $kod)"; exit 1; fi
}
kos "içe aktarma" --import
kos "açılış" --quit-after 200
kos "testler" --fixed-fps 60 res://tests/testler.tscn
kos "sürücü iyi" --fixed-fps 60 res://tests/surucu/surucu.tscn -- tip=iyi tohum=1
kos "sürücü izci" --fixed-fps 60 res://tests/surucu/surucu.tscn -- tip=izci tohum=1
kos "sürücü acemi" --fixed-fps 60 res://tests/surucu/surucu.tscn -- tip=acemi tohum=1
echo "SONUÇ: TEMİZ"
