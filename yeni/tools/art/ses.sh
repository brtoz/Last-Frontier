#!/usr/bin/env bash
# Kullanılan sesleri kök assets/audio'dan kopyalar; çekiç ve hurda seslerinden tek vuruş keser (ffmpeg).
set -euo pipefail
KOK="$(cd "$(dirname "$0")/../../.." && pwd)"; G="$KOK/assets/audio"; C="$KOK/yeni/assets/ses"; mkdir -p "$C"
for a in music_day music_night music_menu music_story; do cp "$G/music/$a.ogg" "$C/"; done
for a in amb_forest amb_night amb_wind; do cp "$G/ambience/$a.ogg" "$C/"; done
for a in step step_b nightfall dawn rifle_shot zombie_attack zombie_death melee_hit player_hurt player_death unit_hurt \
	build_done upgrade building_collapse cache_open rescue dialogue_open game_over; do cp "$G/sfx/sfx_$a.ogg" "$C/$a.ogg"; done
kes() { ffmpeg -v error -y -ss "$2" -t "$3" -i "$G/sfx/$1.ogg" -af "afade=t=out:st=$(python3 -c "print($3-0.05)"):d=0.05" -c:a libvorbis -q:a 4 "$C/$4.ogg"; }
kes sfx_hammer_a 0.555 0.22 cekic_a
kes sfx_hammer_b 0.975 0.22 cekic_b
kes sfx_gather_metal 0 0.2 hurda
# Gürültüden iki ses: çalı hışırtısı ve kanat çırpması
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=1.1:c=pink:s=7:a=0.9" -af "highpass=f=900,lowpass=f=5200,volume='(0.15+0.85*pow(abs(sin(9*t)*sin(23*t+1)),1.5))*sin(PI*t/1.1)':eval=frame,loudnorm=I=-20:TP=-3" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/hisirti.ogg"
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=0.7:c=brown:s=3:a=0.9" -af "highpass=f=250,lowpass=f=2600,volume='pow(abs(sin(38*t)),3)*(1-t/0.7)':eval=frame,loudnorm=I=-20:TP=-3" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/kanat.ogg"
