# B. Ekonomi ve İnşa: Rapor

**Dal:** `bolum/insa` · **Durum:** görev tanımındaki 8 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ · **cihazda denenmedi**

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `scripts/buildings/building_data.gd` | `BuildingData` (Resource): `id`, `display_name`, `cost`, `work_required`, `max_health`, `scene`. `format_cost()`, `missing_resources()`. |
| `data/buildings/wall.tres` | Savunma Duvarı: 6 odun, 8 iş, 300 can (tahmin, GDD 21) |
| `data/buildings/watchtower.tres` | Gözetleme Kulesi: 8 odun + 2 metal, 12 iş, 200 can (tahmin) |
| `scripts/buildings/building.gd` | `Building` (StaticBody2D): `buildings` grubu, `HealthComponent`; ölünce `EventBus.building_destroyed` + yerel `destroyed` sinyali, `queue_free()`. |
| `scripts/buildings/watchtower.gd` | `Watchtower` (Building): `DefendPoint` Marker2D, `get_defend_position()`, `Watchtower.all(get_tree())` kule listesi, `watchtowers` grubu. |
| `scripts/buildings/build_site.gd` | `BuildSite` (Interactable): durumlar `EMPTY / BUILDING / BUILT`, ödeme, `Job` ilanı, ilerleme çubuğu, bina oluşturma, yıkımda boşalma, kayıt. |
| `scripts/economy/resource_pickup.gd` | `ResourcePickup` (Interactable): `resource_type` (wood/metal), `amount`, `uses`. Tükenince gizlenir, etkileşime kapanır. |
| `scenes/buildings/{build_site,wall,watchtower}.tscn` | Yer tutucu görseller (ColorRect/Polygon2D). |
| `scenes/world/pickups/{wood,metal}_pickup.tscn` | Odun yığını, hurda metal. |
| `scenes/world/test_map.tscn` | `BuildSites`: `WallLeft` (x=-350), `Tower` (x=-120), `WallRight` (x=+350), üçünde de `debug_auto_build = true`. `Pickups`: 20 kaynak. Merkezden uzaklaştıkça sıklık ve miktar artıyor: |x|<400'de 2, 400-1000'de 6, 1000-1900'da 12 kaynak. Metal yalnızca x=800'den ötede var; uzaktakilerde `amount` daha yüksek. |

### İnşa akışı (MIMARI'ye uygun)
1. Oyuncu `interact(actor)` çağırır. Prompt (`get_prompt()`): `"İnşa et: Savunma Duvarı (6 odun)"`, kaynak yetmezse `"Savunma Duvarı: 3 odun eksik"`.
2. Kaynak yetersizse `can_interact` yine **true** olur, ama `_on_interact` hiçbir şey yapmaz (`spend()` false döner).
3. Ödeme başarılı olursa `Job.new(Job.Type.BUILD, site, work_required)` → `JobBoard.post()` → `EventBus.construction_started(site)`. Noktanın üstünde yeşil ilerleme çubuğu çıkar.
4. `job.completed` → bina sahnesi `Buildings` kapsayıcısına eklenir (yoksa noktanın ebeveynine), konumu noktanınkiyle aynıdır → `EventBus.building_completed(building)`.
5. Bina canı sıfırlanınca `building_destroyed` yayılır, bina silinir, nokta `EMPTY` olur ve yeniden inşa edilebilir.

## Nasıl test edildi
- `tests/test_insa.gd` (46 kontrol): yetersiz kaynak (prompt, ödeme yok, iş yok, sinyal yok), maliyet ödeme, çift etkileşimde ikinci ödeme alınmaması, iş ilanı, iş bitince bina oluşması (grup, can, katman 5, konum), yıkım (sinyal, noktanın boşalması, yeniden kullanılabilirlik, düğümün silinmesi), JSON gidiş-dönüşüyle kayıt/yükleme (BUILT+can, BUILDING+ilerleme, EMPTY), `debug_auto_build`, iş iptalinde iade, kule `DefendPoint` ve `Watchtower.all()`, kaynak toplama ve tükenme.
- `tools/check.sh` ve `tools/test.sh`: TEMİZ. (`tools/test.sh` çıkışındaki "ObjectDB instances leaked / resources still in use" satırları benim testim olmadan da çıkıyor; `test_core.gd` kaynaklı, çıkış kodu 0.)
- Ayrıca ekransız bir deneme betiğiyle gerçek `test_map.tscn` üzerinde denendi (repoya eklenmedi). Üç noktada da inşaat başlatıldı, otomatik inşa ile üç bina da tamamlandı ve kayıt verileri doğru çıktı. Katman 5'i maskeleyen bir `CharacterBody2D` sol duvarda x≈-363'te durdu.

## Kararlar (onay bekliyor)
1. **Kule zombileri fiziksel olarak durdurmaz.** Kulenin `collision_layer = 0`, yalnızca duvar 5. katmanda. Kingdom tarzında kuleler yolu kesmez. Kule yine `buildings` grubunda ve `HealthComponent` taşıyor, yani zombiler grup üzerinden hedefleyip vurabilir. C, hedef bulmak için fizik sorgusu (5. katman) kullanıyorsa bu değişmeli.
2. **`DefendPoint` kulenin dibinde (yerel 0,0; y=0 zemin).** Kara birlikleri için güvenli seçim bu. D askerleri platforma (y≈-80) çıkarmak isterse noktayı taşıyabilirim.
3. **İş iptalinde (`JobBoard.cancel`) maliyet tamamen iade edilir** ve nokta boşalır. GDD bunu söylemiyor.
4. **Toplanabilir kaynaklar `uses` kez toplanır** (odun: 3×2, metal: 3×1; uzaktakiler daha fazla). Tükenince silinmez, gizlenip etkileşime kapanır; böylece kayıt, tükenmiş durumu tutabiliyor.
5. **Maliyet ve can değerleri** tahmin (başlangıçta 10 odun var: tek duvar hemen kurulabiliyor, kule için toplamak gerekiyor).
6. **Görev planı (`PLAN.md`) "Depo + Kule/Duvar" diyor, görev tanımı "Duvar + Kule".** Görev tanımına uydum. Depo yapılmadı.
7. İnşaat sürerken ve bina tamamken nokta `can_interact = false` olur ve `monitorable` kapatılır; yalnızca boş nokta oyuncunun etkileşim alanında görünür.

## Bilinen eksikler
- **`debug_auto_build` test haritasında üç noktada da AÇIK.** D (işçiler) gelince kapatılmalı. Açıkken iş yalnızca **sahipsizse** ilerler; bir işçi işi alınca otomatik ilerleme durur, yani D ile birlikte de çift sayım olmaz.
- Bina can çubuğu yok (bu E'nin HUD'u ya da sonraki iş).
- Onarım (`Job.Type.REPAIR`) ve bina geliştirme yok (kapsam dışı).
- Yer tutucu görseller.

## Çekirdek değişiklik istekleri
Yok. (Küçük öneri: `Const` içine `GROUP_WATCHTOWERS` eklenebilir. Şimdilik `Watchtower.GROUP` = `&"watchtowers"`.)

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal yok.** Yalnızca var olan `construction_started`, `building_completed`, `building_destroyed` kullanılıyor.
- **Sınıflar:** `BuildSite`, `Building`, `Watchtower`, `BuildingData`, `ResourcePickup`.
- **Gruplar:** `build_sites` (BuildSite), `buildings` (Building), yeni `watchtowers` (Watchtower), `saveable` (BuildSite, ResourcePickup), `interactables` (otomatik).
- **A (oyuncu):** etkileşim metni için `prompt` alanı yerine `get_prompt()` çağırın; metin dinamik. Etkileşim `interact(player)`.
- **C (zombi):** duvar `StaticBody2D`, katman 5, maske 0. Hasar: `HealthComponent.of(bina).take_damage(n, zombi)`. Kule yolu kesmez (Karar 1).
- **D (birlik):** inşa işleri `Job.Type.BUILD`, `job.target` = `BuildSite` (Node2D, y=0). Kuleler `Watchtower.all(get_tree())`, konum `tower.get_defend_position()`. D gelince test haritasında `debug_auto_build` kapatılmalı.
- **E (arayüz):** `BuildSite.state`, `site.job.ratio()`, `site.building_data.display_name/cost`; `BuildingData.format_cost(cost)` metin üretir.
- **F (kayıt):** `BuildSite` kimliği `"build_site:<düğüm adı>"`, veri `{state, work_done?}` ya da `{state, health?}`. Binalar `saveable` değil; noktası yükleyince yeniden oluşturur (kaynak harcamadan). `ResourcePickup` kimliği `"pickup:<düğüm adı>"`, veri `{remaining}`. `load_save_data` önceki iş/binayı temizler, birden çok kez çağrılabilir.
