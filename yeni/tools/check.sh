#!/usr/bin/env bash
# Yeni oyunun denetimi: içe aktarma, hatasız açılış, birim testleri ve üç oyuncu tipiyle dört bölgenin başından sonuna koşular (2 dakikadan kısa).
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
# Çizim döngüsü kapalı koşar: sonucu değiştirmez, yaklaşık onda bir kısaltır.
SURUCU=(--fixed-fps 60 --disable-render-loop res://tests/surucu/surucu.tscn --)
export -f kos
export PROJE BIN HATA SAY
# Dört iş yan yana, uzun olan önce; her koşu kendi kaydına yazar. İyi oyuncu 1. bölgeden 2.'ye, acemi 2.'den 3.'ye kesintisiz geçer;
# izci 2.'yi tek başına, 3.'den 4.'yi kesintisiz oynar. Her bölgenin sonunda sıradakinin gelenler ve çantayla açıldığı denetlenir.
# Acemi her tohumda bitiremez (2. bölgede yaklaşık %79, 3.'de %72, 4.'de %67): burada yolun sonunu da denetlesin diye bitiren tohumu seçilidir. Denge buradan değil, 60 koşuluk ölçümden okunur.
printf '%s\n' \
	"sürücü acemi 2-3|${SURUCU[*]} tip=acemi tohum=202 bolge=2 giris=cekic,cekic,cekic,silah canta=19 son=3" \
	"sürücü izci 3-4|${SURUCU[*]} tip=izci tohum=2 bolge=3" \
	"sürücü iyi 1-2|${SURUCU[*]} tip=iyi tohum=1 son=2" \
	"sürücü acemi 1|${SURUCU[*]} tip=acemi tohum=1 son=1" \
	"sürücü izci 1|${SURUCU[*]} tip=izci tohum=1 son=1" \
	"sürücü izci 2, tek başına|${SURUCU[*]} tip=izci tohum=1 bolge=2 son=2" \
	"testler 1|--fixed-fps 60 --disable-render-loop res://tests/testler.tscn -- parca=1/4" \
	"testler 2|--fixed-fps 60 --disable-render-loop res://tests/testler.tscn -- parca=2/4" \
	"testler 3|--fixed-fps 60 --disable-render-loop res://tests/testler.tscn -- parca=3/4" \
	"testler 4|--fixed-fps 60 --disable-render-loop res://tests/testler.tscn -- parca=4/4" \
	| xargs -d '\n' -P 4 -I{} bash -c 'IFS="|" read -r ad arg <<< "$1"; read -ra a <<< "$arg"; c="$(kos "$ad" "${a[@]}")"; k=$?; echo "$c"; exit $k' _ {} || exit 1
echo "SONUÇ: TEMİZ"
