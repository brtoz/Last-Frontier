# Bina ve Çevre Tarifleri

Boyutlar Art Bible bölüm 7. Ad: `assets/buildings/<ad>[_stage1..3|_built|_ruin].png`, `assets/environment/<ad>.png`.

## Ayarlar (genel adlar)
| Varlık | Boyut | Palet | Arka plan | Kare / durum |
|---|---|---|---|---|
| Ana Karargâh | 128x96 | ana 48 | şeffaf | stage1-3, built, ruin |
| Kışla / Hastane | 96x72 | ana 48 | şeffaf | stage1-3, built, ruin |
| Depo / Atölye | 64x56-80x64 | ana 48 | şeffaf | stage1-3, built, ruin |
| Gözetleme Kulesi | 32x112 | ana 48 | şeffaf | stage1-3, built, ruin |
| Savunma Duvarı | 16x48 | ana 48 | şeffaf | built + hasar %66, %33 |
| Jeneratör | 48x40 | ana 48 | şeffaf | built, çalışıyor (4 kare @6) |
| İnşa noktası | 32x24 | ana 48 | şeffaf | boş, vurgulu (2 kare @4) |
| Ağaç | 48-96 yük. | ana 48 | şeffaf | 3 varyant |
| Kaya/enkaz | 16-32 | ana 48 | şeffaf | 3 varyant |
| Araç, çit, direk | bkz. Art Bible 7 | ana 48 | şeffaf | tek |
| Toplanabilir | 16x16 | ana 48 | şeffaf | 2 kare süzülme @3 |

## Şablonlar
**Bina:**
`[BUILDING], post-apocalyptic survivor settlement, side view orthographic, pixel art, [W]x[H]px, warm wood and stone, patched walls, no green colors, light windows (lamp yellow #f5c542), light from top-left, 3-tone shading, NO outer outline, transparent background, base sits on the bottom edge`

**Aşamalı inşa:**
`same building as reference, construction stage [1/2/3]: scaffolding and exposed frame, [percent]% complete, same size [W]x[H], transparent background`

**Yıkık hâl:** `same building as reference, ruined and half collapsed, dark charred wood, transparent background`

**Çevre nesnesi:** `[OBJECT], dead overgrown wasteland, side view, pixel art, [W]x[H]px, muted moss and earth colors, no outer outline, transparent background, base on bottom edge`

**Toplanabilir:** `[ITEM] resource pickup (wood log pile / metal scrap / food crate), 16x16px, 1px dark outline, clear readable shape, transparent background`

**Zemin karosu:** `side-view ground tile, 16x16px, dirt with grass top edge, seamless horizontally, 3 variants, transparent background where noted`

## Kontrol
Taban son satırda; yeşil yok (bina); genişlik 16'nın katı; pencere/kapı lamba ışığı için ayrı ışık katmanı (`<ad>_light.png`, isteğe bağlı) çıkarılabilir.
