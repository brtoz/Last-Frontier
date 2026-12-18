# Üretim Kaydı

Her varlık için bir satır. Durum: `planlı` → `taslak` → `final`. Konum: taslak `assets/<kat>/_placeholder/`, final `assets/<kat>/`.

| Varlık | Dosya | Kare/Boyut | Tarif | İstem sürümü / tohum | Durum | Not |
|---|---|---|---|---|---|---|
| Oyuncu idle | characters/player_idle.png | 4 × 48x48 | karakter.md / Oyuncu | - | planlı | |
| Oyuncu walk | characters/player_walk.png | 6 × 48x48 | karakter.md / Oyuncu | - | planlı | |
| Oyuncu run | characters/player_run.png | 6 × 48x48 | karakter.md / Oyuncu | - | planlı | |
| Oyuncu interact | characters/player_interact.png | 4 × 48x48 | karakter.md / Oyuncu | - | planlı | |
| Oyuncu injured | characters/player_injured.png | 2 × 48x48 | karakter.md / Oyuncu | - | planlı | |
| Oyuncu death | characters/player_death.png | 6 × 48x48 | karakter.md / Oyuncu | - | planlı | |
| Walker (tüm anim.) | zombies/walker_*.png | 48x48 | karakter.md / Walker | - | planlı | idle, walk, attack, hit, death |
| Runner (tüm anim.) | zombies/runner_*.png | 48x48 | karakter.md / Runner | - | planlı | idle, walk, run, attack, hit, death |
| İşçi (tüm anim.) | units/worker_*.png | 48x48 | karakter.md / İşçi | - | planlı | |
| Asker (tüm anim.) | units/soldier_*.png | 48x48 | karakter.md / Asker | - | planlı | |
| Zemin karoları | environment/ground_*.png | 16x16 | bina-cevre.md / Zemin | - | planlı | |
| Parallax katmanları | environment/bg_*.png | bkz. Art Bible 8 | arkaplan-ui-efekt.md | - | planlı | |

## V2: Binalar ve nesneler (Pixelbolt 0.26.0)
Kaynak: `tools/art/bina_tarif.mjs` → `art/pixelbolt/<kat>/<id>.json` (palet: `art/pixelbolt/palette.json`). Üretim: `tools/art/build_bina.sh --tarif` (tek komut; belirlenimci, aynı baytları verir). Önizleme: `art/onizleme/<kat>/`. Durum `taslak` = oyuna bağlanabilir, görsel onay bekliyor.

| Varlık | Dosya | Kare/Boyut | Tarif | Tohum | Durum | Not |
|---|---|---|---|---|---|---|
| Savunma Duvarı | buildings/wall/ | 16x48; construction 4, idle/idle_2/idle_3 1, damaged 1, destroyed 6@12 | buildings/wall.json + wall.yikim.bodies.json | `bina:wall` | taslak | ahşap kazık → taş taban → metal kaplama + dikenli tel |
| Gözetleme Kulesi | buildings/watchtower/ | 32x112; aynı | buildings/watchtower.json | `bina:watchtower` | taslak | açık korkuluk → tahta → metal + projektör |
| Depo | buildings/storage/ | 64x56; aynı | buildings/storage.json | `bina:storage` | taslak | ahşap ambar → taş temel + sandık → metal çatı |
| Gıda Üretim Alanı | buildings/farm/ | 80x48; idle* 2@3 | buildings/farm.json | `bina:farm` | taslak | altın buğday (yeşil yok); sundurma; su kulesi |
| Mühendislik Atölyesi | buildings/engineering_workshop/ | 80x64; idle 4@6 (duman) | buildings/engineering_workshop.json | `bina:engineering_workshop` | taslak | seviyesiz |
| Mühimmat Atölyesi | buildings/ammo_workshop/ | 64x64; idle* 4@6 (ocak ateşi + duman) | buildings/ammo_workshop.json | `bina:ammo_workshop` | taslak | kum torbası, metal |
| Hastane | buildings/hospital/ | 96x72 | buildings/hospital.json | `bina:hospital` | taslak | seviyesiz |
| Araştırma Masası | buildings/research_desk/ | 48x48 | buildings/research_desk.json | `bina:research_desk` | taslak | seviyesiz |
| Toplanabilirler (6) | environment/<tür>_pickup/ | 16x16; idle 2@3 (parıltı) | environment/<tür>_pickup.json | `nesne:<id>` | taslak | 1 px kontur |
| Terk edilmiş depo | environment/supply_cache/ | 32x32; idle + open | environment/supply_cache.json | `nesne:supply_cache` | taslak | |
| Engeller (5) | environment/{debris,barricade,broken_bridge,checkpoint_gate,locked_door}/ | 48x40, 64x56, 80x32, 64x64, 48x72 | environment/<id>.json | `nesne:<id>` | taslak | |
| Araç, tabela | environment/{vehicle_wreck,vehicle,vehicle_sign}/ | 64x28, 64x28, 16x32 | environment/<id>.json | `nesne:<id>` | taslak | |
| Belge, hikâye noktası | environment/{document,story_point}/ | 16x16 (idle 2@3), 16x32 | environment/<id>.json | `nesne:<id>` | taslak | |
| Zemin karoları | environment/ground/ground_{top_a,top_b,top_c,fill,edge_l,edge_r}.png | 16x16 | environment/ground/ground.autotile.json (Pixelbolt autotile, blob maskeleri 124/255/28/112) | autotile seed 2/9/17 | taslak | oyuna bağlı değil |
