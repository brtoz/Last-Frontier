# Aşama 8, Dalga B entegrasyonu (Z + koordinatör) — Sürüm 1.0.0

Dal: `entegrasyon/asama8-b` (main + yükleme döngüsü düzeltmesi + `bolum/denge`). Çakışma yok.

## Koordinatör
- `ResearchManager`: araştırma ağacı `preload` yerine ilk kullanımda `load` (BuildingData ↔ ResearchManager ↔ research_tree döngüsü kırıldı; dışa aktarmada dönüştürme hatası yok).
- Hikâye botu `tools/sim/sim_story.gd` depoda (yerel dışlama yüzünden ilk commit'e girmemişti).
- Sürüm 1.0.0 (kod 4).

## Z (denge)
Ölümlerin çoğu davranış hatasıydı (H1-H4, `scripts/ai/units`): uzaktaki işçi gece dışarıda yakalanıyordu, yaralı yavaş çekiliyordu, yaralılar duvar dibindeki yatakta ölüyordu, Spitter menzili asker menzilinden uzundu. Sayı değişikliği yalnız Spitter menzili ve Denek 0. Dalga eğrisi ve KARARLAR 37/38 değişmedi; ilk 6 gün aynı. Ayrıntı ve 6 karar: `Z-RAPOR.md`.

## Denetim
- `tools/check.sh` TEMİZ (bir koşuda ses kaynaklı aralıklı "resources still in use at exit" görüldü, sonraki 3 koşu temiz; bilinen, zararsız).
- `tools/test.sh` TOPLAM TEMİZ (yeni `test_denge`).
- Bot (kayıt silinmiş): zorla + teslim → 8. gün "Kapalı Kapılar", 0 kayıp; yardım + yayın `final_day=12` → "Yeni Şafak", 1 kayıp; yardım + yayın varsayılan → 9. gün "Yeni Şafak", 15 kayıp (hazırlıksız erken final). Betik hatası yok. Z'nin kendi 19 koşusunda da yok.
- Not: bot için `override.cfg` varken `tools/test.sh` çalıştırılmamalı (bot test sürecine karışır).

## Sürüm 1.0.0
- `export/son-sinir-debug.apk` (telefonda deneme) ve `export/son-sinir-release.aab` (yükleme anahtarıyla imzalı, `jarsigner` doğrulandı; hedef SDK 36, sürüm 1.0.0/4, izin yok). AAB'den üretilen evrensel APK'nın paketi masaüstünde açıldı, hata yok.
- Yükleme: `docs/YAYIN.md` (hesap açılınca).
