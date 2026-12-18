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
