# H. Dünya ve Bölgeler

**Dal:** `bolum/dunya` · **GDD:** 3 (3.1-3.4), 7.2, 13.2, 17.6 · **Plan:** `PLAN-ASAMA5.md`

Önce oku: `docs/MIMARI.md` ("Dünya", "Bölgeler", "İş türleri"), `docs/KARARLAR.md` (17-20), `docs/ART-BIBLE.md` (çevre ölçekleri, parallax, palet), raporlar `B-insa-RAPOR.md`, `D-birlik-RAPOR.md`.

`Region`, `RegionManager`, bölge sahneleri (boş kapsayıcılarıyla) ve haritaya yerleşimleri hazır. Sen bölgelerin **içini** doldurursun.

## Yapılacaklar
1. **Engeller** (`scripts/world/obstacles/`, `scenes/world/obstacles/`, `obstacles` grubu): bölge sınırında katman 7 `StaticBody2D` (oyuncu ve birlikler geçemez, zombiler geçer) + bir `Interactable`. Etkileşimde maliyet `ResourceManager.spend()` ile ödenir, `Job.new(Job.Type.CLEAR, engel, iş_miktarı)` panoya konur (D'nin işçileri şu an yalnızca `BUILD` alıyor; J bunu genişletecek, bu yüzden B'deki gibi `debug_auto_clear` bayrağı koy ve test haritasında **açık** bırak). İş bitince engel kalkar, `RegionManager.unlock(bölge_id)` ve `EventBus.obstacle_cleared(self)`. Kayıt sözleşmesi (durum ve ilerleme).
   - Orman: Başlangıç ile Orman sınırında (x ≈ -1000) **yol üzerindeki enkaz** (odun + iş).
   - Askerî Kontrol Noktası: Kasaba ile Askerî sınırında (x ≈ 4000) **yıkık köprü** (odun + metal + daha çok iş).
2. **Bölge içerikleri** (her bölgenin kendi sahnesinde, ilgili kapsayıcılara):
   - Kaynak noktaları: mevcut `ResourcePickup` sahnesini/betiğini kullan; yiyecek, ilaç, mühimmat ve yakıt için yeni pickup sahneleri (`scenes/world/pickups/`). Dağılım planı tablosuna göre (Orman: odun/yiyecek; Kasaba: yiyecek/metal/ilaç; Askerî: mühimmat/yakıt/metal). Uzak bölgede daha bol ama daha uzak (GDD 3.4 risk-ödül).
   - **Terk edilmiş depolar** (`Caches`, GDD 7.2): tek seferlik, birkaç kaynak türünü birden veren `Interactable`; kayıt sözleşmesi.
   - **Hayatta kalanlar** (`Survivors`): D'nin `Survivor` sahnesini kullan, `role` özelliği var. Kasaba'da en az 1 doktor adayı (`Const.ROLE_DOCTOR`), Askerî'de en az 1 mühendis adayı (`Const.ROLE_ENGINEER`), her bölgede birkaç işçi. `survivor_id` benzersiz olsun.
   - **Arka plan** (`Background`): ART-BIBLE'daki katman sayısı ve hızlarına uygun basit parallax (yer tutucu şekiller), bölgeye göre ayırt edilebilir ton (orman yeşil-kahve, kasaba gri, askerî zeytin). Mobil performans sınırlarına dikkat.
3. **Mevcut içeriği taşı:** `test_map.tscn`'deki `Pickups` (B'nin 20 noktası) ve `Units` altındaki 4 `Survivor` (D) şu an genel kapsayıcılarda. Bölgelerine taşı ya da kaldırıp bölge sahnelerinde yeniden kur; Başlangıç bölgesinde oyunun ilk dakikalarına yetecek kadar odun/metal kalsın. `test_map.tscn`'de bu taşıma ve engellerin eklenmesi sana tanınan istisnadır; `BuildSites`, `Systems`, `UI`'a dokunma.
4. **Bölge verisi** (`data/regions/`): bölge başına adı, önerilen tehlike seviyesi (L kullanacak), kaynak çarpanı gibi değerler; tahmin (GDD 21).
5. `tests/test_dunya.gd`: engelin oyuncuyu durdurup zombiyi geçirmesi, maliyet ve iş akışı, açılınca `RegionManager.is_unlocked`, depoların bir kez verip kaydedilmesi, her bölgede beklenen hayatta kalan rolleri, kayıt gidiş-dönüşü.
6. Kontrol: `tools/check.sh`, `tools/test.sh` TEMİZ. Geçici bir betikle oyuncuyu baştan sona yürütüp kilitli bölgelerde durduğunu, engel temizlenince geçtiğini gör; raporda yaz.

## Kapsam dışı
Gündüz zombi grupları (L), yeni binalar ve üretim (I), doktor/mühendis davranışı (J), hikâye belgeleri (Aşama 6).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.
