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

