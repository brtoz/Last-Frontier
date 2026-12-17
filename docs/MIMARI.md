# Mimari ve Sözleşmeler

## Dünya
- Ana sahne: `scenes/world/test_map.tscn`. Zemin üst yüzeyi **y = 0**; her şey y = 0 üzerinde durur (yukarısı negatif y).
- Harita x = -2000 ile +2000 arası; yerleşim merkezi x = 0. Zombiler `ZombieSpawnLeft` (-1900) ve `ZombieSpawnRight` (+1900) noktalarından gelir.
- Kapsayıcı düğümler: `Player`, `Pickups`, `BuildSites`, `Buildings`, `Units`, `Enemies`, `Systems`, `UI` (CanvasLayer). `TempCamera`, A bölümü kendi kamerasını ekleyince silinir.

## Autoload'lar (çekirdek, koordinatörün)
| Ad | Görev |
|---|---|
| `EventBus` | Ortak sinyaller. Sistemler birbirini bulmak yerine buradan haberleşir. |
| `GameState` | İstatistikler, Game Over, `restart()`. |
| `ResourceManager` | `add(type, n)`, `can_afford(cost)`, `spend(cost) -> bool`, `get_amount(type)`. Maliyet: `{Const.RES_WOOD: 5}`. |
| `DayNightManager` | `day`, `is_night()`, `phase_progress()`, `clock_hours()`, `skip_phase()`, `time_scale`. |
| `JobBoard` | İş panosu: `post(job)`, `claim_nearest(worker, pos, types)`, `release(job)`. |

## Ortak sınıflar
- `Const`: kaynak türleri, grup adları, fizik katmanları (`Const.layer_bit(Const.LAYER_ENEMIES)`).
- `Balance`: ortak denge değerleri (gün/gece süresi, başlangıç kaynakları, oyuncu canı).
- `HealthComponent`: can taşıyan her düğümün **"HealthComponent" adlı** alt düğümü. `take_damage(n, source)`, `died` sinyali. Bulmak için `HealthComponent.of(node)`.
- `Interactable` (Area2D): etkileşim nesnelerinin temeli. Alt sınıf `_on_interact(actor)` ve `can_interact(actor)` yazar, `prompt` metni verir.
- `Job`: işçi işi. `add_work(n) -> bool`, `completed` sinyali.

## Gruplar
| Grup | Kim ekler |
|---|---|
| `player` | A |
| `build_sites`, `buildings` | B |
| `zombies` | C |
| `units`, `unit_manager` | D |
| `interactables` | `Interactable` otomatik |
| `saveable` | Kaydedilecek her şey (bkz. Kayıt sözleşmesi) |

## Fizik katmanları
1 world · 2 player · 3 units · 4 enemies · 5 buildings · 6 interactables

## Hasar ve hedefleme
- Hasar her zaman `HealthComponent.of(hedef).take_damage(miktar, saldıran)` ile verilir.
- Zombiler `player`, `units`, `buildings` gruplarını hedefler. Askerler `zombies` grubunu hedefler.
- Ölen nesne kendi sinyalini EventBus'a yollar (`zombie_died`, `unit_died`, `building_destroyed`, `player_died`) ve kendini siler. Oyuncu silinmez; `player_died` → `GameState` Game Over yayar.

## İnşa ve işçi akışı
1. Oyuncu bir inşa noktasında etkileşir (B, `Interactable`).
2. B kaynağı `ResourceManager.spend()` ile harcar, `Job.new(Job.Type.BUILD, site, iş_miktarı)` oluşturup `JobBoard.post()` eder, `construction_started` yayar.
3. D'nin işçileri `JobBoard.claim_nearest()` ile işi alır, hedefe yürür, her kare `job.add_work(delta * hız)` çağırır.
4. `job.completed` → B binayı oluşturur, `building_completed` yayar.
- D gelmeden test için B, hata ayıklama amaçlı "otomatik işçi" bayrağı (`@export var debug_auto_build`) kullanabilir.

## Birlik yönetimi sözleşmesi (D yazar, E kullanır)
`UnitManager` düğümü (`Systems/UnitManager`, `unit_manager` grubunda). E onu `get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)` ile bulur; yoksa (null) yönetim ekranı birlik bölümünü gizler.
```gdscript
func get_counts() -> Dictionary                 # {Const.ROLE_WORKER: 2, Const.ROLE_SOLDIER: 1}
func get_units(role: StringName = &"") -> Array # boş rol: hepsi
func change_role(from_role: StringName, to_role: StringName) -> bool  # bir birliği dönüştürür; olmadıysa false
func can_change_role(from_role: StringName, to_role: StringName) -> bool
```
Sinyaller (`EventBus`): `unit_spawned`, `unit_died`, `unit_role_changed(unit, role)`, `population_changed(counts)`, `survivor_rescued(unit)`.
Roller: `Const.ROLE_WORKER`, `Const.ROLE_SOLDIER` (doktor ve mühendis MVP sonrası).

## Kayıt sözleşmesi (F için)
Kaydedilecek her düğüm `saveable` grubunda olur ve şunları yazar:
```gdscript
func get_save_id() -> String          # benzersiz, sabit kimlik
func get_save_data() -> Dictionary    # yalnızca JSON'a uygun tipler
func load_save_data(data: Dictionary) -> void
```
Çalışma anında oluşan nesneler (binalar, birlikler) için kimlik, kendi yöneticisinin verisinde tutulur; F ayrıntıyı birlikte belirler.

## Sahiplik (kim hangi klasöre yazar)
| Bölüm | Klasörler |
|---|---|
| Koordinatör | `scripts/core/`, `scripts/components/`, `scripts/economy/resource_manager.gd`, `scripts/world/`, `project.godot`, `tools/`, `docs/` (rapor dosyaları hariç) |
| A. Oyuncu | `scripts/player/`, `scenes/player/`, `scenes/ui/touch_controls/`, `scripts/ui/touch_controls/`, `assets/characters/` |
| B. İnşa | `scripts/economy/` (resource_manager hariç), `scripts/buildings/`, `scenes/buildings/`, `scenes/world/pickups/`, `data/buildings/`, `assets/buildings/`, `assets/environment/` |
| C. Zombi | `scripts/ai/zombies/`, `scripts/combat/`, `scenes/enemies/`, `scenes/systems/wave_manager*`, `data/zombies/`, `assets/zombies/` |
| D. Birlik | `scripts/ai/units/`, `scenes/units/`, `scenes/systems/unit_manager*`, `data/units/`, `assets/units/` |
| E. Arayüz | `scripts/ui/` (touch_controls hariç), `scenes/ui/` (touch_controls hariç), `assets/ui/` |
| F. Kayıt | `scripts/save/`, `scenes/systems/save*` |
| G. Sanat | `docs/ART-BIBLE.md`, `docs/pixelbolt/`, `assets/palette/` |
Her bölüm ayrıca `tests/test_<bolum>.gd` ve `docs/bolumler/<bolum>-RAPOR.md` yazar.
