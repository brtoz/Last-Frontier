# Y1. Dil: Altyapı ve Arayüz

**Dal:** `bolum/dil-arayuz` · **KARARLAR:** 48-52

Önce oku: `docs/MIMARI.md` (**Yerelleştirme sözleşmesi**, Sahiplik, Ayarlar), `docs/KARARLAR.md` (44-52), `docs/bolumler/PLAN-ASAMA8.md`, raporlar `X1-RAPOR.md`, `W-menu-RAPOR.md`, `R-arayuz3-RAPOR.md`. Temel hazır: `Settings.language/set_language/default_language`, `locale/en_ui.po` (örnek satırla), `tests/test_dil_temel.gd`.

Y2 aynı anda `locale/en_content.po`'yu yazıyor (veri metinleri). O dosyaya yazma; veri metinlerini ekrana basan kodu `tr()` ile sarmak senin işin.

## Yapılacaklar
1. **`tr()` dönüşümü:** `scripts/ui/` ve `scenes/ui/` (menu dahil) içindeki bütün görünen metinler. Sahnelerdeki sabit `text` değerleri Godot'un otomatik çevirisiyle çalışır (`auto_translate_mode`), koddan yazılanlar `tr()` ile. Biçimli metinler kalıp anahtar (`tr("%s metal eksik") % n`); metin parçalayıp birleştirme varsa kalıba çevir.
2. **Arayüz dışındaki görünen metinler:** HUD'a/istemlere metin gönderen başka klasörlerdeki yerler (inşa istemi, görev bildirimi, "Yeni görev: ...", bina/bölge adları, kaynak adları, telsiz, sonsöz ekranı). Kod davranışı değişmeden yalnız `tr()` ekle (sahiplik istisnası). Veri metni (`display_name`, `title`, diyalog `speaker`/`text`, belge, görev, araştırma, sonsöz paragrafları) ekrana basılırken çevrilir; `.tres` Türkçe kalır.
3. **Dil seçimi:** Ayarlar ekranına "Dil / Language" (Türkçe / English). Değişim anında uygulanır: açık ekranlar ve HUD yenilenir (`settings_changed` ya da `NOTIFICATION_TRANSLATION_CHANGED`).
4. **`locale/en_ui.po`:** bütün arayüz metinlerinin İngilizcesi. Kısa, oyun arayüzü dili (Build, Upgrade, Workers, Night 3...). Oyun adı ve özel adlar çevrilmez (MIMARI).
5. **Çıkarma betiği** `tools/i18n/extract.gd` (+ `tools/i18n/README.md`): kod ve sahnelerdeki `tr("...")` ve sahne `text` değerlerini tarar, `.pot` üretir, `.po`'da eksik/fazla anahtarları listeler. Y2 için veri `.tres` metinlerini de çıkarabilmeli (`--content`): diyalog satırları, konuşan adları, `display_name`, `title`, `description`, belge ve sonsöz metinleri. Y2 kendi geçici betiğiyle başlayacak; seninki gelince raporunda uyumlamasını iste (koordinatöre yaz).
6. **Taşma denetimi:** İngilizcede 640x360'ta (ve 19.5:9, 4:3) düğme, panel ve HUD metinleri taşmamalı. Gerekirse yazı boyutu yerine düzen ayarı ya da daha kısa çeviri.
7. `tests/test_dil_arayuz.gd`:
   - İngilizcede ana menü, ayarlar, duraklatma, HUD, yönetim (tüm sekmeler), araştırma, görev, araç, diyalog kutusu ve sonsöz ekranında Türkçe kalan metin yok. Denetim: görünen her `Label`/`Button` metni ya `en_ui.po`/`en_content.po`'daki bir çeviri, ya sayı/ikon, ya da özel ad listesinde.
   - Dil değişimi açık ekranı yeniler.
   - Taşma yok (metin genişliği ≤ kontrol genişliği).
   - Türkçede eski görünüm aynı.
   - Çıkarma betiği eksik anahtar bulmuyor.

## Kurallar
- Ekran görüntüsü (xvfb, 1280x720): İngilizcede ana menü, ayarlar (dil seçimi), HUD, yönetim, diyalog. Raporda anlat.
- Davranış değiştirme; yalnız metin ve düzen.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/Y1-RAPOR.md` ("onay bekleyen kararlar" dahil: terim seçimleri), dal gönderildi. Cihazda denenmedi diye belirt.
