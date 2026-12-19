# Entegrasyon: Aşama 9 Dalga B

**Dal:** `entegrasyon/asama9-b` (main'den). Main'e onay bekliyor. Cihazda denenmedi.

## Birleştirilenler
- **Sesler** (`ses/starter-yeniden`): 58 ses ElevenLabs Starter planla, aynı tariflerle yeniden üretildi; ticari kullanım hakkı Starter'da. Ses düzeyleri aynı (efekt −16, müzik −18, ortam −22 LUFS), dosya adları aynı.
- **B1 Arayüz 4** (`bolum/arayuz4`): HUD durum satırı, Aşama 9 bildirimleri, yönetim ekranında Yerleşim bölümü ve Eşlik, Ekipman sekmesi, görev satırı, bağlamsal ipuçları, `en_ui.po` çevirileri. Rapor: `B1-RAPOR.md`.
- **B2 Ara sahneler ve kayıtlar** (`bolum/ara-sahne`): 5 ara sahne (20 Pixelbolt panosu), 9 ses kaydı (altyazıyla; ses dosyaları sonra), tekrar izleme, belge arşivinde dinleme. Rapor: `B2-RAPOR.md`, seslendirme listesi `B2-SESLER.md`.
- **B3 Performans ve denge** (`bolum/denge2`): bölgesel yükleme, bench senaryoları, botun ekonomi kipi, paralel bot koşturucu, `test_denge2`. B3 oturumu haftalık sınıra takıldığı için bot ve bench koşularını ve raporu koordinatör yaptı. Rapor: `B3-RAPOR.md`.

Dallar eski (yeniden yazım öncesi) main'den çıkmıştı. Commit'leri yeni main'in üstüne tek tek alındı, yazarlar brtoz. Çakışma olmadı.

## Entegrasyon düzeltmeleri
- **Geri tuşu:** Android geri tuşu açık ara sahneyi geçer (`App.handle_back` → `&"skipped_cutscene"`); `test_ara_sahne`'ye denetim eklendi (B2 isteği).
- **"Atla" düğmesi:** ara sahne düğmesi "Geç" yerine "Atla" ("Skip"). "Geç" anahtarı kontrol noktası kapısında "Pass" anlamında kaldığı için ayrı anahtar açıldı.
- **MIMARI:** B2 ve B3 sözleşmeleri eklendi.

## Doğrulama
- `tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ. Son düzeltmeden sonra etkilenen testler (`test_ara_sahne`, `test_menu`, `test_dil_*`) ayrıca TEMİZ.
- **Ekran görüntüleri:** `docs/bolumler/B1-ekran/` ve `art/onizleme/cutscenes/ekran_*.png` (TR ve EN).
- **Bot:** 6 koşu (3 yol × 2 tohum) üçü de kazanıldı, ölüm 0–1, `SCRIPT ERROR` yok. Ekonomi kipinde bot kazanamıyor; ayrıntı ve öneriler `B3-RAPOR.md`'de.
- **Bench:** bölgesel yüklemeyle keşifte etkin düğüm sayısı 3170'ten 899'a, process süresi 4.3 ms'den 2.0 ms'ye indi.

## Kullanıcıya sorulacaklar
1. **Ekonomi denge ayarı** (B3 karar 1): mühimmat ve metal darlığı.
2. **Seslendirme:** Leyla örneği uygunsa kalan 9 kayıt TR ve EN üretilecek (yaklaşık 3.200 ElevenLabs kredisi).
3. B1 (10 karar) ve B2 (9 karar) raporlarındaki onay bekleyen kararlar. Hepsi küçük arayüz ve metin seçimleri; varsayılanlar uygulanmış durumda.
4. Main'e gönderim, ardından 1.1.0 (sürüm kodu 5) APK/AAB.
