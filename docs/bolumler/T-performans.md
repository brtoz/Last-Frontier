# T. Performans

**Dal:** `bolum/performans` · **GDD:** 17.6, 17.5

Önce oku: `docs/MIMARI.md` (Ayarlar, Sahiplik), `docs/KARARLAR.md`, `docs/bolumler/PLAN-ASAMA7.md`, `docs/bolumler/ENTEGRASYON-ASAMA6-B.md`.

S (görsel), U (ses), W (menü) aynı anda geliştiriliyor. S, karakter sahnelerine sprite ve efekt ekliyor; çakışmayı azaltmak için optimizasyonlarını küçük, davranışı değiştirmeyen commit'lerle yap ve her birini testle doğrula.

## Yapılacaklar
1. **Ölçüm sahnesi** (`scenes/bench/bench.tscn`, `tools/bench/run_bench.sh`): gerçek harita, 60 zombi (tüm türler) + 25 birlik + tüm binalar + gece; ekransız ve xvfb'li koşu. Çıktı: ortalama/en kötü kare süresi, fizik süresi, düğüm ve nesne sayısı, bellek. Bugünkü değerleri raporun başına yaz.
2. **Darboğazlar:** profil çıktısına göre. Adaylar: her karede grup taraması (`get_nodes_in_group`) yapan AI'lar, hedef arama, birlik iş yoklaması, bölge dışındaki zombi/birlik işlemleri (`RegionManager` etkin olmayan bölgeleri zaten kapatıyor mu, doğrula), fizik katmanları, çok sayıda `Line2D`/çizim.
3. **Uygula:** davranışı değiştirmeyen optimizasyonlar: önbellekli listeler, düşük frekanslı düşünme (her karede değil), uzak/ekran dışı nesnelerde işlem azaltma, nesne havuzu (mermi izi, efekt), gereksiz `_process` kapatma. Her değişiklik testlerle; oyun mantığı aynı kalmalı (bot simülasyonu sonuçları benzer olmalı).
4. **Kalite seviyeleri:** `Settings.quality` → genel ayarlar (render ölçeği gerekiyorsa, ışık/gölge, parçacık üst sınırı için ortak bir yardımcı `scripts/perf/quality.gd`); S kendi ışık/parçacıklarını buna bağlayacak, sen ortak yardımcıyı ve varsayılanı (ilk açılışta cihaz gücüne göre tahmin: çekirdek sayısı/bellek) kur.
5. **Android ayarları:** `project.godot`/dışa aktarma için öneriler (ETC2/ASTC doku sıkıştırma, `gl_compatibility`, fizik tik hızı, `physics/common/max_physics_steps_per_frame`); değiştirdiğin her ayarı raporda gerekçesiyle yaz.
6. `tests/test_performans.gd`: optimizasyonların davranışı korudu (ör. düşük frekanslı hedef aramayla zombi yine en yakına gider, havuzdan gelen nesne temiz), kalite yardımcısının değerleri, ölçüm sahnesinin açılması (kısa koşu).

## Kapsam dışı
Görsel ve ses içeriği, menü.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/T-performans-RAPOR.md` (önce/sonra ölçümleri, yapılan optimizasyonlar, cihazda ölçülmesi gerekenler), dal gönderildi. Cihazda denenmedi diye belirt.
