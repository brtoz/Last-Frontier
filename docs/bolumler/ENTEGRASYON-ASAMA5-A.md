# Entegrasyon Raporu: Aşama 5, Dalga A (H, I, J)

Dal: `entegrasyon/asama5-a` (main'e henüz birleşmedi, kullanıcı onayı bekliyor).

## Birleşenler
- **H. Dünya** (`bolum/dunya`): 4 bölgenin içeriği, Orman enkazı ve Askerî köprü engeli (kaynak + işçi CLEAR işi), terk edilmiş depolar, yeni toplanabilirler (yiyecek, mühimmat, ilaç, yakıt), parallax arka plan, bölge verisi (`data/regions/`). Başlangıç içeriği ve tüm hayatta kalanlar bölge sahnelerinde; `test_map` genel `Pickups`/`Units` boş.
- **I. Ekonomi** (`bolum/ekonomi`): Depo (kapasite), Gıda Üretim Alanı, Mühimmat Atölyesi, Hastane, Mühendislik Atölyesi (ön şart), PRODUCE işleri, gün doğumunda yiyecek dağıtımı.
- **J. Birlikler 2** (`bolum/birlik2`): 4 rol, iş önceliği, onarım (odun harcar), yaralanma/iyileşme, doktor tedavisi (ilaç), açlık etkisi, atış başına mühimmat ve mühimmatsız yakın dövüş.

## Koordinatör değişiklikleri
- Geçici `debug_auto_clear`, `debug_auto_produce` ve mühendis noktalarındaki `debug_auto_build` kapatıldı (işler artık birliklerce yapılıyor). `test_dunya` beklentisi buna göre çevrildi.
- `EconomyManager`, `BuildSites` altından `Systems` altına taşındı.
- `SaveManager.LOAD_ORDER`: `obstacle:`, `cache:` ve `economy` eklendi (engeller oyuncudan önce yüklenir).
- `test_map.tscn` çakışması (H'nin içerik taşıması × I'nın binaları) elle çözüldü.

## Test
- `tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ (12 test dosyası).
- Gerçek ana sahnede bot simülasyonu (toplama, kurtarma, inşa, engel temizleme, işçilerin ~%40'ını askere çevirme; 6x hız):
  - Çalışanlar: binalar işçilerce kuruluyor, Depo kapasiteyi artırıyor (odun 50→90), çiftlik yiyeceği dolduruyor, yiyecek her şafak dağıtılıyor (aç kalan yok), Orman enkazı 2. gün işçilerce temizleniyor ve bölge açılıyor, köprü 4. gün temizleniyor ve mühendis kurtarılıyor, yaralanma/doktor iyileştirmesi çalışıyor, hasarlı duvarlar için REPAIR işi açılıyor. Betik hatası yok.
  - **Sorun (denge):** mühimmat 2. gecenin sonunda bitiyor (başlangıç 40). Mühimmat Atölyesi mühendis ister; mühendis ancak Askerî bölge açılınca (köprü, ~4. gün) gelir. Arada askerler yalnızca yakın dövüş (4 hasar) yapar ve 3.-4. gece duvarlar düşüp oyun biter. Bot en iyi koşuda 4. gecede kaybetti.
  - Gündüz süresi: oyuncu hızı 110 px/sn; yerleşimden Kasaba sonuna ~36 sn, Askerî sonuna ~59 sn. 180 sn gündüzde gidip dönmek mümkün ama Askerî için gündüzün yarıdan fazlası yolda geçer.
- Ekran görüntüleri (xvfb, 1280x720): yerleşim, Orman, Kasaba, Askerî.
- Cihazda denenmedi.

## Onay bekleyen kararlar
1. **Mühimmat dengesi** (öneri: hepsi küçük veri değişikliği):
   a) Başlangıç mühimmatı 40 → 80;
   b) Mühimmat Atölyesi'ni işçi kurabilsin (ön şart Mühendislik Atölyesi kalsın), Hastane mühendis istemeye devam etsin;
   c) Mühimmatsız yakın dövüş 4 → 6 hasar.
2. Gündüz süresi 180 sn kalsın mı (öneri: şimdilik kalsın, Dalga B keşif tehlikeleriyle birlikte yeniden bakılsın).
3. H'nin kararları: engel maliyetleri (enkaz 12 odun/20 iş, köprü 20 odun + 10 metal/45 iş), bölge kaynak çarpanları (Orman 1,25, Askerî 1,5), tehlike seviyeleri 0-3; H'nin yardımcı betikleri `scenes/world/regions/` altında kaldı.
4. I'nın kararları: depo dolu/girdi yokken üretim birikmez; yeni binalar yolu kesmez; Mühendislik Atölyesi'ni işçi kurar, Hastane ve Mühimmat Atölyesi atölye + mühendis ister; ön şarta yalnızca inşaat başlarken bakılır; değerler tahmini (temel odun kapasitesi 50 vb.).
5. J'nin kararları: dönüşüm yalnız işçi↔asker; iş önceliği BUILD > REPAIR > CLEAR > PRODUCE; onarım %90 altı, 20 can/odun, mühendis 2 kat hızlı; yaralanma %35, doktorsuz dinlenme 0,2 can/sn; tedavi yaralanma başına 1 ilaç; açlıkta iş hızı ve hasar ×0,5.

## Bilinen eksikler
- HUD'da yalnız odun ve metal görünüyor; diğer kaynaklar, kapasite, roller ve bölge bilgisi Dalga B / K'da.
- Gündüz bölgelerde tehlike yok (Dalga B / L).
- APK derlenmedi.

---

# Dalga B (K, L): `entegrasyon/asama5-b`
- **K. Arayüz 2:** HUD'da 6 kaynak + kapasite, düşük mühimmat uyarısı, bölge adı, bildirim satırı; 4 sekmeli yönetim ekranı (Birlikler, Kaynaklar, Binalar, Bölgeler).
- **L. Keşif:** Orman, Kasaba ve Askerî'de 3'er gündüz karşılaşma noktası (Walker/Runner grupları, tehlikeye göre boyut), ödül, yenilenme, kayıt.
- Koordinatör: `SaveManager.LOAD_ORDER`'a `encounter:` eklendi. Çakışma yok.
- Test: check/test TEMİZ (14 test dosyası); 4 günlük simülasyonda betik hatası yok; ekran görüntüleri (HUD, menü sekmeleri).
- **Bulgu:** GDD 1'e göre oyuncu doğrudan saldıramaz ve askerler yerleşimden çıkmaz; bu yüzden karşılaşma grupları temizlenemiyor, ödüllere ulaşılamıyor. Ayrıca kurtarılan hayatta kalanlar yerleşime yürürken bu gruplara yakalanabiliyor (simülasyonda Orman'dan kurtarılan 2 işçi öldü). Karar bekliyor.

## Kullanıcı kararlarının uygulanması (KARARLAR 21-23)
- `Balance.STARTING_RESOURCES` mühimmat 80; `data/economy/economy.tres` temel mühimmat kapasitesi 60 → 100 (aksi hâlde başlangıç kapasiteyi aşıp atölye üretemiyordu); `ammo_workshop.tres` `builder_role` kaldırıldı; `unit_stats.tres` `melee_damage = 6`.
- `zombie.gd`: dolaşma kipinde `ROAM_TARGET_GROUPS = [player]`.
- `encounter_point.gd`: ödül grup doğunca çıkar; alınınca `reward_cooldown = respawn_days`; kayıtta `reward_cooldown`.
- Testler: `test_ekonomi`, `test_arayuz2` beklentileri yeni karara göre; `test_entegrasyon`'a karşılaşma ve kapasite gerileme testi.
- Simülasyon (7 gün): Mühimmat Atölyesi 2. gün kuruldu, mühimmat hiç bitmedi (en düşük ~54), 8. güne ulaşıldı, duvar kaybı yok, 1 asker öldü. Not: oyun artık bot için kolay görünüyor; ileriki gecelerin zorluğu dalga ayarıyla izlenmeli.
