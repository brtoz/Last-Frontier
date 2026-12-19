# A1. Moral ve Sağlık: Rapor

**Dal:** `bolum/moral-saglik` · **Durum:** görev tanımındaki 6 madde tamam · `tools/test.sh` TOPLAM TEMİZ (art arda 4 koşu) · `tools/check.sh` TEMİZ (aralıklı menü müziği sızıntısı dışında, aşağıya bakın) · **cihazda denenmedi**

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `scripts/ai/units/morale_events.gd` (yeni) | `MoraleEvents` düğümü. Altı moral olayını `Settlement.add_morale(delta, reason)`'a bağlar. `saveable`, kayıt kimliği `morale_events`. |
| `scripts/ai/units/morale_events_config.gd`, `data/units/morale_events.tres` (yeni) | Olay miktarları (−8, −5, +4, +3, +2, −1) ve Türkçe gerekçe metinleri. |
| `scripts/ai/units/infection_config.gd`, `data/units/infection.tres` (yeni) | Enfeksiyon değerleri: olasılıklar, gün sayıları, tedavi süresi, ilaç, Hastane çarpanı, renk. |
| `scripts/ai/units/unit.gd` | Enfeksiyon, `RESTING` / `FOLLOWING` / `REPAIRING`, eşlik, `soldier_range`, tedavide enfeksiyon. |
| `scripts/ai/units/unit_manager.gd` | Enfeksiyon zarı ve tohumu, gün doğumunda enfeksiyonun ilerlemesi ve dinlenme, `set_escort` / `escorts`, `get_infected`, `has_hospital`, kayıt alanları. |
| `scripts/ai/units/unit_stats.gd`, `unit_setup.gd` | Dinlenme süreleri, eşlik mesafeleri, `max_escorts`. Varsayılanlar `.gd` dosyasında. |
| `scenes/systems/unit_manager.tscn` | `UnitManager/MoraleEvents` alt düğümü ve `infection_config`. `test_map`'e dokunulmadı. |
| `scripts/core/event_bus.gd` | Yalnız A1 bloğuna `unit_infection_warning(unit, days_left)` eklendi. |
| `tests/test_moral_saglik.gd` (yeni) | 8 test grubu (aşağıda). |

### 1. Moral olayları
- Bağlantının tamamı tek bir düğümde (`UnitManager/MoraleEvents`):
  - `unit_died` −8.
  - `food_distributed` ile `hungry > 0` −5 (günde bir kez).
  - Kayıpsız gece +4: gün doğumunda, `night_started`'tan sonra hiç `unit_died` gelmediyse.
  - `survivor_rescued` +3.
  - `quest_completed` +2.
  - `weather_changed(rain)` −1 (günde bir kez).
- Günde bir kez sayılan olaylar gün numarasıyla korunur. `SaveManager.is_loading()` sırasında yayılan sinyaller sayılmaz (yükleme `day_started` ve `weather_changed` yayıyor).
- Gerekçeler: "Bir hayatta kalan öldü", "Yiyecek yetmedi", "Kayıpsız bir gece", "Bir hayatta kalan kurtarıldı", "Bir görev tamamlandı", "Yağmurlu gün". `Settlement.recent`'e Türkçe kaynak metin olarak girer; arayüz `tr()` ile basar.

### 2. Moral etkileri: okunan anahtarlar
| Anahtar | Nerede okunuyor | Durum |
|---|---|---|
| `build_speed` | `Unit._job_speed_mult` (BUILD işi) | Önceden vardı, doğrulandı |
| `repair_speed` | `Unit._job_speed_mult` (REPAIR işi) | Önceden vardı, doğrulandı |
| `production_speed` | Bina tarafı: `ProductionBuilding`, `Hospital`. İşçi PRODUCE işine ×1 iş verir, bina üretimi çarpar. | Önceden vardı, doğrulandı |
| `soldier_damage` | `Unit._configure_attack`; `tech_modifier_changed` ile güncellenir | Önceden vardı, doğrulandı |
| `soldier_range` | `Unit.ranged_range()`: temel menzil × kule × `soldier_range` | **Eklendi** (madde 5) |

- **İşçi iş hızı:** inşada `build_speed`, onarımda `repair_speed`, üretimde (binada) `production_speed` anahtarıyla okunur.
- `CLEAR` (bölge engeli) ve `RESEARCH` işlerinin anahtarı yok; bu yüzden moral ve yağmur bu işleri etkilemez. Bkz. onay bekleyen karar 6.

### 3. Enfeksiyon (KARARLAR 57)
- **Bulaşma:** zombi kodunda değişiklik gerekmedi. Birlik, `HealthComponent.damaged(amount, source)` sinyalini dinler.
  - `source` bir `Zombie` ve `stats.ranged` ise Spitter isabetidir: her isabette `0.35 × TechManager.modifier("spitter_infection")`.
  - Menzilli değilse yakın saldırıdır: yalnız birliği yaralı eşiğinin altına indiren darbede 0.25 (`melee_roll_on_injury_only`).
  - Zombisiz hasarda zar atılmaz.
- **Zar:** `UnitManager.roll_infection(chance)` kendi `RandomNumberGenerator`'ını kullanır. Testte `seed_infection(seed)` ile deterministik çalışır.
- **Enfekte birlik:** işini ve hastasını bırakır, saldırmaz (`attack.enabled = false`), savunma dağılımına girmez. `State.INJURED` durumunda yaralı gibi bakım noktasına (Hastane yatağı, yoksa merkez) çekilir ve yeşilimsi görünür (`infected_tint`).
- **Tedavi:** mevcut doktor yolu kullanılır. `claim_patient` artık yaralı ya da enfekte birlikleri verir.
  - İlk tedavide `medicine_per_cure × medicine_per_treatment` ilaç harcanır.
  - Süre `cure_time` (8 sn) × `heal_rate`. Hastane varsa ×2, aç doktorda ×0,5.
  - Bitince `EventBus.unit_cured` yayılır.
  - İlaç yoksa yalnız enfekte (yaralı olmayan) birlik iyileşmez. Doktor onu üstlenmez, ilaç gelince alır; böylece doktor diğer yaralılara bakmaya devam eder.
  - Hem yaralı hem enfekte birlikte iki ayrı ilaç harcanır: biri enfeksiyon, biri yara için.
- **Ölüm:** `UnitManager` her gün doğumunda enfekte birliklerin `infected_days` sayacını artırır.
  - 2. gün doğumunda `EventBus.unit_infection_warning(unit, 1)` yayılır.
  - 3. gün doğumunda birlik ölür (normal `unit_died`).
  - Aynı gün için tekrar yayılan `day_started` (yükleme, açılış) sayılmaz.
- **Sinyaller:** `unit_infected`, `unit_cured`, `unit_infection_warning` (yeni). Yüklemede hiçbiri yayılmaz.

### 4. Birlik durumları
`Unit.State`'e sona eklendi: `RESTING`, `FOLLOWING`, `REPAIRING`. Mevcut sayısal değerler değişmedi (`CharacterAnimator` bunlara bakıyor).
- **RESTING:**
  - Gece menzilinde zombiye ateş eden asker (`fought_tonight`) gün doğumunda `rest_after_night` (15 evre sn) dinlenir.
  - İyileşen yaralı `rest_after_heal` (10 evre sn) dinlenir.
  - Dinlenen birlik iş almaz, devriye ve eşlik yapmaz, evine yürür. Asker yine de menzilindeki zombiye ateş eder. Gece gelirse dinlenme biter.
- **REPAIRING:** onarım işinde çalışırken `WORKING` yerine bu durum kullanılır.
- **FOLLOWING:**
  - Eşlik ayarı açık asker, gündüz oyuncu duvar dışındayken (`outside_radius`) oyuncunun `escort_distance` (40 px) gerisinde, yerleşim tarafında durur. İkinci eşlikçi 18 px daha geride durur.
  - Menzildeki zombiye ateş eder.
  - Gece, oyuncu içerideyken ya da dönüş payı dolunca (`_too_late_outside`, mevcut kural; hem askerin hem oyuncunun konumuyla bakılır) eşliği bırakır.
- **API:**
  - `UnitManager.set_escort(unit, on) -> bool`: yalnız asker için. En çok `UnitSetup.max_escorts` (2) asker; sınır doluysa false döner.
  - `UnitManager.escorts() -> Array`: katılım sırasıyla.
  - Varsayılan kapalı. Rolü değişen askerin eşliği kapanır. Eşlik ayarı kayda girer.

### 5. `soldier_range`
- `Unit.ranged_range()`, `_configure_attack` ve her karede `_think_soldier` içinde okunur. `soldier_range` değişince saldırı yeniden kurulur.
- Gece algı menzili en az saldırı menzili kadardır.

### Kayıt
- `unit_manager` birlik kaydına eklenen alanlar: `infected`, `infected_days`, `cure_medicated`, `cure_progress`, `escort`. Eski kayıtta bunlar yoksa birlik enfekte değil ve eşlik kapalı başlar. Elle düzenlenmiş kayıtta eşlik sınırı korunur.
- Yeni kayıt kimliği `morale_events`. `LOAD_ORDER`'da yok, sona yüklenir. Eski kayıtta yoksa varsayılanlar kullanılır.

## Nasıl test edildi
- `tests/test_moral_saglik.gd`:
  1. Moral olayları: veri dosyası ve KARARLAR 56 değerleri, her olayın miktarı, günde bir sayım, kayıpsız / kayıplı gece, gerekçe metni, `MoraleEvents` kayıt gidiş-dönüşü.
  2. Kademe çarpanları: araştırma × moral × yağmur birlikte (`build_speed` 1,2 × 0,85 × 0,85); düşük / yüksek moralde asker hasarı (×0,9 / ×1,05); işçi inşa ve onarım hızı; `production_speed`; `soldier_range` (anlık ve her karede); sisli gecede menzil ×0,75.
  3. Enfeksiyon zarı: aynı tohum aynı dizi; Spitter ×1 ve ×0,5 (Gaz Maskesi) sonuçları başvuru RNG'siyle birebir; `spitter_infection` 0 iken bulaşmama; yakın saldırıda yalnız yaralayan darbe; zombisiz hasarda zar atılmaması.
  4. Enfekte işçinin iş almaması ve merkeze çekilmesi; enfekte askerin saldırmaması ve savunmaya girmemesi; ilaçsız tedavi olmaması; ilaçla iki birliğin iyileşmesi (tedavi başına 1 ilaç, `unit_cured`); Hastane çarpanı; aynı enfeksiyona ilacın bir kez harcanması; `medicine_per_treatment` ×2.
  5. 1. ve 2. gün doğumu; tekrar yayılan gün doğumunun sayılmaması; 2. günde tek uyarı; 3. günde ölüm; tedavi edilenin ölmemesi.
  6. Kayıt: enfeksiyon ve eşliğin geri gelmesi, yüklemede sinyal yayılmaması, 1.0.0 kaydının varsayılanlarla açılması, eşlik sınırı.
  7. REPAIRING (inşada WORKING kalır), gece savaşan askerin RESTING'e geçmesi ve göreve dönmesi, savaşmayanın dinlenmemesi, iyileşen yaralının RESTING'e geçmesi, FOLLOWING (oyuncu içerideyken yok, dışarıda izler ve gerisinde durur, zombiye ateş eder, dönüş payında ve gece bırakır).
  8. Eşlik sınırı: en çok 2 asker, işçinin eşlik edememesi, sıraların yenilenmesi, işçiye dönen askerin eşliğinin kapanması.
- `tools/test.sh` 4 kez art arda TOPLAM TEMİZ. Bütün testler bu sayıya dahil; `test_dil_*` de temiz. Rastgele enfeksiyon diğer birlik testlerini aralıklı bozmadı.
- `tools/check.sh`: on koşudan bazılarında `ERROR: 2 resources still in use at exit` görüldü. `--verbose` ile kaynağı bulundu: `res://assets/audio/music/music_menu.ogg` (`AudioStreamOggVorbis` ve `OggPacketSequence`).
  - Menü müziği çıkışta hâlâ çalıyor. Birlik koduyla ilgisi yok; ana sahne menü ve birlik betikleri yüklenmiyor.
  - Aşama 8-B entegrasyon raporu bunu "bilinen, zararsız" diye kaydetmiş. Kalan koşular TEMİZ.
  - Değişikliklerimden önceki 4 koşu temizdi; zamanlama farkıyla daha sık çıkıyor olabilir. Bkz. çekirdek istek 2.
- **Bot** (`override.cfg` + `sim_story.gd` ve geçici bir günlük autoload'u; ikisi de silindi, commit'lenmedi; kayıt silinerek):
  - Varsayılan yol (yardım + yayın): 8. gün "Yeni Şafak", 19 kayıp. Kayıpların hepsi hazırlıksız erken final gecesinde (1.0.0 referansı: 9. gün, 15 kayıp).
    - 8. günde 14 enfeksiyon oldu, 9'u aynı gün iyileşti.
    - Enfeksiyondan ölüm olmadı (final aynı gece geldi).
    - Kayıplarla moral 2'ye (düşük) indi. Düşük moral hasarı ×0,9 yapınca final gecesi zorlaşıyor; B3 izlemeli.
  - Zorla + teslim: 9. gün "Kapalı Kapılar", 0 kayıp. 3 enfeksiyonun 3'ü de iyileşti; moral 100.
  - İki koşuda da betik hatası yok.
- **Cihazda denenmedi.**

## Bilinen eksikler
- Enfeksiyon uyarısı için HUD bildirimi yok. Genel bir bildirim yolu bulunmuyor: `Hud.notify()` var ama yalnız HUD'un kendi dinlediği sinyallerle çağrılıyor. Sinyal hazır (`unit_infection_warning`); bildirimi B1 bağlamalı. Ölüm, mevcut "%s öldü" bildirimiyle görünüyor.
- Yeni durumların animasyon eşlemesi yok (`scripts/visual/character_animator.gd`, S'nin klasörü). `REPAIRING` "work" yerine yürüme/bekleme animasyonu gösterir. Önerilen eşleme: REPAIRING → work, RESTING → idle, FOLLOWING → walk / defend.
- `MoraleEvents` gece içindeki ölüm sayısını kaydeder. Ancak bu düğümün eklenmesinden önce alınmış eski bir gece kaydında ilk sabah kayıpsız gece bonusu verilmez.
- Yönetim ekranındaki "Eşlik" düğmesi, enfekte listesi ve kalan gün gösterimi B1'in işi; API'ler hazır.

## Çekirdek değişiklik istekleri
1. **Yok (zorunlu).** Çekirdek dosyaya yalnız izin verilen ekleme yapıldı: `EventBus` A1 bloğuna `unit_infection_warning`. MIMARI'deki EventBus Aşama 9 satırına eklenmesi önerilir.
2. **İsteğe bağlı:** `check.sh` çıkışındaki aralıklı menü müziği sızıntısı (`music_menu.ogg`) için çıkışta müziğin durdurulması (U/W) ya da `check.sh` içinde bu satırın yok sayılması.
3. **Not (Weather):** kuledeki asker sisli gecede iki kez kısalabilir: `soldier_range` ×0,75 ve kule çarpanı (`tower_range` ×0,75, `range_mult_at` içinde `max(1.0, …)` ile sınırlı). Koordinatör sis anahtarlarını (`fog_night_modifiers`) bilerek böyle mi kurdu, B3'te bakılmalı.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal:** `EventBus.unit_infection_warning(unit: Node, days_left: int)`. Kullanılan sinyaller: `unit_infected(unit)`, `unit_cured(unit)` (birlik yayar).
- **B1 (arayüz):**
  - `UnitManager.get_infected() -> Array`, `unit.infected`, `unit.infection_days_left() -> int`.
  - `UnitManager.set_escort(unit, on) -> bool`, `UnitManager.escorts() -> Array`, `unit.escort`, `UnitSetup.max_escorts`.
  - Moral olayları `Settlement.recent`'te (`reason` Türkçe, `tr()` ile basılır).
  - `get_counts()` değişmedi; enfekteler kendi rollerinde sayılır.
- **A4:** Gaz Maskesi `spitter_infection` (×0,5), Dürbün ve Sis `soldier_range` anahtarıyla zaten çalışır. Sahra Çantası `heal_rate` kullanırsa enfeksiyon tedavisini de hızlandırır.
- **A2:** Hastane bulma mevcut yolla yapılıyor (`hospitals` grubu ya da `hospital` kimliği). `UnitManager.has_hospital()` tedaviyi ×2 hızlandırır.
- **S (görsel):** yeni `Unit.State` değerleri 8, 9, 10 (RESTING, FOLLOWING, REPAIRING). Enfekte birlik `INJURED` (7) kullanır.
- **Sınıflar:** `MoraleEvents`, `MoraleEventsConfig`, `InfectionConfig`. **Gruplar:** `MoraleEvents` `saveable` grubunda (kimlik `morale_events`). **Sahneler:** yeni sahne yok; `unit_manager.tscn` iki alt düğüm taşıyor (`RepairManager`, `MoraleEvents`).
- **Çeviri (B1, öneri):**
  - "Bir hayatta kalan öldü" → "A survivor died"
  - "Yiyecek yetmedi" → "Not enough food"
  - "Kayıpsız bir gece" → "A night without losses"
  - "Bir hayatta kalan kurtarıldı" → "A survivor was rescued"
  - "Bir görev tamamlandı" → "A quest was completed"
  - "Yağmurlu gün" → "Rainy day"
  - Uyarı bildirimi için önerilen kalıp: "%s enfekte: yarın ölebilir" → "%s is infected: may die tomorrow"

## Onay bekleyen kararlar
1. **Yakın saldırı zarı yalnız yaralayan darbede.** KARARLAR 57'deki "yaralanan birlik" ifadesi birliğin yaralı eşiğine (%35 can) inmesi olarak yorumlandı. Her darbede zar atılsaydı birkaç darbede neredeyse kesin bulaşırdı. Her darbede atılması isteniyorsa `InfectionConfig.melee_roll_on_injury_only = false` yapılır. Spitter'da zar her isabette atılır.
2. **Tedavi süresi 8 sn ve Hastane ×2.** Sahra Çantası gibi `heal_rate` etkileri enfeksiyon tedavisini de hızlandırır.
3. **İlaçsız enfeksiyon iyileşmez,** yaralanmadaki gibi yavaş iyileşme yok. Doktor ilaç gelene kadar yalnız enfekte hastayı üstlenmez.
4. **Yaralı ve enfekte birlikte iki ilaç** harcanır: biri yara, biri enfeksiyon için.
5. **Ölüm sayımı:** enfekte olunan günden sonraki 3. gün doğumunda ölüm, 2. gün doğumunda uyarı. Tedaviye başlanmış ama bitmemiş birlik de ölür.
6. **CLEAR ve RESEARCH işleri** morali ve yağmuru okumuyor (anahtarları yok). İstenirse `build_speed` bu işlere de uygulanabilir.
7. **RESTING:** yalnız gece fiilen ateş eden askerler dinlenir (gece savunmada bekleyip zombi görmeyen dinlenmez). Süreler 15 ve 10 evre sn. Dinlenen asker menzilindeki zombiye ateş eder.
8. **FOLLOWING:** oyuncunun 40 px gerisinde, ikinci eşlikçi 18 px daha geride. "Duvar dışı" ölçüsü `UnitStats.outside_radius` (380 px). Eşlikçi yalnız menzilindeki zombiye ateş eder, zombi kovalamaz.
9. **Enfekte birlik ayrı bir durum değil, `INJURED` kullanır,** böylece mevcut "injured" animasyonu çalışır. Ayrım `unit.infected` ile yapılır.
10. **Moral olay düğümü `UnitManager` altında,** `test_map` → `Systems`'e değil. Böylece testlerde yöneticiyle birlikte gelir ve `test_map`'e dokunmak gerekmez.
