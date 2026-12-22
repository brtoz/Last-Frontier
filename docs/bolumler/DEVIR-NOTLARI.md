# Bölüm oturumlarından devir notları (2026-12-22)

A–Z, A1–A4 ve B1–B3 bölümlerini yazan 37 ayrı oturum kapatılmadan önce tarandı. Hepsinin işi depoda;
raporları bu klasörde. Yalnız oturumlarda kalan bilgi aşağıda.

## Arşivdeki, uygulanmamış yamalar

Bunlar güncel koda **uygulanmaz**: kod sonradan ayrı yönde gelişti. Yalnız kaybolmasınlar diye duruyor.

- `arsiv/B3-T-RAPOR.md` ve `arsiv/B3-T-surumu.patch`: B3 işinin T oturumunda yazılan, birleştirilmeyen
  ikinci sürümü. Taban commit: `936a97f`. Depoya giren sürüm `B3-RAPOR.md`.
- `arsiv/B3-stash.patch`: B3 oturumunun gönderilmemiş değişikliği. 6 dosyanın 5'i depoda zaten aynı; yalnız
  `tools/sim/sim_story.gd` farkı girmedi (bot, ana görevin istediği binayı önce kurar; Kışla ve atölyeler öne alınır).

## Yalnız B3'ün T sürümünde bulunan ölçümler (eski sürüme ait)

- Bölgesel yükleme: işleyen düğüm 373–387'den 327–340'a, etkin fizik nesnesi 101'den 86'ya indi.
- Yazılımsal çizimde yüksek kalite karesi yaklaşık 60 ms, düşük kalite 8 ms. Işık ve gölge maliyeti cihazda ölçülmeli.
- Denek 0 gecesinde (zorla yolu) 11 koşunun 2'sinde ağır kayıp oldu, birinde üs düştü.
- O raporda kararsız kalan öneriler: Karargâh 1 nüfus sınırını 10'dan 12'ye çıkarmak, başlangıç metalini artırmak,
  üretimi öne almak, dalga büyümesini azaltmak. Sonraki kararlar (77, 80–98) çoğunu geçersiz kıldı.

## Açık teknik notlar

- **Uzak engeller (H):** `scripts/world/region.gd` içindeki `CHUNK_CONTAINERS` listesinde `Obstacles` var. Oyuncudan
  900 px'ten uzak engelin çarpışması da kapanır; oyuncu yerleşimdeyken Orman enkazı ve Askerî köprüsü birlikleri
  durdurmaz. Birliklerin uzak ya da kilitli bölgeye yürüdüğü bir özellik gelirse engeller bu listeden çıkarılmalı.
- **check.sh (H):** ana sahne menü olduğu için `tools/check.sh` oyun haritasını açmaz; haritayı testler ve bot kapsar.
- **Moral değerleri (B3):** kayıpsız gece +4 ve kurtarma +3, `tests/test_moral_saglik.gd` içinde sabit denetlendiği
  için değiştirilmedi; yalnız yüksek moral eşiği 75'ten 85'e alındı.
