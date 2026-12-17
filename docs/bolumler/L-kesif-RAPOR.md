# L. Keşif Tehlikeleri: Rapor

**Dal:** `bolum/kesif` (temel: `entegrasyon/asama5-a`) · **Durum:** görev tanımındaki 7 madde tamam · `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ · **Cihazda denenmedi.**

## Ne yapıldı
| Dosya | İçerik |
|---|---|
| `scripts/world/encounters/encounter_point.gd`, `scenes/world/encounters/encounter_point.tscn` | `EncounterPoint` (Node2D, `saveable`). Bölgenin `Encounters` kapsayıcısına konur. Zombiler noktanın alt düğümü olarak doğar (C'nin `zombie.tscn`'i, Walker/Runner `.tres`). Grup boyutu ve Runner sayısı `RegionData.danger_level`'a göre `EncounterConfig`'ten gelir. |
| `data/encounters/encounter_config.gd`, `encounters.tres` | `EncounterConfig`: tehlike 0-5 için grup boyutu `[0,2,3,4,5,6]`, Runner oranı `[0,0,.25,.35,.45,.5]`, yenilenme 3 gün, dolaşma yarıçapı 40, algı 110, bırakma 200, dönüş gecikmesi 4 sn, ödül `(2 + 1·tehlike) × bölge çarpanı`. Hepsi tahmin (GDD 21). |
| `scenes/world/regions/{kasaba,orman,askeri}.tscn` | Yalnız `Encounters` kapsayıcısına 3'er nokta (`kasaba_1..3`, `orman_1..3`, `askeri_1..3`). Başlangıç (tehlike 0) boş. |
| `scripts/ai/zombies/zombie.gd` (C'nin dosyası, istisna) | Geriye uyumlu küçük ekleme, aşağıda. |
| `tests/test_kesif.gd` | Aşağıda. |

Tehlike: Kasaba 1 (2 Walker), Orman 2 (3: 1 Runner), Askerî 3 (4: 1 Runner).

### Davranış
- Grup noktanın çevresinde rastgele dolaşır (yavaş, aralarda bekler). Oyuncu veya birlik (`player`, `units`) `aggro_range` içine girince saldırır; kovalarken noktadan `leash_range`'den fazla uzaklaşmaz. Hedefi kaybedince `return_delay` sn sonra noktaya döner.
- Yerleşime yürümez, binaları hedeflemez. Gün doğunca geri çekilmez (KARARLAR #1 yalnız gece dalgası için). Gece dalgasına (WaveManager) karışmaz: kendi zombilerini kendisi sayar; karşılaşma temizlenince `wave_cleared` yayılmaz.
- **Zombi eklemesi:** `Zombie.enable_roam(home_x, wander_radius, aggro, leash, return_delay)`, `roam_enabled` bayrağı, `_think_roam()`; `_think`/`_act`/`_on_day_started` başına küçük dallanma. Varsayılan kip (roam kapalı) birebir eski davranış; `test_zombi` geçiyor.
- Zombiler `zombies` grubunda **ve** ayrıca `encounter_zombies` grubunda (EncounterPoint.GROUP_ENCOUNTER_ZOMBIES).
- Bölge devre dışıyken (`Region.set_active(false)`) noktalar bölgenin alt ağacında olduğu için işlemez; zombiler silinmez, donar.

### Ödül ve yenilenme
- Son zombi ölünce nokta "temizlendi" olur, `cleared` sinyali yayılır, yanında (28 px) tek kullanımlık `ResourcePickup` çıkar (H'nin `<tür>_pickup.tscn` sahneleri). Tür: bölgenin `featured_resources` listesinden nokta kimliğine göre sabit seçim; miktar `EncounterConfig.reward_amount`.
- `day_started`'ta sayaç düşer; 0 olunca grup yeniden doğar, kalan ödül silinir (`respawned` sinyali).

### Kayıt
`encounter:<id>` → `{cleared, days_left, reward?: {type, amount}}`. Canlı zombi saklanmaz; yükleyince temizlenmemiş nokta yeniden dolar, temiz nokta temiz kalır ve toplanmamış ödül geri gelir. Ödül düğümü kendi başına kaydedilmez (`saveable`'dan çıkarılır). Yüklemenin gelmediği taze oyunda grup ilk karede (deferred) doğar.

## Nasıl test edildi
`tests/test_kesif.gd`: veri monotonluğu; her tehlike seviyesinde grup boyutu ve Runner sayısı; uzaktaki oyuncuya yönelmeme, menzile girince hasar, uzaklaşınca noktaya dönüş; gece dalgası sayımının ayrı kalması, gün doğunca çekilmeme, `wave_cleared`'ın yayılmaması; temizleme (bir kez), ödül türü/miktarı/toplanması, yenilenme günü; devre dışı bölgede donma ve açılınca devam; kayıt gidiş-dönüşü (JSON üzerinden); bölge sahnelerindeki noktaların kimlikleri ve konumları. `tools/check.sh` ve `tools/test.sh` TEMİZ. **Cihazda denenmedi.**

## Bilinen eksikler
- Zombi görseli yer tutucu (Walker/Runner aynı); karşılaşma noktası görünmez (işaretsiz).
- Karşılaşma zombileri `zombies` grubunda olduğundan, K'nin "canlı zombi" göstergesi `get_nodes_in_group("zombies")` kullanırsa bunları da sayar; gerekirse `encounter_zombies` grubunu çıkarsın.
- Gündüz bölge yalnız oyuncuya 1200 px yakınken işler; uzaktaki grup yenilenme sayacı yine de gün geçtikçe ilerler.
- Askerler yerleşimden uzaktaki grupları görmez; birlikler (Kasaba'ya giden işçi) saldırıya uğrayabilir.

## Çekirdek değişiklik istekleri
- `SaveManager.LOAD_ORDER`'a `"encounter:"` ekleyin (şu an sona düşüyor; `regions`'tan sonra yüklenmesi yeterli, kritik değil).
- `EventBus`'a L sinyali eklenmedi (nokta kendi `cleared`/`respawned` sinyallerini yayar).

## Diğer bölümlerin bilmesi gerekenler
- Yeni sınıflar: `EncounterPoint`, `EncounterConfig`. Yeni grup: `encounter_zombies`; `saveable` kimliği `encounter:<id>`.
- **C:** `zombie.gd`'e `roam_*` alanları ve `enable_roam()` eklendi (geriye uyumlu).
- **K:** karşılaşma sayısı için `get_tree().get_nodes_in_group("encounter_zombies")`.

## Kararlar, onay bekliyor
1. Karşılaşma zombileri gece de dolaşmaya devam eder (kaybolmaz, çekilmez).
2. Ödül tek kullanımlık ve tek kaynak türü; tür bölgenin öne çıkan kaynaklarından nokta kimliğine göre seçilir.
3. Tehlike 0 (Başlangıç) karşılaşma içermez; tüm denge değerleri tahmin.
