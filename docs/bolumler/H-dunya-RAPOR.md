# H. Dünya ve Bölgeler: Rapor

**Dal:** `bolum/dunya` · **Durum:** bitti · `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ · **Cihazda denenmedi.**

## Ne yapıldı
| Dosya | İçerik |
|---|---|
| `scripts/world/obstacles/region_obstacle.gd` | `RegionObstacle` (Interactable). `Blocker` (katman 7 `StaticBody2D`, 32x240) oyuncu ve birlikleri durdurur, zombiler geçer. Etkileşimde `ResourceManager.spend(cost)` ve `Job.new(Job.Type.CLEAR, WorkPoint, work_required)` panoya. İş bitince engel gizlenir, çarpışma kapanır, `RegionManager.unlock(region_id)`, `EventBus.obstacle_cleared(self)`. İş iptalinde (`JobBoard.cancel`) maliyet iade edilir. `debug_auto_clear`: sahipsiz iş kendiliğinden ilerler (B'nin `debug_auto_build`'i gibi). Gruplar: `obstacles`, `saveable`, `interactables`. |
| `scenes/world/obstacles/debris.tscn` | Yoldaki enkaz: 12 odun, 20 iş. |
| `scenes/world/obstacles/broken_bridge.tscn` | Yıkık köprü: 20 odun + 10 metal, 45 iş. |
| `scripts/world/caches/supply_cache.gd`, `scenes/world/caches/supply_cache.tscn` | `SupplyCache` (Interactable, GDD 7.2): bir kez aranır, `contents` sözlüğündeki kaynakları bölge çarpanıyla verir, sonra boş görünür ve etkileşime kapanır. `EventBus.cache_opened(cache, loot)` yayar. |
| `scenes/world/pickups/{food,medicine,ammo,fuel}_pickup.tscn` | Yeni kaynak noktaları. B'nin `ResourcePickup` betiğini kullanır (`resource_type` = "food" vb.; `@export_enum` yalnız editör ipucu, değer string olarak çalışıyor). |
| `scenes/world/regions/region_background.gd` | `RegionBackground`: ART-BIBLE 8'e göre 3 parallax katmanı (0,10 / 0,30 / 0,60; yükseklik 160/144/128; 512 px tekrar). Dikdörtgen siluetler, stil başına palet renkleri (yerleşim, kasaba gri, orman yeşil-kahve, askerî zeytin), uzak katman açık ton. Tek düğüm, yalnız bölgenin x aralığına ve ekrana kırpılarak çizilir; yalnız kamera kıpırdayınca yeniden çizilir. Doku yok. Gökyüzü (0,0) haritanın `Sky`'ı. |
| `scenes/world/regions/region_pickups.gd` | `RegionPickups`: bölgenin `Pickups` kapsayıcısı, açılışta içindeki kaynak noktalarının `amount`'unu `RegionData.resource_multiplier` ile çarpar. |
| `data/regions/region_data.gd`, `data/regions/{baslangic,kasaba,orman,askeri}.tres` | `RegionData`: `id`, `display_name`, `danger_level` (0-5), `resource_multiplier`, `featured_resources`, `unlock_hint`. `RegionData.for_id(id)` (önbellekli). |
| `scenes/world/regions/*.tscn` | Bölge içerikleri (aşağıda). |
| `scenes/world/test_map.tscn` | Bütün kaynak noktaları (20) ve hayatta kalanlar (4) genel `Pickups`/`Units` kapsayıcılarından çıkarıldı, bölge sahnelerinde yeniden kuruldu; genel `Pickups` boş kaldı (MIMARI'deki kapsayıcı korunuyor). Kullanılmayan ext_resource'lar silindi. `BuildSites`, `Systems`, `UI`'a dokunulmadı. |
| `scripts/core/event_bus.gd` | H bloğuna `cache_opened(cache: Node, loot: Dictionary)` eklendi (izin verilen tek ortak değişiklik). |
| `tests/test_dunya.gd` | Aşağıda. |
| `tests/test_kayit.gd` (F) | Kullanıcı isteğiyle yalnız düğüm yolları: `Pickups/WoodL1` → `Regions/Baslangic/Pickups/WoodL1`, `Units/SurvivorL1` → `Regions/Baslangic/Survivors/SurvivorL1`, `Units/SurvivorL2` → `Regions/Orman/Survivors/SurvivorL2`. |

### Bölge içerikleri (x dünya koordinatı)
| Bölge | Kaynak noktaları | Depolar | Hayatta kalanlar | Engel |
|---|---|---|---|---|
| Başlangıç [-1000, 1000) | B'nin 8 noktası aynı konum ve kimliklerle (6 odun, 2 metal: 36 odun + 6 metal) | Barınak sandığı (x=520): 4 odun, 3 yiyecek | `SurvivorL1` (-760), `SurvivorR1` (880) | - |
| Orman [-4000, -1000), çarpan 1,25 | 7 odun, 6 yiyecek, 1 metal; yerleşimden uzaklaştıkça miktar artar (2 → 5) | Avcı kulübesi (-3250): 8 odun, 8 yiyecek | `SurvivorL2` (-1480, eski kimliğiyle), `orman_isci_1` (-2900), `orman_isci_2` (-3650) | Enkaz x≈-1024 (`orman_enkaz`) |
| Kasaba [1000, 4000), çarpan 1,0 | B'nin 6 noktası (eski kimlikleriyle) + 3 yiyecek, 3 ilaç, 3 metal; uzakta daha çok | Market (2100), Eczane deposu (3000), Ev kileri (3750) | `SurvivorR2` (1620), `kasaba_isci_1`, `kasaba_isci_2`, **`kasaba_doktor`** (3550, `ROLE_DOCTOR`) | - |
| Askerî [4000, 6500), çarpan 1,5 | 4 mühimmat, 3 yakıt, 3 metal; uzakta daha çok | Silah deposu (5100), Yakıt tankı (6050) | `askeri_isci_1`, **`askeri_muhendis`** (5600, `ROLE_ENGINEER`), `askeri_isci_2` | Köprü x≈4024 (`askeri_kopru`) |

Tehlike seviyeleri (L için): Başlangıç 0, Kasaba 1, Orman 2, Askerî 3.

## Nasıl test edildi
- `tests/test_dunya.gd` (94 kontrol): oyuncu/birlik maskesinde katman 7 var, zombide yok; fizik gövdeleriyle engelin oyuncuyu durdurup zombiyi geçirmesi ve temizlenince oyuncunun geçmesi; yetersiz kaynakta ödeme/iş olmaması, prompt'ta eksik; maliyet ödemesi, CLEAR işi, hedefin yerleşim tarafındaki çalışma noktası olması, çift ödeme olmaması; iş bitince `is_unlocked`, `obstacle_cleared` bir kez; iptalde iade; `debug_auto_clear` (sahipliyken ilerlemez); engel kaydı (CLEARING+ilerleme, CLEARED → bölge açık, INTACT, tekrar yüklemede iş çoğalmaz); depo bir kez verir, bölge çarpanı, `cache_opened`, kayıt gidiş-dönüşü; her bölgenin verisi, arka planı, kaynak türleri, depoları; Kasaba'da doktor, Askerî'de mühendis, her keşif bölgesinde ≥2 işçi; Orman çarpanının uygulanması; test haritasında kayıt kimliklerinin ve `survivor_id`'lerin benzersizliği, Orman/Askerî kilitli, Başlangıç'ta iki duvar + enkaz için yeterli odun; genel `Pickups`/`Units`'te kaynak noktası ya da hayatta kalan olmaması, her birinin kendi bölgesinin sahnesinde olması.
- **Yürüme denemesi** (geçici betik, commit'lenmedi): test haritasında oyuncu sola yürüdü **x=-1000**'de durdu (enkaz); sağa yürüdü **x=4000**'de durdu (köprü). Köprüde etkileşim (hedef doğru seçildi), `debug_auto_clear` ile onarıldı, sağa yürüyünce **x=6492**'ye (harita sonu) ulaştı. Geri dönüp enkazı temizleyince sola **x=-3992**'ye ulaştı. (Deneme bayrak açıkken yapıldı; bayrak sonradan kullanıcı isteğiyle kapatıldı.)
- `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (tüm bölümler).

## Bilinen eksikler
- **`debug_auto_clear` haritada KAPALI** (kullanıcı isteği). D'nin işçileri yalnız `BUILD` aldığından, J `CLEAR` işini işçilere ekleyene kadar engeller oyunda temizlenemez: ödeme yapılır, iş panoda bekler. Hızlı deneme için bölge sahnelerinde `debug_auto_clear = true` yapılabilir (iş sahipliyken otomatik ilerleme durur, çift sayım olmaz).
- `debug_auto_clear` açılırsa engelin `_process`'inde çalışır; oyuncu engelden 1200 px'ten uzaklaşırsa bölge devre dışı kalır ve otomatik ilerleme durur.
- Depo kapasitesi doluysa depo/pickup fazlası kaybolur (`ResourceManager.add` kesiyor). Uyarı yok.
- Görseller yer tutucu (`Polygon2D`/`draw_rect`); toplanabilirlerde ART-BIBLE'daki 1 px kontur ve süzülme yok. Onarılan köprü ayrı görsel almıyor, yalnız kayboluyor.
- Ön plan parallax katmanı (isteğe bağlı, 1,30) eklenmedi.

## Karar, onay bekliyor
1. **Taşınan MVP içeriği eski kimliklerini korur:** B'nin 20 noktasından Başlangıç'taki 8'i ve Kasaba'daki 6'sı `pickup_id` olarak eski düğüm adını (ör. `WoodL1`) taşır; Orman'daki 6'sı yerine odun/yiyecek ağırlıklı yeni noktalar kuruldu (eski kayıttaki o 6 kimlik atlanır, zararsız), D'nin 4 hayatta kalanı `survivor_id` olarak eski adını taşır. Konumlar değişmedi (KARARLAR #10'daki x = -1480, -760, 880, 1620 geçerli).
2. **Betik konumu:** H'nin sahiplik listesinde `scripts/world/regions/` yok (`scripts/world/` koordinatörün). Bu yüzden `region_background.gd` ve `region_pickups.gd` `scenes/world/regions/` altında, `region_data.gd` `data/regions/` altında. İstenirse MIMARI'ye bir klasör eklenip taşınır.
3. Engel maliyetleri ve iş miktarları, bölge çarpanları, tehlike seviyeleri, depo içerikleri tahmin (GDD 21).
4. Engeller açtıkları kilitli bölgenin sahnesinde (Orman'ın sağ ucu, Askerî'nin sol ucu); bölgeyi bulunduğu yerin değil, `region_id`'nin açtığı bölgenin içeriği saydım.
5. Kurtarılan doktor/mühendis `UnitManager.rescue()` ile o rolde doğar; `UnitManager.ROLES` henüz yalnız işçi/asker içerdiğinden kayıttan yüklenince işçiye dönüşür (J'nin işi).

## Çekirdek değişiklik istekleri
- Yok (zorunlu değil). İsteğe bağlı: `SaveManager.LOAD_ORDER`'a `"obstacle:"` ve `"cache:"` (şu an sona düşüyorlar; `regions`'tan sonra yüklenmeleri yeterli, sorun yok).

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal:** `EventBus.cache_opened(cache: Node, loot: Dictionary)`. Engeller mevcut `obstacle_cleared` ve (RegionManager üzerinden) `region_unlocked` yayar.
- **Gruplar:** `obstacles` (RegionObstacle), `saveable` (RegionObstacle, SupplyCache). **Sınıflar:** `RegionObstacle`, `SupplyCache`, `RegionData`, `RegionBackground`, `RegionPickups`.
- **J:** engel işi `Job.Type.CLEAR`, `job.target` = engelin `WorkPoint` (Marker2D, engelin yerleşim tarafında 32-40 px; işçi gövdesi engele takılmadan erişir). `debug_auto_clear` haritada kapalı; işçiler `CLEAR` almadan engeller açılmaz.
- **L:** `RegionData.for_id(region.id).danger_level` (0-5); bölgelerin `Encounters` kapsayıcıları boş.
- **K:** `RegionData.display_name`, `featured_resources`, `unlock_hint`; engel prompt'ları "Temizle: Yoldaki enkaz (12 odun)" / "Onar: Yıkık köprü (20 odun, 10 metal)"; depo "Ara: <ad>".
- **F:** kimlikler `obstacle:<obstacle_id>` → `{state, work_done?}`, `cache:<cache_id>` → `{opened}`. Yeni pickup kimlikleri `pickup:<bölge>_<tür>_<n>` (taşınan MVP noktaları ve hayatta kalanlar eski kimliklerini korur). `load_save_data` tekrar çağrılabilir.
- **I:** Kasaba/Askerî/Orman yeni kaynakları (yiyecek, ilaç, mühimmat, yakıt) `ResourceManager.add` ile ekler; kapasite kesmesi geçerli.
