# L. Keşif Tehlikeleri

**Dal:** `bolum/kesif` · **GDD:** 3.4, 9, 10 · **Temel dal:** `entegrasyon/asama5-a`

Önce oku: `docs/MIMARI.md`, `docs/KARARLAR.md` (özellikle şafakta zombilerin geri çekilmesi), `docs/bolumler/C-zombi-RAPOR.md`, `H-dunya-RAPOR.md`, `J-birlik2-RAPOR.md`, `ENTEGRASYON-ASAMA5-A.md`.

K (arayüz) aynı anda başka oturumda geliştiriliyor; onun dosyalarına dokunma.

## Yapılacaklar
1. **Gündüz karşılaşmaları:** Bölgelerde gündüz dolaşan küçük Walker/Runner grupları (GDD 3.4: uzak bölge = daha tehlikeli, daha ödüllü). Her bölge sahnesinin hazır `Encounters` kapsayıcısına karşılaşma noktaları (spawner) yerleştir. Grup boyutu ve Runner oranı bölgenin `RegionData.danger_level` değerine göre artar (Başlangıç 0: karşılaşma yok).
2. **Davranış:** grup, noktasının çevresinde dolaşır; oyuncu (veya yakındaki birlik) belirli menzile girince saldırır, oyuncu uzaklaşınca bir süre sonra noktasına döner. Gece dalgası mantığına (WaveManager, şafakta geri çekilme) karışmaz; gündüz karşılaşma zombileri gece dalgasına sayılmaz. Yerleşime yürümezler.
3. **Yenilenme:** bir nokta temizlenince belirli gün sonra (veri ile) yeniden dolar. Bölge devre dışıyken (`Region.set_active(false)`) noktalar işlemez; zombiler kaybolmaz, donar.
4. **Ödül:** temizlenen noktanın yanında küçük bir ödül (bölgenin öne çıkan kaynağından, `RegionData.featured_resources`, `resource_multiplier` ile ölçekli); H'nin `SupplyCache` veya `ResourcePickup` sahnesini yeniden kullan.
5. **Kayıt:** nokta durumu (temizlendi mi, kaç gün sonra dolacak) kayıt sözleşmesiyle (`saveable` grubu, kimlik `encounter:<id>`). Kayıtta canlı zombiler saklanmaz; yükleyince temizlenmemiş noktalar yeniden doldurulur.
6. Denge değerleri `data/encounters/` altında.
7. `tests/test_kesif.gd`: tehlike seviyesine göre grup boyutu, menzile girince saldırı ve uzaklaşınca dönüş, gece dalgası sayımına girmeme, temizlenince ödül ve yenilenme süresi, devre dışı bölgede donma, kayıt/yükleme.

## Sahiplik
`scripts/world/encounters/`, `scenes/world/encounters/`, `data/encounters/`, `tests/test_kesif.gd`, `docs/bolumler/L-kesif-RAPOR.md`. İstisnalar: bölge sahnelerinin (`scenes/world/regions/*.tscn`) yalnızca `Encounters` kapsayıcısına sahne örneği ekleyebilirsin; `scripts/ai/zombies/` altında C'nin zombisine gündüz dolaşma davranışı için gereken en küçük, geriye uyumlu eklemeyi yapabilirsin (C'nin testleri geçmeye devam etmeli; değişikliği raporda yaz). `EventBus`'a yeni bir "L" bloğunda sinyal ekleyebilirsin. `SaveManager.LOAD_ORDER` güncellemesini koordinatör yapar; raporda belirt.

## Kapsam dışı
Brute, Spitter, yeni zombi türleri; görevler; gece dalgası dengesinin değiştirilmesi.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ; rapor yazıldı, dal gönderildi.
