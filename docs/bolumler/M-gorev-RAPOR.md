# M. Görev ve Diyalog Sistemi: Rapor

**Dal:** `bolum/gorev` · **Durum:** görev tanımındaki 7 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ · **cihazda denenmedi**

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `scripts/quests/quest_data.gd` | `QuestData` (Resource): `id`, `title`, `description`, `is_main`, `chapter`, `prerequisite_flags`, `prerequisite_quests`, `auto_start`, sıralı `objectives`, ödüller (`reward_resources`, `reward_flags`, `set_chapter`, `start_quests`), `start_dialogue`, `complete_dialogue`, `fail_flag`. |
| `scripts/quests/quest_objective.gd` | `QuestObjective` (Resource): `type`, `description`, `target`, `amount`, `level`, `choice`, `choice_key`, `choice_values`, isteğe bağlı `dialogue`. 12 hedef türü (aşağıda). |
| `scripts/quests/quest_manager.gd`, `scenes/systems/quest_manager.tscn` | `QuestManager`: grup `quest_manager`, kayıt kimliği `quests`. `test_map` → `Systems/QuestManager`. |
| `scripts/world/documents/document_data.gd` | `DocumentData` (`id`, `title`, `text`, `region`). |
| `scripts/world/documents/document_pickup.gd`, `scenes/world/documents/document_pickup.tscn` | `DocumentPickup` (Interactable, "Oku: <başlık>"). Yer tutucu kâğıt görseli. |
| `data/quests/bolum1_ilk_siginak.tres` | Bölüm 1 "İlk Sığınak" (ana, bölüm 1, auto_start): 2 duvar → 1 kule → 1 gece. Ödül: `bolum1_tamam` bayrağı, `set_chapter 2`. Başlangıç/bitiş diyaloğu. |
| `data/quests/yan_kis_hazirligi.tres` | Yan görev "Kış Hazırlığı": depoda 40 yiyecek. Ön şart: Bölüm 1 tamam. Ödül: 3 ilaç. |
| `data/dialogues/bolum1_baslangic.tres`, `bolum1_bitis.tres` | Yer tutucu diyaloglar (metinleri Q yazacak). |
| `data/quests/documents/ornek_karantina_emri.tres` | Örnek belge verisi (haritaya konmadı; P/Q yerleştirir). |
| `tests/test_gorev.gd` | 10 test grubu, ~100 kontrol (aşağıda). |

### QuestManager API
Sözleşme (MIMARI): `start(id) -> bool`, `is_active(id)`, `is_completed(id)`, `active_quests() -> Array[StringName]`, `progress(id) -> Dictionary`.
Ek: `QuestManager.find(tree)`, `can_start(id)`, `is_failed(id)`, `fail(id)`, `completed_quests()`, `failed_quests()`, `current_objective(id) -> QuestObjective`, `get_quest(id) -> QuestData`, `all_quests()`, `register(quest)`, `begin()`, `has_begun()`.
Belgeler: `add_document(doc) -> bool`, `has_document(id)`, `documents() -> Array[DocumentData]` (bulunma sırasıyla), `document_ids()`, `get_document(id)`, `register_document(doc)`.

`progress(id)` dönüşü: `{"objective": sıra, "objective_count": n, "progress": p, "goal": g, "description": "etkin hedef metni"}`. Tamamlanmış görevde `objective == objective_count`; etkin/tamamlanmış değilse `{}`.

### İşleyiş
- **Veri yükleme:** `quest_dir` (`res://data/quests`) ve `document_dir` (`res://data/quests/documents`) klasörlerindeki her `.tres` yüklenir (dışa aktarılmış sürümdeki `.remap` eki de ele alınır). Q yeni görev eklemek için yalnızca dosya koyar.
- **Başlatma:** Sahne açılınca 5 kare bekler, `SaveManager` yükleme yapıyorsa bitmesini bekler, sonra `begin()`: yeni oyunda `StoryState.chapter == 0` ise bölüm 1'e alır ve şartı sağlanan `auto_start` görevleri başlatır. Kayıt yüklenince (`load_save_data`) başlamış sayılır; eski (görev verisi olmayan) kayıtta yüklemeden sonra yeni oyun gibi başlar.
- **auto_start şartı:** `prerequisite_flags` hepsi var, `prerequisite_quests` hepsi tamam, `fail_flag` konmamış; ana görevlerde ayrıca `StoryState.chapter >= chapter`. Bayrak konunca, bölüm değişince ve görev bitince yeniden denenir. Sıra: önce ana görevler, sonra kimlik.
- **start(id):** ön şartları arar (bölüm şartını aramaz). Ana görev kendi bölümünden ilerideyse `StoryState.set_chapter(chapter)`. `start_dialogue` → `dialogue_requested`, sonra `quest_started`, sonra ilk hedef.
- **Hedefler sırayla:** yalnızca etkin hedef izlenir. Hedef etkinleşince durumu hemen yoklanır (ör. kule zaten kuruluysa hedef anında geçer). Her değişimde `quest_progressed(id, progress, goal)` (etkin hedefin değerleri).
- **Bitiş:** `complete_dialogue` istenir → ödüller (kaynak, bayrak, bölüm) → `quest_completed` → `start_quests` → auto_start yeniden denenir.
- **Başarısızlık:** görev etkinken `fail_flag` konunca `quest_failed`; başarısız görev yeniden başlamaz.

### Hedef türleri
| type | Dinlediği | Alanlar | Not |
|---|---|---|---|
| `collect` | `resource_changed` | target = kaynak, amount | Durum: depodaki miktar (azalırsa ilerleme de azalır). |
| `rescue` | `survivor_rescued` | target = survivor_id **veya** boş + amount | Boşsa hedef etkinken yapılan kurtarmalar sayılır; doluysa `UnitManager.rescued_ids` okunur (öncesi de sayılır). |
| `build` | `building_completed/destroyed` | target = BuildingData.id, amount | Durum: `Building.count_of`. İlerleme geri gitmez. |
| `reach_region` | `region_entered` | target = bölge id | Durum: `RegionManager.current_region`. |
| `unlock_region` | `region_unlocked` | target = bölge id | Durum: `RegionManager.is_unlocked`. |
| `find_document` | `document_found` | target = belge id | Durum: arşiv. |
| `survive_nights` | `day_started` | amount | Hedef etkinken gelen her gün doğumu bir gece. |
| `flag` | `story_flag_set` | target = bayrak | Durum: `StoryState.has_flag`. |
| `kill` | `zombie_died` | target = `ZombieStats.id` (boş: hepsi), amount | Tür `zombie.stats.id`'den okunur. |
| `research` | `research_completed` | target = araştırma id | Ayrıca `research_manager` grubundaki düğümün `is_completed(id)` yöntemi varsa durum olarak okunur (N'ye öneri). |
| `upgrade` | `building_upgraded` | target = BuildingData.id, level | Durum: binaların `level` özelliği (yoksa 1 sayılır). |
| `dialogue_choice` | `dialogue_finished` | target = diyalog id (veya `dialogue`), choice (-1: herhangi), choice_key, choice_values | Seçim `StoryState.set_choice(choice_key, choice_values[seçim])` ile kaydedilir (beklenen seçenek olmasa da). `dialogue` verilirse hedef etkinleşince ve kayıt yüklenince istenir. |

### Kayıt (`quests`)
`{"active": [{"id", "objective", "progress"}], "completed": [...], "failed": [...], "documents": [...]}`. Verisi artık olmayan etkin görevler yüklemede atlanır. Yüklemede `quest_started` yeniden yayılmaz; bekleyen karar diyaloğu yeniden istenir; durum tabanlı hedefler yoklanır.
**Koordinatör:** `SaveManager.LOAD_ORDER`'a `"quests"` eklenmeli: `story`, `regions`, `unit_manager` ve `player`'dan **sonra** (en sona). Şu an listede olmadığı için zaten en sonda yükleniyor, yani eklenmese de doğru çalışır.

### Belgeler
`DocumentPickup` bölgenin `Pickups` kapsayıcısına konur, `document` alanına `DocumentData` verilir. Etkileşimde `QuestManager.add_document()` → arşiv + `document_found`; belge gizlenir. Kendisi kaydedilmez: açılışta ve `load_completed`'da arşive bakar (bulunmuşsa gizli kalır) ve belge verisini arşive tanıtır.

## Nasıl test edildi
- `tests/test_gorev.gd`: 12 hedef türünün hepsi (eşleşmeyen olayların sayılmaması dahil), sıralı hedefler, ön şart bayrak/görev, auto_start ve bölüm şartı, elle başlatma, ödüller (kaynak, kapasite taşması, bayrak, bölüm, `start_quests` ve sıra), başlangıç/bitiş/hedef diyaloğu isteği, seçim kaydı (herhangi seçenek / belirli seçenek), `fail_flag`, belge toplama ve yeni sahnede gizli kalma, JSON üzerinden kayıt/yükleme, `data/quests` örnek görevlerinin uçtan uca akışı (Bölüm 1 → bölüm 2 → yan görev → 40 yiyecek).
- Ana sahne ekransız çalıştırıldı: 20. karede `bolum1_ilk_siginak` etkin, `StoryState.chapter == 1`, ilk hedef "İki savunma duvarı kur 0/2".
- `tools/check.sh` ve `tools/test.sh` TEMİZ (ilk çalıştırmada bir kez geçici bir betik hatası görüldü, `.godot` silinip yeniden içe aktarmayla dahil sonraki tüm çalıştırmalar temiz; yeniden üretilemedi).
- **Cihazda denenmedi.**

## Kararlar (onay bekliyor)
1. **Hikâyenin başlaması:** Yeni oyunda `StoryState.chapter` 0 ise QuestManager onu 1 yapar (`first_chapter`). Ana görevler `chapter <= StoryState.chapter` iken kendiliğinden başlar; bölüm ödülü (`set_chapter`) sonraki bölümün görevlerini açar.
2. **Sıralı hedefler:** Yalnız etkin hedef izlenir. Olay tabanlı hedefler (`survive_nights`, `kill`, adet `rescue`) yalnızca etkinken gelen olayları sayar. Örnek: Bölüm 1'de oyuncu duvar/kuleyi ilk geceden sonra kurarsa "ilk geceyi geç" hedefi bir sonraki geceyle tamamlanır. Durum tabanlı hedefler (bina, depo, bayrak, bölge, belge, belirli kişi) önceden sağlanmışsa anında geçer.
3. **Kaynak ödülü taşması:** `ResourceManager.add` kapasiteyi aştırmaz; fazlası kaybolur (uyarı yok).
4. **Yanlış seçenek:** `dialogue_choice` belirli bir seçenek bekliyorsa ve oyuncu başkasını seçerse karar yine kaydedilir, hedef etkin kalır (dallanma iki ayrı görevle kurulur: her biri bir seçeneği bekler, ya da `choice = -1` ve sonraki görevlerde `StoryState.get_choice` bayrağı).
5. **Yan görev ön şartı:** "Kış Hazırlığı" Bölüm 1 bitince açılır (HIKAYE: ilk yan görevler Bölüm 2'de). Ödülü 3 ilaç (tahmin).
6. **Belge verisinin yeri:** `data/quests/documents/` (M'nin `data/quests/` sahipliği içinde).

## Bilinen eksikler
- Arayüz yokken diyalog hiç bitmez: `dialogue_choice` hedefleri R'nin diyalog kutusu gelene kadar ilerlemez (test sinyalle simüle eder). Diğer görevler diyalogdan bağımsız ilerler.
- QuestManager diyalog kuyruğu tutmaz: aynı anda birden çok `dialogue_requested` yayılabilir (ör. Bölüm 1 bitiş + yeni görev başlangıcı). **R kuyruğa almalı** ve sırayla göstermeli.
- `start_dialogue`/`complete_dialogue` kayıt yüklemesinde yeniden istenmez (yalnızca etkin hedefin `dialogue`'u istenir).
- Örnek belge haritaya yerleştirilmedi (P/Q).

## Çekirdek değişiklik istekleri
1. `GameState.stats.quests_completed` hiç artmıyor. Öneri (`game_state.gd` `_ready`): `EventBus.quest_completed.connect(func(_id: StringName) -> void: stats.quests_completed += 1)`.
2. `SaveManager.LOAD_ORDER` sonuna `"quests"` (yukarıda).
3. (İsteğe bağlı) `SaveManager` otomatik kaydı `quest_completed`'da da tetiklesin (görev ilerlemesi gün doğumu kaydını beklemesin).

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal yok.** EventBus M bloğundakiler kullanılıyor: `quest_started`, `quest_progressed(id, progress, goal)`, `quest_completed`, `quest_failed`, `document_found(id)`.
- **Grup:** `quest_manager` (`QuestManager.GROUP`). Sahne `scenes/systems/quest_manager.tscn`.
- **Bayrak:** `bolum1_tamam` (Bölüm 1 bitince).
- **Q:** Görev = `data/quests/<id>.tres` (QuestData + alt kaynak QuestObjective); diyalog = `data/dialogues/<id>.tres`; belge = `data/quests/documents/<id>.tres`. Karar 1/2: `dialogue_choice` hedefi, `choice_key = "choice_1"`, `choice_values = ["help", "force"]` (Karar 2: `["broadcast", "surrender"]`). Örnek görevler yer tutucudur, değiştirilebilir/silinebilir.
- **R:** Görev ekranı `active_quests()`, `completed_quests()`, `get_quest(id)` (başlık, açıklama, hedef metinleri), `progress(id)`; HUD satırı `quest_progressed`'i dinler. Belge arşivi `documents()`; okuyucu `document_found` ile açılabilir. Diyalog kutusu `dialogue_requested`'i kuyruğa almalı, bitince `dialogue_finished(id, seçim)` yaymalı.
- **N:** `research_completed(id)` ve `building_upgraded(building, level)` yayılınca hedefler ilerler. Araştırma düğümü `research_manager` grubunda ve `is_completed(id) -> bool` yöntemine sahipse daha önce biten araştırma da sayılır (öneri). Bina seviyesi `Building.level` özelliğinden okunur.
- **O:** `kill` hedefi `zombie.stats.id` okur (`walker`, `runner`, yeni türlerin id'leri: ör. `brute`, `spitter`).
- **P:** Belge noktaları için `scenes/world/documents/document_pickup.tscn`. Hayatta kalanlara anlamlı `survivor_id` verin (ör. `kemal`, `leyla`): `rescue` hedefi bununla eşleşir.
