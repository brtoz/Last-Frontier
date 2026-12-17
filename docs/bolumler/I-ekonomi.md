# I. Ekonomi Genişlemesi

**Dal:** `bolum/ekonomi` · **GDD:** 7, 8 (8.1-8.2), 6.3-6.4 (binalar) · **Plan:** `PLAN-ASAMA5.md`

Önce oku: `docs/MIMARI.md` ("Depo ve tüketim", "İş türleri", "İnşa ve işçi akışı"), `docs/KARARLAR.md` (özellikle 6, 19), rapor `B-insa-RAPOR.md` (bina sistemi senin temelin).

Çekirdekte hazır: 6 kaynak türü, `ResourceManager` kapasitesi (`set_capacity`), `Job.Type.PRODUCE` (bitmeyen iş), `job.required_role`, sinyaller `resource_capacity_changed`, `food_distributed`.

## Yapılacaklar
1. **Yeni binalar** (B'nin `BuildingData` / `Building` / `BuildSite` sistemini genişlet; `data/buildings/`):
   - **Depo**: kaynak kapasitesini artırır. Temel kapasite (depo yokken) ve depo başına artış tahminleri `data/economy/` içinde; toplamı `ResourceManager.set_capacity` ile uygula, depo yıkılınca geri düşür.
   - **Gıda Üretim Alanı**: içinde çalışan işçi başına yiyecek üretir.
   - **Mühimmat Atölyesi**: metal harcayarak mühimmat üretir (çalışan işçiyle).
   - **Hastane**: J'nin doktorları burada çalışır ve yaralıları tedavi eder. Sen binayı ve doktor çalışma noktasını sağla (`Watchtower.DefendPoint` gibi bir işaretçi ve `Hospital.all(tree)` benzeri bir liste).
   - **Mühendislik Atölyesi**: gelişmiş binaların ön şartı. **Gelişmiş binalar** (Hastane, Mühimmat Atölyesi) yalnızca Mühendislik Atölyesi varken inşa edilebilir ve inşa işleri `required_role = Const.ROLE_ENGINEER` taşır (GDD 6.4).
2. **Üretim:** üretim binası tamamlanınca `Job.Type.PRODUCE` işi ilan eder (kapasite kadar işçi yuvası). `job.progressed` / çalışma miktarını üretime çevir (ör. 10 işçi-saniyesi = 1 yiyecek). Kapasite doluysa üretim durur. Gece işçiler işi bırakır (D'nin mevcut davranışı), üretim durur. D'nin işçileri şu an yalnızca `BUILD` alıyor; J `PRODUCE`'u da alacak. Bu yüzden `debug_auto_produce` bayrağı koy ve test haritasında açık bırak.
3. **İnşa noktaları:** `test_map.tscn` → `BuildSites` altına yeni binalar için 4-5 nokta ekle (yerleşim içinde, duvarların arasında, x ≈ -300..300). Bu ortak dosyada sana tanınan istisnadır.
4. **Yiyecek tüketimi** (KARARLAR #19, `scripts/economy/`): gün doğumunda (gün 1 hariç) nüfus = `UnitManager.get_units().size()` (oyuncu dahil değil); kişi başı 1 yiyecek harca, yetmezse yetebildiği kadar; `EventBus.food_distributed(doyan, aç_kalan)` yay. Açlığın etkisini J uygular.
5. **Başlangıç ve denge:** başlangıç kaynakları `Balance.STARTING_RESOURCES`'ta (çekirdek: yiyecek 10, mühimmat 40). Değişiklik gerekirse raporda "çekirdek değişiklik isteği" yaz. Maliyetler, üretim hızları, kapasiteler tahmin (GDD 21); hepsi veri dosyalarında.
6. Kayıt sözleşmesi: yeni binalar mevcut `BuildSite` kaydıyla gelir; üretim durumu ve depo kapasitesi yüklemeden sonra doğru kurulmalı.
7. `tests/test_ekonomi.gd`: depo kapasitesi (kur/yık), gelişmiş bina ön şartı ve mühendis şartı, üretimin çalışmaya bağlı ilerlemesi ve kapasitede durması, metal→mühimmat dönüşümü, gün doğumu yiyecek dağıtımı (yeterli / yetersiz), kayıt gidiş-dönüşü.
8. Kontrol: `tools/check.sh`, `tools/test.sh` TEMİZ.

## Kapsam dışı
Bina geliştirme/seviye (Aşama 6), jeneratör ve elektrik, yakıt tüketimi (yakıt toplanır ve depolanır ama Aşama 5'te tüketilmez; raporda belirt), doktor/mühendis davranışı (J), arayüz (K).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.
