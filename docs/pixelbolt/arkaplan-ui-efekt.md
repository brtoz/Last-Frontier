# Arka Plan, UI ve Efekt Tarifleri

## Parallax (Art Bible bölüm 8)
| Katman | Boyut | Ad | Not |
|---|---|---|---|
| Gökyüzü | 640x360 | `environment/sky_<evre>.png` (day, dusk, night, dawn) veya tek degrade + kodda geçiş | Opak, dithering izinli |
| Uzak siluet | 512x160 | `environment/bg_far.png` | Yatay tekrarlı, açık/düşük kontrast |
| Orta-uzak | 512x144 | `environment/bg_mid.png` | Tekrarlı |
| Orta | 512x128 | `environment/bg_near.png` | Tekrarlı, koyu |
| Ön plan | tekil | `environment/fg_<ad>.png` | Seyrek, şeffaf |

Ayarlar: palet ana 48 (gökyüzü rampaları), arka plan: gökyüzü opak, diğerleri şeffaf, **soldan sağa dikişsiz tekrar** (seamless horizontal).

İstem: `[LAYER] parallax background layer, side view, post-apocalyptic ruined city / dead forest, pixel art, [W]x[H]px, seamless horizontal tiling, hazy atmospheric perspective, low contrast, [PALETTE RAMP], no characters, transparent background except sky`

## UI ikonu
Boyut 16x16 veya 24x24, ikon başına tek görsel, 1 px ink kontur, palet ana 48, şeffaf. Ad: `ui/icon_<ad>.png` (wood, metal, food, ammo, health, day, night, build, upgrade).
İstem: `[ICON] game UI icon, pixel art, [SIZE]px, bold readable shape, 1px dark outline, limited palette, transparent background, centered`
Dokunmatik düğme çerçevesi: 9-slice (9 dilimli) 48x48, köşe 8 px.

## Efekt (assets/effects)
| Efekt | Kare | FPS | Boyut |
|---|---|---|---|
| İnşa tamamlandı parıltısı | 4 | 10 | 48x48 |
| Yıkım/toz | 6 | 12 | 48x48 |
| Ateş/lamba | 4 | 6 | 16x24 |
| Vuruş kıvılcımı | 3 | 16 | 16x16 |
| Zombi tükürüğü | 4 | 12 | 16x16 |
| Gün/gece geçiş pırıltısı | koddan | - | - |
İstem: `[EFFECT] effect animation, [N] frames in a single horizontal row, [W]x[H] per frame, pixel art, bright core in lamp yellow/fire orange, transparent background, no anti-aliasing`
Efektlerde parlak merkez için `lamp_light`, dış halka `fire`; blend modu oyunda additive.
