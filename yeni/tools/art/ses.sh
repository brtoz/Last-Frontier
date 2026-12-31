#!/usr/bin/env bash
# Kullanılan sesleri kök assets/audio'dan kopyalar; çekiç ve hurda seslerinden tek vuruş keser (ffmpeg).
set -euo pipefail
KOK="$(cd "$(dirname "$0")/../../.." && pwd)"; G="$KOK/assets/audio"; C="$KOK/yeni/assets/ses"; mkdir -p "$C"
for a in music_day music_night music_menu music_story; do cp "$G/music/$a.ogg" "$C/"; done
for a in amb_forest amb_night amb_wind amb_rain; do cp "$G/ambience/$a.ogg" "$C/"; done
for a in step step_b nightfall dawn rifle_shot zombie_attack zombie_death melee_hit player_hurt player_death unit_hurt \
	build_done upgrade building_collapse cache_open rescue dialogue_open game_over; do cp "$G/sfx/sfx_$a.ogg" "$C/$a.ogg"; done
cp "$G/sfx/sfx_spitter_spit.ogg" "$C/tukur.ogg"; cp "$G/sfx/sfx_unit_healed.ogg" "$C/iyilesti.ogg"
kes() { ffmpeg -v error -y -ss "$2" -t "$3" -i "$G/sfx/$1.ogg" -af "afade=t=out:st=$(python3 -c "print($3-0.05)"):d=0.05" -c:a libvorbis -q:a 4 "$C/$4.ogg"; }
kes sfx_hammer_a 0.555 0.22 cekic_a
kes sfx_hammer_b 0.975 0.22 cekic_b
kes sfx_gather_metal 0 0.2 hurda
# Gürültüden iki ses: çalı hışırtısı ve kanat çırpması
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=1.1:c=pink:s=7:a=0.9" -af "highpass=f=900,lowpass=f=5200,volume='(0.15+0.85*pow(abs(sin(9*t)*sin(23*t+1)),1.5))*sin(PI*t/1.1)':eval=frame,loudnorm=I=-20:TP=-3" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/hisirti.ogg"
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=0.7:c=brown:s=3:a=0.9" -af "highpass=f=250,lowpass=f=2600,volume='pow(abs(sin(38*t)),3)*(1-t/0.7)':eval=frame,loudnorm=I=-20:TP=-3" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/kanat.ogg"
# Baskın ve araç: düdük, fitil, patlama, motorun rölantisi (döngü) ve kalkışı
uret() { ffmpeg -v error -y -f lavfi -i "$2" ${4:+$4} -af "$3" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/$1.ogg"; }
uret duduk "aevalsrc='0.5*sin(2*PI*2150*t+3*sin(2*PI*34*t))*min(1,t*40)*min(1,max(0,0.55-t)*14)':d=0.6" "loudnorm=I=-22:TP=-4"
uret fitil "anoisesrc=d=1.2:c=white:s=5:a=0.8" "highpass=f=2600,lowpass=f=9000,volume='(0.35+0.65*pow(abs(sin(31*t)*sin(47*t+1)),2))*min(1,t*20)*min(1,(1.2-t)*20)':eval=frame,loudnorm=I=-24:TP=-5"
ffmpeg -v error -y -f lavfi -i "anoisesrc=d=2.6:c=brown:s=9:a=1" -f lavfi -i "aevalsrc='0.9*sin(2*PI*(34*t+14*(1-exp(-3*t))))*exp(-2.1*t)':d=2.6" -i "$G/sfx/sfx_building_collapse.ogg" \
	-filter_complex "[0]lowpass=f=1400,volume='min(1,t*200)*exp(-2.3*t)*2.2':eval=frame[a];[2]volume=0.8[c];[a][1][c]amix=inputs=3:duration=first:normalize=0,alimiter=limit=0.9,afade=t=out:st=2.2:d=0.4" -ar 44100 -ac 1 -c:a libvorbis -q:a 5 "$C/patlama.ogg"
uret motor "aevalsrc='0.35*(1+0.25*sin(2*PI*2*t))*(sin(2*PI*46*t)+0.6*sin(2*PI*92*t+0.4)+0.35*sin(2*PI*138*t+1)+0.2*sin(2*PI*230*t))*(0.55+0.45*sin(2*PI*23*t))':d=2" "lowpass=f=900,volume=0.55"
cp "$G/sfx/sfx_vehicle_travel.ogg" "$C/arac_kalkis.ogg"
# Baskın ve yolculuğun küçük sesleri: çekilen bez, araba tekerinin gıcırtısı, yuvanın uğultusu, takılan parça, araç kapısı, korna
uret bayrak "anoisesrc=d=1.0:c=pink:s=11:a=0.9" "highpass=f=180,lowpass=f=1900,volume='pow(abs(sin(15*t+1.5*sin(4*t))),6)*(1-0.5*t)*min(1,(1.0-t)*8)':eval=frame,loudnorm=I=-21:TP=-4"
uret gicir "aevalsrc='0.4*sin(2*PI*(1180*t+26*sin(2*PI*5*t)))*(0.6+0.4*sin(2*PI*61*t))*pow(sin(PI*min(1,t/0.26)),2)+0.3*sin(2*PI*(980*t+20*sin(2*PI*6*t)))*pow(sin(PI*min(1,max(0,t-0.3)/0.2)),2)':d=0.52" "lowpass=f=3200,loudnorm=I=-27:TP=-8"
uret ugultu "aevalsrc='(0.5*sin(2*PI*(41*t+3*sin(2*PI*0.7*t)))+0.3*sin(2*PI*(63*t+4*sin(2*PI*0.9*t)))+0.35*(random(0)-0.5))*pow(sin(PI*t/2.8),1.4)*(0.75+0.25*sin(2*PI*9*t))':d=2.8" "lowpass=f=420,lowpass=f=700,loudnorm=I=-18:TP=-3"
uret parca "aevalsrc='(0.5*sin(2*PI*640*t)+0.35*sin(2*PI*1510*t)+0.2*sin(2*PI*2730*t))*exp(-26*mod(t,0.11))*lt(t,0.33)*0.5+(0.6*sin(2*PI*210*t)+0.4*sin(2*PI*930*t)+0.25*sin(2*PI*1870*t))*exp(-9*max(0,t-0.4))*gte(t,0.4)':d=0.95" "lowpass=f=6500,loudnorm=I=-22:TP=-4"
uret kapi "aevalsrc='(0.8*sin(2*PI*(78*t+2*(1-exp(-30*t))))*exp(-16*t)+0.5*(random(0)-0.5)*exp(-60*t)+0.25*sin(2*PI*1240*t)*exp(-70*t))+0.3*(random(1)-0.5)*exp(-90*max(0,t-0.07))*gte(t,0.07)':d=0.45" "lowpass=f=4200,loudnorm=I=-20:TP=-3"
uret korna "aevalsrc='(sin(2*PI*392*t)+0.7*sin(2*PI*494*t)+0.4*sin(2*PI*784*t)+0.3*sin(2*PI*988*t))*0.25*(min(1,t*60)*min(1,max(0,0.13-t)*60)+min(1,max(0,t-0.22)*60)*min(1,max(0,0.62-t)*30))':d=0.7" "lowpass=f=2600,loudnorm=I=-23:TP=-6"
# Uzaktan duyulan haber: asılı ray parçasına üç vuruş
uret alarm "aevalsrc='(0.5*sin(2*PI*523*t)+0.42*sin(2*PI*1187*t)+0.3*sin(2*PI*2093*t)+0.16*sin(2*PI*3310*t))*(exp(-5*mod(t,0.34))*lt(t,1.02)+exp(-5*(t-0.68))*gte(t,1.02))*min(1,mod(t,0.34)*400+gte(t,1.02))':d=1.9" "lowpass=f=3000,aecho=0.8:0.5:90|170:0.3|0.18,loudnorm=I=-23:TP=-6"
# 2. bölge: Tüküren'in şişen boğazı (tükürene dek 1,6 sn yükselir), tükürüğün düşüşü, demir kapının sürgüsü, bozulan motor, karyola yayı
uret hirilti "aevalsrc='(0.55*sin(2*PI*(62*t+22*t*t))+0.35*sin(2*PI*(124*t+44*t*t)+0.7)+0.5*(random(0)-0.5))*(0.35+0.65*pow(abs(sin(PI*(9*t+4.5*t*t))),1.6))*pow(min(1,t/1.5),1.3)*min(1,max(0,1.66-t)*16)':d=1.7" "highpass=f=70,lowpass=f=1500,loudnorm=I=-19:TP=-3"
uret sicra "aevalsrc='0.9*(random(0)-0.5)*exp(-20*t)*min(1,t*300)+0.4*sin(2*PI*(260*t-300*t*t))*exp(-24*t)+0.35*(random(1)-0.5)*pow(abs(sin(2*PI*13*t)),6)*exp(-4*t)':d=0.7" "highpass=f=130,lowpass=f=2700,loudnorm=I=-21:TP=-4"
uret demir_kapi "aevalsrc='(0.5*sin(2*PI*410*t)+0.35*sin(2*PI*1130*t)+0.25*sin(2*PI*2470*t))*exp(-20*t)*min(1,t*500)+0.22*(random(0)-0.5)*gte(t,0.18)*lt(t,0.42)+(0.7*sin(2*PI*96*t)+0.4*sin(2*PI*730*t))*exp(-14*max(0,t-0.42))*gte(t,0.42)+0.2*sin(2*PI*(330*t+38*t*t+9*sin(2*PI*7*t)))*(0.6+0.4*sin(2*PI*43*t))*pow(sin(PI*min(1,max(0,t-0.7)/1.0)),1.5)':d=1.8" "lowpass=f=4200,loudnorm=I=-22:TP=-4"
uret bozulma "aevalsrc='(sin(2*PI*46*t)+0.6*sin(2*PI*92*t+0.4)+0.3*sin(2*PI*138*t))*0.6*(gte(sin(2*PI*(5.2*t-1.35*t*t)),-0.2))*lt(t,1.5)*exp(-0.7*t)+0.9*(random(0)-0.5)*exp(-15*max(0,t-1.5))*gte(t,1.5)+0.42*(random(1)-0.5)*min(1,max(0,t-1.55)*7)*exp(-1.1*max(0,t-1.7))':d=4.6" "highpass=f=36,lowpass=f=5200,afade=t=out:st=3.8:d=0.8,loudnorm=I=-21:TP=-4"
uret yatak "aevalsrc='(0.3*sin(2*PI*(870*t+16*sin(2*PI*6*t)))*pow(sin(PI*min(1,t/0.22)),2)+0.24*sin(2*PI*(690*t+12*sin(2*PI*7*t)))*pow(sin(PI*min(1,max(0,t-0.24)/0.24)),2))*(0.6+0.4*sin(2*PI*51*t))+0.2*(random(0)-0.5)*exp(-9*t)':d=0.55" "lowpass=f=2600,loudnorm=I=-26:TP=-8"
# 3. bölge: İri'nin adımı, ona işlemeyen mermi, projektörün dişlisi ve yanması, patlayan lastik
uret agir_adim "anoisesrc=d=0.8:c=brown:s=31:a=1" "lowpass=f=900,volume='min(1,t*120)*exp(-7*t)*3+0.5*exp(-26*max(0,t-0.05))*gte(t,0.05)':eval=frame,equalizer=f=170:t=q:w=1:g=6,loudnorm=I=-18:TP=-2"   # telefon hoparlörü 200 Hz altını vermez
uret sekme "aevalsrc='0.5*sin(2*PI*(2900-2600*t)*t)*exp(-13*t)+0.25*sin(2*PI*4700*t)*exp(-30*t)':d=0.45" "highpass=f=900,loudnorm=I=-22:TP=-4"
uret disli "anoisesrc=d=1.4:c=pink:s=17:a=0.9" "highpass=f=350,lowpass=f=2900,volume='pow(abs(sin(2*PI*5.5*t)),14)*min(1,(1.4-t)*5)+0.05*(1.4-t)':eval=frame,loudnorm=I=-21:TP=-3"
uret lamba "aevalsrc='0.4*(sin(2*PI*100*t)+0.5*sin(2*PI*200*t)+0.3*sin(2*PI*300*t))*(gt(mod(t,0.3),0.14)*lt(t,0.9)+gt(t,0.9)*exp(-2.5*(t-0.9)))':d=2" "lowpass=f=1500,loudnorm=I=-22:TP=-4"
uret lastik "anoisesrc=d=0.9:c=white:s=23:a=1" "lowpass=f=5200,volume='lt(t,0.05)*2.5+0.35*exp(-5*t)':eval=frame,loudnorm=I=-17:TP=-2"
# Duvara inen iki yumruk, projektörün jeneratörü (döngü), çam rüzgârında arada gıcırdayan gevşek sac (döngü)
uret iri_vurus "aevalsrc='(0.8*sin(2*PI*(92*t+3*(1-exp(-25*t))))+0.45*sin(2*PI*231*t))*exp(-13*t)*min(1,t*500)+0.8*(random(0)-0.5)*exp(-24*t)+0.35*(random(1)-0.5)*pow(abs(sin(2*PI*17*t)),5)*exp(-6*t)':d=0.7" "lowpass=f=3400,loudnorm=I=-16:TP=-2"
uret jenerator "aevalsrc='0.3*(1+0.2*sin(2*PI*4*t))*(0.6*sin(2*PI*100*t)+0.5*sin(2*PI*200*t+0.6)+0.3*sin(2*PI*300*t+1)+0.18*sin(2*PI*500*t))*(0.7+0.3*sin(2*PI*25*t))':d=2" "lowpass=f=1300,volume=0.8"
ffmpeg -v error -y -i "$G/ambience/amb_wind.ogg" -f lavfi -i "aevalsrc='0.10*(sin(2*PI*(610*t+30*sin(2*PI*0.9*t)))+0.5*sin(2*PI*(1220*t+60*sin(2*PI*0.9*t))))*(0.6+0.4*sin(2*PI*37*t))*(pow(sin(PI*min(1,max(0,t-5)/0.9)),2)+0.6*pow(sin(PI*min(1,max(0,t-6.4)/0.6)),2)+0.8*pow(sin(PI*min(1,max(0,t-14.2)/1.1)),2))':d=20" \
	-filter_complex "[1]lowpass=f=2200,aecho=0.7:0.5:120|210:0.3|0.2,atrim=0:20[a];[0][a]amix=inputs=2:duration=first:normalize=0" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/amb_cam.ogg"
# 4. bölge: boruya vurulan üç tok vuruşun biri, içinden sürtünerek gelen, kapağa vuruş ve cıvatanın kopması, sürgülü göz, rayın ek yeri, borudan yürüyen alev, yer altı kapısı
uret boru_vur "aevalsrc='(0.7*sin(2*PI*147*t)+0.5*sin(2*PI*318*t+0.4)+0.3*sin(2*PI*611*t)+0.14*sin(2*PI*1240*t))*exp(-5.5*t)*min(1,t*400)+0.3*(random(0)-0.5)*exp(-55*t)':d=1.1" "lowpass=f=2400,aecho=0.8:0.6:47|97|151:0.4|0.28|0.18,loudnorm=I=-19:TP=-3"
uret boru_surt "anoisesrc=d=1.3:c=pink:s=41:a=1" "highpass=f=240,lowpass=f=1700,volume='(0.25+0.75*pow(abs(sin(2*PI*(2.1*t+0.5*t*t))),3))*min(1,t*5)*min(1,(1.3-t)*6)':eval=frame,aecho=0.8:0.6:41|83:0.45|0.3,loudnorm=I=-22:TP=-4"
uret kapak_vur "aevalsrc='(0.6*sin(2*PI*196*t)+0.5*sin(2*PI*523*t+0.3)+0.32*sin(2*PI*1180*t)+0.16*sin(2*PI*2310*t))*exp(-12*t)*min(1,t*600)+0.5*(random(0)-0.5)*exp(-40*t)+0.2*(random(1)-0.5)*pow(abs(sin(2*PI*31*t)),4)*exp(-8*t)':d=0.6" "lowpass=f=4200,loudnorm=I=-20:TP=-3"
uret kapak_kop "aevalsrc='(0.6*(random(0)-0.5)*exp(-30*t)+0.5*sin(2*PI*(900*t-260*t*t))*exp(-9*t))+0.45*sin(2*PI*3120*t)*exp(-16*mod(max(0,t-0.35),0.17))*gte(t,0.35)*lt(t,0.86)*(1.1-t)+(0.6*sin(2*PI*171*t)+0.4*sin(2*PI*466*t))*exp(-10*max(0,t-0.2))*gte(t,0.2)':d=1.1" "lowpass=f=5200,loudnorm=I=-20:TP=-3"
uret surgu "aevalsrc='0.35*(random(0)-0.5)*(0.5+0.5*sin(2*PI*57*t))*pow(sin(PI*min(1,t/0.2)),1.2)+(0.5*sin(2*PI*690*t)+0.35*sin(2*PI*1720*t))*exp(-45*max(0,t-0.2))*gte(t,0.2)':d=0.4" "highpass=f=300,lowpass=f=4800,loudnorm=I=-24:TP=-6"
uret ray "aevalsrc='(0.6*sin(2*PI*212*t)+0.35*sin(2*PI*587*t)+0.2*sin(2*PI*1430*t))*(exp(-30*t)+0.7*exp(-30*max(0,t-0.11))*gte(t,0.11))+0.2*(random(0)-0.5)*exp(-60*t)':d=0.35" "lowpass=f=3600,loudnorm=I=-22:TP=-5"
uret boru_alev "anoisesrc=d=1.9:c=brown:s=43:a=1" "highpass=f=90,lowpass=f=2100,volume='min(1,t*9)*exp(-1.9*max(0,t-0.2))*(0.75+0.25*sin(2*PI*17*t))*2.4':eval=frame,aecho=0.8:0.5:60|120:0.3|0.2,loudnorm=I=-17:TP=-2"
uret gecit "aevalsrc='(0.4*sin(2*PI*880*t)*lt(t,0.09)+0.4*sin(2*PI*1320*t)*gte(t,0.13)*lt(t,0.27))*0.5+(0.8*sin(2*PI*68*t)+0.5*sin(2*PI*204*t)+0.5*(random(0)-0.5))*exp(-8*max(0,t-0.45))*gte(t,0.45)+0.3*(sin(2*PI*(96*t+9*t*t))+0.5*sin(2*PI*(192*t+18*t*t)))*(0.6+0.4*sin(2*PI*23*t))*min(1,max(0,t-0.5)*4)*min(1,max(0,2.3-t)*2)+0.6*sin(2*PI*82*t)*exp(-7*max(0,t-2.2))*gte(t,2.2)':d=3" "lowpass=f=3000,loudnorm=I=-18:TP=-3"
# Sanayinin gündüzü: rüzgârın altında uzak bir hangarın uğultusu, arada tek tük sac ve zincir (döngü)
ffmpeg -v error -y -i "$G/ambience/amb_wind.ogg" -f lavfi -i "aevalsrc='0.035*(sin(2*PI*110*t)+0.6*sin(2*PI*165*t+0.5)+0.35*sin(2*PI*220*t))*(0.8+0.2*sin(2*PI*0.2*t))+0.075*(sin(2*PI*392*t)+0.6*sin(2*PI*1043*t))*(exp(-3*max(0,t-3.4))*gte(t,3.4)+0.7*exp(-3*max(0,t-12.6))*gte(t,12.6)+0.5*exp(-3.4*max(0,t-13.3))*gte(t,13.3))':d=20" \
	-filter_complex "[1]lowpass=f=1500,aecho=0.7:0.5:160|290:0.35|0.25,atrim=0:20[a];[0][a]amix=inputs=2:duration=first:normalize=0" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/amb_sanayi.ogg"
# 5. bölge: yer altının uğultusu, son gecenin müziği, Denek 0'ın sesi
cp "$G/ambience/amb_underground.ogg" "$C/amb_yeralti.ogg"; cp "$G/music/music_final.ogg" "$C/"; cp "$G/sfx/sfx_denek0_roar.ogg" "$C/denek.ogg"
# 5. bölgenin kendi sesleri: lambanın rölesi, jeneratöre düşen hurda ve yükselen devir, sabah öksürüşü, akşam susuşu, Denek 0'ın kapanan yarası, soluğu ve çekilişi,
# yayının açılışı, salonu dolduran vuruşu, tedavinin yayılışı (üç yükselen ses), kapının son kapanışı
uret role "aevalsrc='(0.6*sin(2*PI*820*t)+0.4*sin(2*PI*2150*t)+0.4*(random(0)-0.5))*exp(-85*t)*min(1,t*900)+0.22*(sin(2*PI*100*t)+0.7*sin(2*PI*200*t)+0.5*sin(2*PI*400*t))*(gt(mod(t,0.16),0.08)*lt(t,0.32)+gte(t,0.32)*exp(-9*(t-0.32)))':d=0.7" "lowpass=f=4200,aecho=0.8:0.5:70|130:0.25|0.15,loudnorm=I=-22:TP=-4"
uret besle "aevalsrc='(0.5*sin(2*PI*510*t)+0.35*sin(2*PI*1330*t))*exp(-34*t)+0.3*(random(0)-0.5)*exp(-50*t)+0.42*(sin(2*PI*(70*t+46*t*t))+0.6*sin(2*PI*(140*t+92*t*t)+0.4)+0.35*sin(2*PI*(280*t+184*t*t)))*min(1,max(0,t-0.08)*7)*exp(-2.6*max(0,t-0.4))*(0.75+0.25*sin(2*PI*19*t))':d=1.2" "lowpass=f=2400,loudnorm=I=-20:TP=-3"
uret jen_oksur "aevalsrc='(sin(2*PI*58*t)+0.7*sin(2*PI*116*t+0.4)+0.5*sin(2*PI*232*t)+0.5*(random(0)-0.5))*0.5*(exp(-9*mod(t,0.42))*lt(t,0.84)+gte(t,0.84)*min(1,(t-0.84)*5+0.2)*min(1,max(0,1.9-t)*2.4))*(0.65+0.35*sin(2*PI*27*t))':d=1.9" "highpass=f=60,lowpass=f=1900,loudnorm=I=-19:TP=-3"
uret jen_sus "aevalsrc='0.4*(sin(2*PI*(100*t-24*t*t))+0.6*sin(2*PI*(200*t-48*t*t)+0.6)+0.3*sin(2*PI*(300*t-72*t*t)))*(0.6+0.4*sin(2*PI*(25*t-6*t*t)))*exp(-0.9*t)*min(1,max(0,1.9-t)*2)':d=1.9" "lowpass=f=1300,loudnorm=I=-23:TP=-5"
uret yara_kapan "aevalsrc='0.3*(sin(2*PI*(540*t+210*t*t))+0.6*sin(2*PI*(812*t+300*t*t)))*pow(sin(PI*min(1,t/0.6)),2)*(0.7+0.3*sin(2*PI*31*t))+0.16*(random(0)-0.5)*pow(abs(sin(2*PI*17*t)),8)*exp(-4*t)':d=0.7" "highpass=f=300,lowpass=f=3200,aecho=0.8:0.5:60:0.3,loudnorm=I=-26:TP=-8"
uret denek_soluk "anoisesrc=d=2.2:c=pink:s=53:a=1" "highpass=f=170,lowpass=f=1250,volume='pow(sin(PI*min(1,t/0.95)),1.6)*0.8+pow(sin(PI*min(1,max(0,t-1.05)/1.1)),1.4)*(0.75+0.25*sin(2*PI*23*t))':eval=frame,equalizer=f=430:t=q:w=1.4:g=7,aecho=0.8:0.55:80|150:0.3|0.2,loudnorm=I=-22:TP=-4"
ffmpeg -v error -y -i "$G/sfx/sfx_denek0_roar.ogg" -f lavfi -i "aevalsrc='0.35*(sin(2*PI*(150*t-22*t*t))+0.5*sin(2*PI*(302*t-44*t*t)))*pow(sin(PI*min(1,t/1.9)),1.5)*(0.7+0.3*sin(2*PI*7*t))':d=2" \
	-filter_complex "[0]asetrate=44100*0.84,aresample=44100,volume='exp(-0.9*t)':eval=frame[a];[a][1]amix=inputs=2:duration=longest:normalize=0,lowpass=f=1900,aecho=0.8:0.6:120|230:0.35|0.25,loudnorm=I=-19:TP=-3" -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$C/denek_cekil.ogg"
uret yayin_ac "aevalsrc='(0.7*sin(2*PI*74*t)+0.4*sin(2*PI*188*t)+0.4*(random(0)-0.5))*exp(-12*t)+0.3*(sin(2*PI*(110*t+60*t*t))+0.6*sin(2*PI*(220*t+120*t*t))+0.35*sin(2*PI*(440*t+240*t*t)))*min(1,max(0,t-0.15)*1.6)*min(1,max(0,2.4-t)*1.6)+0.16*(random(1)-0.5)*lt(mod(t,0.31),0.05)*gt(t,0.5)*lt(t,2)':d=2.5" "lowpass=f=2800,aecho=0.8:0.5:110|210:0.3|0.2,loudnorm=I=-18:TP=-3"
uret nabiz "aevalsrc='(0.8*sin(2*PI*(66*t+5*(1-exp(-9*t))))+0.5*sin(2*PI*(132*t+10*(1-exp(-9*t))))+0.3*sin(2*PI*264*t)+0.2*sin(2*PI*528*t))*exp(-1.7*t)*min(1,t*60)+0.22*sin(2*PI*1056*t)*exp(-4*t)*min(1,t*200)':d=2.8" "lowpass=f=2400,aecho=0.8:0.6:170|330|510:0.4|0.28|0.18,loudnorm=I=-17:TP=-2"
uret yayildi "aevalsrc='0.34*(sin(2*PI*220*t)+0.4*sin(2*PI*440*t))*min(1,t*3)*exp(-0.55*t)+0.3*(sin(2*PI*329.6*t)+0.4*sin(2*PI*659.3*t))*min(1,max(0,t-0.9)*3)*exp(-0.55*max(0,t-0.9))+0.28*(sin(2*PI*440*t)+0.35*sin(2*PI*880*t))*min(1,max(0,t-1.9)*3)*exp(-0.6*max(0,t-1.9))+0.05*(random(0)-0.5)*pow(sin(PI*min(1,t/5)),1.5)':d=5.4" "lowpass=f=2600,aecho=0.8:0.6:190|370:0.35|0.25,afade=t=out:st=4.4:d=1,loudnorm=I=-19:TP=-3"
uret kapi_kapan "aevalsrc='0.34*(sin(2*PI*(118*t-14*t*t))+0.5*sin(2*PI*(236*t-28*t*t)))*(0.6+0.4*sin(2*PI*23*t))*lt(t,1.48)*min(1,t*6)+0.12*(random(0)-0.5)*lt(t,1.48)+(0.95*sin(2*PI*52*t)+0.6*sin(2*PI*127*t)+0.4*sin(2*PI*348*t)+0.6*(random(1)-0.5)*exp(-30*max(0,t-1.5)))*exp(-3.6*max(0,t-1.5))*gte(t,1.5)+0.3*sin(2*PI*690*t)*exp(-22*max(0,t-2.1))*gte(t,2.1)':d=3.4" "lowpass=f=2700,aecho=0.8:0.6:140|290|430:0.35|0.25|0.15,loudnorm=I=-16:TP=-2"
