# Aşama 7, Dalga B entegrasyonu (X1, X2)

Dal: `entegrasyon/asama7-b` (main + `bolum/cila-arayuz` + `bolum/cila-oyun`). Çakışma yok; X2'nin `management_menu.gd`'ye eklediği 2 satırlık kilit nedeni X1'in sürümüne temiz birleşti.

## Denetim
- `tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ (yeni: `test_cila_arayuz.gd`, `test_cila_oyun.gd`).
- Uygulama simgesi bağlandı: `project.godot` `config/icon`, `export_presets.cfg` launcher simgeleri (192 + uyarlanabilir 432 ön/arka). Sürüm 0.7.1 (kod 2).
- Debug APK yeniden üretildi (`tools/export_apk.sh`, 63 MB, dışa aktarmada hata yok). APK içindeki paket masaüstünde açıldı: menü ve oyun sahnesi hatasız.

## Onaylanan istisnalar (koordinatör)
- X1: `scripts/core/settings.gd` ipucu API'si; `URETIM-KAYDI.md` X1 bölümü.
- X2: `test_map.tscn` → `BuildSites/Farm` ve `BuildSites/ResearchDesk`'te `required_flag`/`locked_reason`; `Ground/Tiles` düğümü; `management_menu.gd`'de kilit nedeni.

## Bot denemeleri
- Zorla + teslim: 7. günde **"Kapalı Kapılar"**, betik hatası yok.
- Yardım + yayın, final 12. güne ertelenmiş: üs 12. gecede düştü. Aynı deneme değişikliksiz main'de de 13. günde düştü; yani Dalga B'den gelen bir gerileme değil. Bot birliklerini her gece kaybediyor (Dalga A'daki "Yeni Şafak" sonucu şanslı bir koşuydu). Gerçek oyuncu dengesi cihaz denemesinde değerlendirilmeli.

## Ekran görüntüleri (xvfb, 1280x720)
Yeni ana menü (piksel başlık, kamp ateşi sahnesi), HUD ikonları (gündüz/gece), portreli diyalog (Telsiz), gece pencere ışıkları ve kamp ateşi, yönetim menüsü.

## Onay bekleyen kararlar
X1 raporunda 9, X2 raporunda 7.

## Kalan
- Cihaz denemesi (dokunma, akıcılık, okunabilirlik, çentik) ve bulgulara göre düzeltme turu.
- Google Play yayını sonraki aşama (KARARLAR 42).
