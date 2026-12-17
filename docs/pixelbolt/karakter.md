# Karakter Tarifleri (oyuncu, birlik, zombi)

Kare/FPS değerleri: Art Bible bölüm 5. Ad kuralı: `assets/<kat>/<ad>_<animasyon>.png`.

## Ayarlar (genel adlar)
| Varlık | Kare boyutu | Gövde yük. | Palet | Arka plan | Kareler (anim:sayı) |
|---|---|---|---|---|---|
| Oyuncu | 48x48 | 32 | ana 48 | şeffaf | idle:4 walk:6 run:6 interact:4 injured:2 death:6 |
| İşçi/Doktor/Mühendis | 48x48 | 30 | ana 48 | şeffaf | idle:4 walk:6 work:6 attack:6 defend:3 injured:2 death:6 |
| Asker | 48x48 | 32 | ana 48 | şeffaf | idle:4 walk:6 work:6 attack:6 defend:3 injured:2 death:6 |
| Walker | 48x48 | 30 | ana 48 | şeffaf | idle:4 walk:6 attack:6 hit:2 death:6 |
| Runner | 48x48 | 28 | ana 48 | şeffaf | idle:4 walk:6 run:6 attack:6 hit:2 death:6 |
| Brute | 64x64 | 44 | ana 48 | şeffaf | idle:4 walk:6 run:6 attack:8 hit:2 death:8 |
| Spitter | 48x48 | 30 | ana 48 | şeffaf | idle:4 walk:6 attack:6 hit:2 death:6 |

## Şablonlar
**Karakter tasarım sayfası (ilk adım, referans):**
`[ROLE] survivor character sheet, side view facing right, pixel art, [HEIGHT]px tall, [OUTFIT], skin tones warm, outfit colors [COLORS FROM ART BIBLE], 1px dark outline, 3-tone shading, light top-left, transparent background`

**Animasyon şeridi:**
`[ROLE] [ANIMATION] animation, [N] frames in a single horizontal row, same character as reference, side view facing right, feet on the same baseline in every frame, frame size [W]x[H], pixel art, 1px dark outline, limited palette, transparent background`

### Oyuncu
- ROLE: `lone scavenger with orange scarf, dark jacket, backpack, short blade or pistol on belt`
- OUTFIT renkleri: turuncu atkı (`#e8923a`), koyu ceket (`#2b2438`), ten sıcak.
- İstem eklemesi: `readable silhouette, hopeful look in a grim world`
- Animasyonlar: idle (nefes), walk, run (öne eğik), interact (elle uzanma), injured (geri sarsılma), death (diz çök, yat).

### İşçi / Doktor / Mühendis / Asker
- İşçi: `worker in brown clothes, yellow hard hat, carrying an axe or hammer` (work: balta/çekiç sallama)
- Doktor: `doctor in off-white coat with a small red cross on chest, medical bag` (work: eğilip tedavi)
- Mühendis: `engineer in orange overalls, goggles, tool backpack and wrench` (work: tamir)
- Asker: `soldier in blue-gray uniform, metal helmet, rifle` (attack: ateş/darbe; defend: siper duruşu)

### Zombi
Ortak: `cold desaturated gray-green skin (#4a5a52, #6f8574), torn dull clothes in stone and earth tones only, red wound accents, no warm bright cloth`
- Walker: `slow shambling zombie, hunched, arms hanging forward, tattered clothes` (attack: iki kolla çökme)
- Runner: `thin fast zombie leaning forward, long stride, bare gaunt body` (run: sıçrayan koşu)
- Brute: `huge bulky zombie, 1.4x player height, thick arms, armor-like scabs` (attack: yumruk indirme)
- Spitter: `zombie with swollen throat sac, glowing greenish-yellow spit` (attack: tükürme; sarımsı iç parlama lamp tonu değil `moss_4`)

## Varyant üretimi
Aynı iskelet, yalnızca palet kaydırma (zombi kıyafet tonu) ve küçük aksesuar (şapka, çanta). Yeni animasyon çizilmez; `*_b_*`, `*_c_*` adı.
