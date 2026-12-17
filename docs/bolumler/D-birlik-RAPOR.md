# D. Birlikler: Rapor

**Dal:** `bolum/birlik` · **Durum:** görev tanımındaki 10 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ · **cihazda denenmedi**

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `scripts/ai/units/unit.gd`, `scenes/units/unit.tscn` | `Unit` (CharacterBody2D): katman 3, maske yalnızca 1 (duvarların içinden geçer). `units` grubu, alt düğümler `HealthComponent`, `AttackComponent`, `Visual/Body`, `Visual/Helmet`, `Tracer`. Rol (`role`) çalışma anında `set_role()` ile değişir; boyut ve renk role göre değişir. |
| `scripts/ai/units/unit_manager.gd`, `scenes/systems/unit_manager.tscn` | `UnitManager`: MIMARI sözleşmesi, başlangıç birlikleri, kurtarma, askerlere savunma noktası dağıtımı, kayıt. `test_map.tscn` → `Systems/UnitManager`. |
| `scripts/ai/units/survivor.gd`, `scenes/units/survivor.tscn` | `Survivor` (Interactable, prompt "Kurtar"), `survivors` grubu. |
| `scripts/ai/units/unit_stats.gd`, `data/units/unit_stats.tres` | `UnitStats`: can, hız, iş hızı, asker hasarı/menzili/beklemesi, algı, devriye, renkler. |
| `scripts/ai/units/unit_setup.gd`, `data/units/unit_setup.tres` | `UnitSetup`: başlangıç birlikleri (2 işçi + 1 asker), merkez, duvar kimliği, duvar içi payı, kule kapasitesi. |
| `scenes/world/test_map.tscn` | `Systems/UnitManager` örneği; `Units` altında 4 hayatta kalan (x = -1480, -760, 880, 1620); üç `BuildSite`'ta `debug_auto_build` kaldırıldı (varsayılan false). |
| `tests/test_birlik.gd` | 9 test grubu (aşağıda). |

### Durum makinesi (GDD 6.5)
`Unit.State`: `IDLE, MOVING, WORKING, RETURNING, DEFENDING, FIGHTING, DEAD` (`state_changed` sinyali). Gündüz/gece her karede `DayNightManager.is_night()` ile okunur; bu yüzden kayıt yüklemesi veya `skip_phase()` sonrası da doğru davranır.

### İşçi
- Gündüz `JobBoard.claim_nearest(self, pos, [Job.Type.BUILD])` (0,3 sn'de bir yoklar) → hedefe yürür (`MOVING`) → `work_reach` (10 px) içinde `job.add_work(delta * work_speed)` (`WORKING`).
- İş bitince/iptal edilince (`job.completed`/`cancelled`) işi bırakır, yenisini arar; yoksa merkeze döner (`RETURNING`) ve bekler (`IDLE`). Bekleme konumu merkezde ±30 px kişisel kaymayla (üst üste durmasınlar).
- Gece işi `JobBoard.release()` ile bırakır ve merkeze döner; gündüz en yakın işi yeniden alır (çoğunlukla aynı işi, ilerleme korunur).
- Ölünce veya asker yapılınca işi bırakır.
- Bir işte tek işçi çalışır (JobBoard bir işi tek işçiye verir).

### Asker
- C'nin parçaları: `AttackComponent` (hasar 12, menzil 140 px yatay, bekleme 1 sn) ve `Targeting.nearest_in_groups(..., [zombies], ...)`. Menzilli saldırı anlık isabet; görsel geri bildirim olarak 0,06 sn'lik atış izi (`Tracer`, Line2D).
- Menzildeki zombiye her zaman (gündüz de, örneğin geri çekilenlere) ateş eder → `FIGHTING`.
- **Gece:** `UnitManager`'ın verdiği `defend_x` noktasına gider (`DEFENDING`). 260 px içinde zombi fark ederse menzile almak için yer değiştirir (GDD 9.1 "gerekirse pozisyon değiştirir"), ama savunma hattının dışına çıkmaz: dış sınır duvarın iç tarafı (`front_x`), iç sınır savunma noktasından merkeze doğru 160 px.
- **Gündüz:** merkezin ±120 px'i arasında devriye (gidip gelme, uçlarda 1,5 sn bekleme; `MOVING`/`IDLE`).
- Mühimmat yok (MVP).

### Savunma dağılımı (`UnitManager.assign_defense()`)
- Askerler x'e göre sıralanır; sol yana `ceil(n/2)`, sağ yana `floor(n/2)` gider.
- Her yanda önce o yandaki kulelerin `get_defend_position()` noktası (kule başına `tower_capacity` = 2 asker), fazlası o yanın duvar hattına.
- Duvar hattı = o yandaki en dış `wall` binasının iç tarafı (24 px içeride). Duvar henüz yoksa o yandaki duvar inşa noktası, o da yoksa merkezden ±300 px.
- Aynı noktadaki askerler 8 px aralıkla merkeze doğru sıralanır.
- Yeniden hesaplama: gece/gündüz başlangıcı, birlik doğumu/ölümü/rol değişimi, bina tamamlanması/yıkılması.

### Kurtarma
- `Survivor` `units` grubunda değil ve canı yok: zombiler onları hedeflemez.
- Etkileşimde `UnitManager.rescue()`: kurtarılanın yerinde bir işçi doğar → `unit_spawned`, `survivor_rescued(unit)` (GameState `rescued` sayacını artırır), `population_changed`. Hayatta kalan silinmez, gizlenir ve etkileşime kapanır (kayıt geri yükleyebilsin diye; B'nin toplanabilir kaynaklarıyla aynı yaklaşım).
- Kurtarılan işçi gündüzse hemen iş arar ya da merkeze yürür.

### Ölüm (GDD 6.6)
`DEAD` olur, işini bırakır, `units` grubundan çıkar, çarpışması kapanır, `EventBus.unit_died(self)` yayar, 0,4 sn sonra kendini siler. `UnitManager` `population_changed` yayar.

## Nasıl test edildi
- `tests/test_birlik.gd`:
  - başlangıç birlikleri veriden, gruplar, katman/maske;
  - işçinin işi alıp yürümesi, çalışması, bitirmesi, panodan kalkması, merkeze dönüp IDLE beklemesi;
  - gece işi bırakması (panoda açık kalması), merkeze dönmesi, gece ilerleme olmaması, gündüz işe dönmesi, iptal edilen işi bırakması;
  - askerin menzil dışına saldırmaması, menzildeki zombiye saldırması ve öldürmesi, gece algıladığı zombiye ilerleyip saldırması;
  - rol değişimi ve sayılar: `get_counts`, `get_units`, `can_change_role` (aynı rol, MVP dışı rol, kalmayan rol), işsiz işçinin önce seçilmesi, işi olanın işini bırakması, `unit_role_changed` ve `population_changed`;
  - kurtarma: prompt, zombi hedefi olmama, sinyaller, GameState sayacı, ikinci kurtarmanın olmaması;
  - ölüm: `unit_died`, gruptan çıkma, işi bırakma, sayılar, silinme;
  - savunma: duvarsız 2/1 dengeli dağılım, kule (2) + duvar içi (1), gece savunma noktasında DEFENDING, gündüz devriye;
  - kayıt: JSON gidiş-dönüşü, rol/konum/can/kurtarılanlar, yüklemede `unit_spawned` yayılmaması, tekrar yüklemede çoğalmama.
- `tools/check.sh`: TEMİZ. `tools/test.sh`: bütün testler TEMİZ (sondaki "ObjectDB instances leaked" uyarısı önceden de var, C raporundaki not).
- **Hızlandırılmış gece (geçici betik, commit'lenmedi):** test haritası `--fixed-fps 60` ile, gündüz `time_scale = 8`, gece 1; 100 odun + 10 metal verilip üç inşa noktası başlatıldı, bir işçi askere çevrildi (1 işçi + 2 asker). Sonuç:
  - Gün 1: işçi kuleyi (x = -120) bitirdi. Gece 1'de asker kulede (x ≈ -116), diğeri sağ duvar hattında (x = 326). 4 zombinin **4'ünü de askerler öldürdü**.
  - Gün 2: işçi sol duvarı bitirdi. Gece 2'de 6 zombinin **6'sını da askerler öldürdü**.
  - Toplam 10/10 zombi askerlerce öldürüldü, ölen birlik 0, betik hatası yok. İşçi gece merkezde bekledi, gündüz işe döndü.
- **Cihazda denenmedi.**

## Bilinen eksikler
- Tek işçi bir binada çalışır; iki işçi aynı binaya yardım etmez (JobBoard'un tek-işçi tasarımı). Sırayla farklı işleri alırlar.
- Askerler zombiyi menzile almak için ilerler ama gerçek mermi yok (anlık isabet). Mühimmat, yaralanma, moral yok (kapsam dışı).
- Birlik can çubuğu, animasyon, ses yok; görseller yer tutucu (`Polygon2D`, palet renkleri: işçi `earth_3` + `lamp` baret, asker `cloth_blue_l` + `metal_l` kask, hayatta kalan `stone_light`).
- Zombiler birliğe dokunmadan (algı menzili 80) saldırır; duvar yoksa merkezde bekleyen işçiler savunmasızdır. Bu GDD'ye uygun (birlik kaybı teşviki) ama dengelenmeli.
- Birlikler kurtarılan noktada doğar; uzak bir kurtarmada işçi merkeze yürür (birkaç sn). Gece kurtarılırsa da merkeze yürür.

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal yok**; EventBus D bloğundaki var olan sinyaller kullanılıyor:
  - `unit_spawned(unit)`: başlangıç birlikleri ve kurtarmada (kayıt yüklemesinde yayılmaz).
  - `unit_died(unit)`: birlik kendisi yayar.
  - `unit_role_changed(unit, role)`: `Unit.set_role()` yayar.
  - `population_changed(counts)`: `UnitManager` her doğum/ölüm/rol değişiminde ve yükleme sonunda yayar. `counts` her zaman iki anahtarı içerir: `{&"worker": n, &"soldier": m}`.
  - `survivor_rescued(unit)`: `UnitManager.rescue()` yayar (`unit_spawned`'dan sonra).
- **E (arayüz):** sözleşme imzaları MIMARI'dekiyle aynen:
  `get_counts() -> Dictionary`, `get_units(role := &"") -> Array`, `change_role(from, to) -> bool`, `can_change_role(from, to) -> bool`. Rol değişimi anında olur; seçim önceliği işsiz işçi / savaşmayan asker, sonra merkeze en yakın. Menü oyunu duraklatsa da `change_role` çalışır (birlik sonraki fizik karesinde yeni rolüyle davranır).
- **F (kayıt):** `UnitManager` `saveable`; kimlik `"unit_manager"`, veri `{"units": [{"role", "x", "y", "health"}], "rescued": [survivor_id...]}`. Birlikler tek tek `saveable` değil. `load_save_data` var olan birlikleri sinyalsiz kaldırır, birden çok kez çağrılabilir; yükleme yapıldıysa başlangıç birlikleri doğmaz (yükleme ilk karenin sonundan önce yapılırsa). Hayatta kalan kimliği `survivor_id`, boşsa düğüm adı (`SurvivorL1` vb.). Birliğin işi kaydedilmez; yüklemeden sonra işçiler panodan yeniden iş alır (B, inşaat ilerlemesini kendi kaydında tutuyor).
- **B:** `debug_auto_build` test haritasında kapalı. Duvarı tanımak için `Building.data.id == &"wall"` (ayar: `UnitSetup.wall_id`) ve henüz kurulmamışsa `BuildSite.building_data.id` kullanılıyor.
- **C:** askerler `zombies` grubunu hedefler, hasar kaynağı (`source`) birliğin kendisi. Gece geri çekilen zombilere de menzildeyse ateş ederler.
- **Sınıflar:** `Unit`, `UnitManager`, `Survivor`, `UnitStats`, `UnitSetup`. **Gruplar:** `units`, `unit_manager`, `saveable` (UnitManager), yeni `survivors` (`Survivor.GROUP`), `interactables` (otomatik).
- **Sahneler:** `scenes/units/unit.tscn`, `scenes/units/survivor.tscn`, `scenes/systems/unit_manager.tscn`.

## Kararlar, onay bekliyor
1. **Sahiplik notu:** `scenes/systems/unit_manager.tscn` görev tanımı gereği oluşturuldu; MIMARI sahiplik tablosunda D satırında `scenes/systems/unit_manager*` yok (C'de `wave_manager*` var). Tabloya eklenmesi önerilir.
2. **Asker gece ilerlemesi:** 260 px algı içinde zombiyi menzile almak için savunma noktasından merkeze doğru en çok 160 px, dışa doğru en çok duvarın iç tarafına kadar hareket eder. Duvarın dışına çıkmaz (birlikler duvardan geçebildiği için bu sınır önemli).
3. **Kule kapasitesi 2:** üçüncü asker o yanın duvar hattına gider. Kule `DefendPoint`'i yerde (B kararı); asker kulenin dibinde durur.
4. **Dağılım:** sol `ceil(n/2)`, sağ `floor(n/2)` (tek askerde sol yan). Tek asker varken sağ yan savunmasız kalır.
5. **Askerler gündüz de menzildeki zombiye ateş eder** (geri çekilen zombiler; KARARLAR #1 "çekilirken vurulabilirler").
6. **Kurtarılan hayatta kalan gizlenir, silinmez** (kayıt için). Kurtarılan, kurtarıldığı yerde işçi olarak doğar.
7. **Hayatta kalan konumları:** x = -1480, -760, 880, 1620 (hepsi merkezden 700+ px).
8. **Denge değerleri tahmin:** birlik canı 50, hız 55 px/sn, iş hızı 1/sn, asker hasarı 12, menzil 140, bekleme 1 sn (Walker'ı 5, Runner'ı 3 atışta öldürür).
