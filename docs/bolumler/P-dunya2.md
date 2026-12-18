# P. Yeni Bölgeler ve Araç

**Dal:** `bolum/dunya2` · **GDD:** 3.2, 3.3, 3.4, 7.1 (yakıt: araçlar)

Önce oku: `docs/MIMARI.md` (Bölgeler Aşama 6, Hikâye sözleşmesi), `docs/KARARLAR.md` (17, 22, 25, 28), `docs/HIKAYE.md`, `docs/ART-BIBLE.md`, raporlar `H-dunya-RAPOR.md`, `L-kesif-RAPOR.md`, `ENTEGRASYON-ASAMA5-A.md`.

M, N ve O aynı anda geliştiriliyor; onların dosyalarına dokunma. Belgeleri (M'nin `document_pickup`) ve görevleri bağlamayı Q yapacak; sen yerlerini hazırla.

## Yapılacaklar
1. **5 bölgenin içeriği:** Yer Altı Tesisi, Hastane, Sanayi Bölgesi, Şehir Merkezi, Son Sığınak. İskeletler `scenes/world/regions/` altında hazır. Her biri için:
   - arka plan stili (`region_background.gd`'ye yeni stiller),
   - `data/regions/<id>.tres` (tehlike: Hastane 2, Sanayi 3, Yer Altı 4, Şehir Merkezi 5, Son Sığınak 3; kaynak çarpanı; öne çıkan kaynaklar; açılma ipucu),
   - kaynak noktaları, terk edilmiş depolar, karşılaşma noktaları (`Encounters`, L'nin sahnesi),
   - hayatta kalanlar,
   - hikâye için işaret noktaları (`Marker2D`, adları `DocSpot1..`, `StorySpot..`; Q belge/karakter koyacak).
2. **Özel karakterler** (Survivor, `survivor_id` sabit):
   - `kemal` (mühendis, Askerî'deki mevcut mühendisin yerine),
   - `leyla` (doktor, Hastane),
   - `selim` (Sanayi; kurtarılmaz, `can_interact` kapalı yer tutucu: Q diyaloğa bağlayacak),
   - `erdem` (Şehir Merkezi'nde telsiz noktası, yer tutucu).
3. **Bayrak şartlı açılma:** `RegionObstacle`'a `required_flag` (ve ipucu metni) ekle; bayrak yoksa etkileşim ipucunu gösterir, maliyet alınmaz. Engeller:
   - Hastane yolu: kilitli kapı; mühendis CLEAR işi + metal (bayrak yok).
   - Sanayi: `askeri_kayitlari`.
   - Yer Altı: `anahtar_kart`.
   - Şehir Merkezi: `yeralti_kayitlari`.
   - Son Sığınak: `erdem_telsizi`.
   Engel yerleri bölge sınırlarında (MIMARI). Hastane, Orman'ın solunda olduğu için Orman açıkken ulaşılır.
4. **Araç:**
   - Askerî'de hurda araç: mühendis BUILD işiyle onarılır (maliyet metal + yakıt). Onarılınca `arac_onarildi` bayrağı konur ve araç yerleşime (x ≈ 450, duvarın dışı değil içi: duvar 350'de, uygun yeri seç) taşınır.
   - Yerleşimdeki araçla etkileşim: yalnız gündüz, açık bölgelerden birinin girişine ışınlanma.
   - Bölge başına yakıt maliyeti uzaklığa göre, `TechManager.modifier(&"vehicle_fuel_cost")` ile çarpılır.
   - Varış noktasında dönüş için ikinci etkileşim noktası (yakıtla geri dönüş).
   - Hedef seçimi şimdilik etkileşim metniyle (ör. her dokunuşta sıradaki hedefe geç, uzun bas/ikinci düğme yok). R daha iyi bir seçim ekranı yapacak; API: `Vehicle.destinations()`, `Vehicle.travel_to(region_id) -> bool`.
   - `vehicle_traveled` yayılır.
5. **Kayıt:** araç durumu (onarıldı mı, nerede) ve yeni engeller mevcut kayıt sözleşmesiyle (`obstacle:` var; araç için `vehicle`). `LOAD_ORDER`'ı koordinatör günceller.
6. `tests/test_dunya2.gd`: 5 bölgenin verisi ve içeriği, bayrak şartlı engel (bayraksız başlamaz, bayrakla başlar), araç onarımı, yolculuk (gündüz şartı, yakıt, gece kapalı), kayıt. Mevcut `test_dunya.gd`, `test_kesif.gd` geçmeye devam etmeli.

## Kapsam dışı
Görev ve diyalog metinleri (Q), araç seçim ekranı (R), gerçek sprite'lar.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/P-dunya2-RAPOR.md`, dal gönderildi.
