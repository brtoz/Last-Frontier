# Pixelbolt Üretim Tarifleri

GDD 20.4: tarifler ve ayarlar projede saklanır. Standartlar: `docs/ART-BIBLE.md`. Palet: `assets/palette/palette.hex`.

**Not (ayar adları):** Pixelbolt'un tam ayar adları bilinmiyor. Aşağıdaki "Ayarlar" tabloları genel adlarla yazıldı (boyut, palet, arka plan, kare sayısı). Araçtaki gerçek alan adlarıyla eşleştirilmeli. Eşleştirme yapılınca bu dosyaya "Alan eşleşmesi" bölümü eklenir.

## Dosyalar
- `karakter.md`: oyuncu, birlik, zombi (animasyonlu).
- `bina-cevre.md`: bina, çevre nesnesi, toplanabilir, zemin karosu.
- `arkaplan-ui-efekt.md`: parallax, UI ikonu, efekt.
- `URETIM-KAYDI.md`: her varlığın istem, ayar ve durum kaydı.

## Ortak ayarlar (her tarifte geçerli)
| Ayar | Değer |
|---|---|
| Stil | pixel art, yan görünüm (side view), sağa bakar |
| Palet | `assets/palette/palette.hex` (48 renk); araç palet yüklemeyi destekliyorsa yükle, desteklemiyorsa çıktıyı sonra palete eşle |
| Arka plan | şeffaf |
| Kontur | karakterde 1 px koyu, binada yok |
| Işık | sol-üstten |
| Anti-aliasing / yarı saydam | kapalı |
| Çıktı | PNG, tek şerit (soldan sağa) |

## Ortak istem kalıbı (İngilizce yazılır; araç çoğunlukla İngilizcede daha iyi sonuç verir)
`[SUBJECT], side view facing right, pixel art, [HEIGHT]px tall body, 1px dark outline, 3-tone shading with hue shift, light from top-left, limited palette, transparent background, no anti-aliasing, grim post-apocalyptic mood`

Ortak negatif: `blurry, anti-aliased, gradient, soft shading, 3D render, photo, text, watermark, background scenery, ground shadow, different scale per frame`

## İş akışı
1. Tarifi seç, `[...]` alanlarını doldur, ayarları gir.
2. İlk karede/ilk görselde siluet ve renk ayrımını (Art Bible 3.3) kontrol et.
3. Tüm kareleri aynı tohum/aynı karakter referansıyla üret, kare boyutuna kırp, ayakları son satıra hizala.
4. Palete eşle (indexed), alfa 0/255 yap.
5. `URETIM-KAYDI.md` satırını doldur (istem, ayar, tohum, durum `taslak`).
6. Kontrol listesini geçince `final` yap ve dosyayı `assets/<kat>/` içine taşı.
