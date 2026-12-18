# Üretim Kaydı

Her varlık için bir satır. Durum: `planlı` → `taslak` → `final`. Konum: taslak `assets/<kat>/_placeholder/`, final `assets/<kat>/`.

| Varlık | Dosya | Kare/Boyut | Tarif | İstem sürümü / tohum | Durum | Not |
|---|---|---|---|---|---|---|
| Oyuncu idle | characters/player/player_idle.png | 4 × 48x48 | karakter.md / Oyuncu | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Oyuncu walk | characters/player/player_walk.png | 6 × 48x48 | karakter.md / Oyuncu | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Oyuncu run | characters/player/player_run.png | 6 × 48x48 | karakter.md / Oyuncu | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Oyuncu interact | characters/player/player_interact.png | 4 × 48x48 | karakter.md / Oyuncu | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Oyuncu injured | characters/player/player_injured.png | 2 × 48x48 | karakter.md / Oyuncu | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Oyuncu death | characters/player/player_death.png | 6 × 48x48 | karakter.md / Oyuncu | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Walker (tüm anim.) | zombies/walker/walker_*.png | 48x48 | karakter.md / Walker | Pixelbolt 0.26.0 | final (onay bekliyor) | idle, walk, attack, hit, death |
| Runner (tüm anim.) | zombies/runner/runner_*.png | 48x48 | karakter.md / Runner | Pixelbolt 0.26.0 | final (onay bekliyor) | idle, walk, run, attack, hit, death |
| İşçi (tüm anim.) | units/worker/worker_*.png | 48x48 | karakter.md / İşçi | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Asker (tüm anim.) | units/soldier/soldier_*.png | 48x48 | karakter.md / Asker | Pixelbolt 0.26.0 | final (onay bekliyor) || V1, aşağıya bkz. |
| Zemin karoları | environment/ground_*.png | 16x16 | bina-cevre.md / Zemin | - | planlı | |
| Parallax katmanları | environment/bg_*.png | bkz. Art Bible 8 | arkaplan-ui-efekt.md | - | planlı | |

## V1: Karakterler (oyuncu, birlikler, zombiler)

Araç: Pixelbolt 0.26.0 (`npx -y pixelbolt@0.26.0`, `PIXELBOLT` ortam değişkeniyle değiştirilebilir). Kaynak: `art/pixelbolt/<kat>/<id>.json` (`pixelforge-poses`), üreteci `tools/art/karakter_kaynak.mjs`. Yeniden üretim: `tools/art/build_karakter.sh [id ...]`. Tohum yok: Pixelbolt belirlenimci.
Ortak iskelet: Pixelbolt `hero` pozu (bacak 6+6, gövde 6-7, kafa 9-10 satır); idle/walk/run/hurt Pixelbolt motion şablonları, diğerleri elle poz.

| Varlık | Klasör | Kare | Gövde yük. | Animasyonlar (kare@FPS) | Durum |
|---|---|---|---|---|---|
| Oyuncu | characters/player | 48x48 | 32 | idle 4@5, walk 6@10, run 6@14, interact 4@8, injured 2@6, death 6@10 | final (onay bekliyor) |
| İşçi | units/worker | 48x48 | 30 | idle 4@5, walk 6@10, work 6@8, attack 6@12, defend 3@6, injured 2@6, death 6@10 | final (onay bekliyor) |
| Asker | units/soldier | 48x48 | 32 | aynı (attack = atış, vuruş 4. kare) | final (onay bekliyor) |
| Doktor | units/doctor | 48x48 | 30 | aynı (work = diz çöküp tedavi) | final (onay bekliyor) |
| Mühendis | units/engineer | 48x48 | 30 | aynı (work = anahtarla tamir) | final (onay bekliyor) |
| Walker | zombies/walker | 48x48 | 30 | idle 4@5, walk 6@6, attack 6@10, hit 2@10, death 6@10 | final (onay bekliyor) |
| Runner | zombies/runner | 48x48 | 28 | idle 4@6, walk 6@8, run 6@14, attack 6@14, hit 2@12, death 6@12 | final (onay bekliyor) |
| Brute | zombies/brute | 64x64 | 44 | idle 4@4, walk 6@6, run 6@10, attack 8@10, hit 2@8, death 8@8 | final (onay bekliyor) |
| Spitter | zombies/spitter | 48x48 | 29 | idle 4@5, walk 6@7, attack 6@10, hit 2@10, death 6@10 | final (onay bekliyor) |
| Denek 0 | zombies/denek0 | 64x64 | 45 | idle 4@5, walk 6@7, run 6@12, attack 8@10, hit 2@10, death 8@8 | final (onay bekliyor) |

Önizlemeler: `art/onizleme/<kat>/<id>.png` (8x) ve `<id>_<anim>.gif`.

## V3: Arka planlar, efektler, UI ikonları
Araç: Pixelbolt (`npx -y pixelbolt@latest`, yerel, deterministik). Tamamını yeniden üret: `tools/art/build_arkaplan.sh` (yalnızca bazı bölgeler: `tools/art/build_arkaplan.sh orman sehir`; yalnızca efekt: `tools/art/build_efekt.sh [id ...]`; yalnızca ikon: `tools/art/build_ikon.sh`). Ayrıntı: `docs/bolumler/V3-varlik-arkaplan-RAPOR.md`.

| Varlık | Dosya | Kare/Boyut | Tarif | Kaynak / tohum | Durum | Not |
|---|---|---|---|---|---|---|
| Parallax, 9 bölge × 3 katman | environment/<bölge>/layer_{1,2,3}.png | 512x160 / 512x144 / 512x128 | art/pixelbolt/environment/<bölge>_layer_<n>.json | `tools/art/gen_arkaplan.mjs` yazar; tohum bölge başına sabit (orman 11 … siginak 91) | final (onay bekliyor) | Dikişsiz 512 px, alt satır zemin, alfa 0/255; layer_0 (gökyüzü) yok |
| Kamp ateşi | effects/campfire/ | 4 × 16x24 @6, döngü | art/pixelbolt/effects/campfire.json | ön ayar `campfire --size 16x24 --frames 4` | final (onay bekliyor) | Duman tepede %16 kırpık |
| Lamba alevi | effects/lamp_flame/ | 4 × 16x24 @6, döngü | art/pixelbolt/effects/lamp_flame.json | ön ayar `torch` + sopa silindi, zemine indirildi | final (onay bekliyor) | |
| İnşa parıltısı | effects/build_sparkle/ | 4 × 48x48 @10, tek | art/pixelbolt/effects/build_sparkle.json | ön ayar `coin-sparkle` | final (onay bekliyor) | |
| Toz/yıkım | effects/dust/ | 6 × 48x48 @12, tek | art/pixelbolt/effects/dust.json | ön ayar `smoke-puff --recolor "earth greys"`, zemine indirildi | final (onay bekliyor) | |
| Vuruş kıvılcımı | effects/hit_spark/ | 3 × 16x16 @16, tek | art/pixelbolt/effects/hit_spark.fx.json | elle fx kaynağı, tohum 11 | final (onay bekliyor) | |
| Tükürük | effects/spit/ | 4 × 16x16 @12, tek | art/pixelbolt/effects/spit.fx.json | elle fx kaynağı, tohum 5 | final (onay bekliyor) | Sağa püskürür |
| Namlu ışığı | effects/muzzle_flash/ | 3 × 16x16 @24, tek | art/pixelbolt/effects/muzzle_flash.fx.json | elle fx kaynağı | final (onay bekliyor) | Sağa bakar, namlu sol kenarda |
| Patlama | effects/explosion/ | 8 × 48x48 @16, tek | art/pixelbolt/effects/explosion.json | ön ayar `explosion --size 48x48 --frames 8` | final (onay bekliyor) | |
| Kan (zombi / insan) | effects/blood_zombie/, effects/blood_human/ | 4 × 16x16 @14, tek | art/pixelbolt/effects/blood_*.fx.json | elle fx kaynağı, tohum 7 | final (onay bekliyor) | Zombi koyu yara kırmızısı, insan açık kırmızı |
| UI ikonları (11) | ui/icon_<ad>.png | 16x16 | art/pixelbolt/ui/icons.json | elle çizilmiş grid tarifi | final (onay bekliyor) | wood, metal, food, ammo, medicine, fuel, health, day, night, build, upgrade |
