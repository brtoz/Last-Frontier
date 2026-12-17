# C. Zombiler ve Dalgalar: Rapor

**Dal:** `bolum/zombi` · **Durum:** görev tanımındaki 7 madde tamam · `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ · **Cihazda denenmedi.**

## Ne yapıldı

### 1. Ortak savaş parçaları (`scripts/combat/`), D de kullanacak
**`AttackComponent`** (`attack_component.gd`, `extends Node`): saldıran düğümün **"AttackComponent" adlı** alt düğümü olarak eklenir.
- `@export`: `damage`, `attack_range`, `cooldown` (sn), `horizontal_only` (varsayılan true, yandan görünüm), `enabled`.
- `configure(damage, range, cooldown)`: veri dosyasından gelen değerleri tek seferde verir.
- `try_attack(hedef, ignore_range := false) -> bool`: hedef canlıysa, menzildeyse ve bekleme bittiyse `HealthComponent.of(hedef).take_damage(damage, sahip)` çağırır ve `attacked(hedef, hasar)` yayar. Uygun değilse hiçbir şey yapmaz. `ignore_range`, temas eden saldırılar için (zombinin dayandığı duvar).
- Yardımcılar: `can_attack()`, `is_in_range(hedef, ek_pay)`, `distance_to()`, `is_ready()`, `cooldown_left()`, `reset_cooldown()`.
- Menzil, sahibin (üst Node2D) `global_position`'ından ölçülür. Mühimmat gibi ek koşulları çağıran taraf denetler (D: `attacked` sinyalinde mühimmat düşebilir).

**`Targeting`** (`targeting.gd`, statik):
- `Targeting.is_alive(node)`: geçerli, ağaçta, silinmeyi beklemiyor ve HealthComponent'i ölü değil.
- `Targeting.nearest_in_groups(tree, gruplar, from, max_mesafe, horizontal_only, exclude) -> Node2D`: verilen gruplardaki en yakın canlı hedef.
- D için örnek: `var z := Targeting.nearest_in_groups(get_tree(), [Const.GROUP_ZOMBIES], global_position, 200.0)` ve ardından `$AttackComponent.try_attack(z)`.

### 2. Zombi (`scripts/ai/zombies/zombie.gd`, `scenes/enemies/zombie.tscn`)
- `class_name Zombie`, `CharacterBody2D`, katman 4 (enemies), maske 1 + 5 (world + buildings), `zombies` grubu. Alt düğümleri: `HealthComponent`, `AttackComponent`, `CollisionShape2D`, `Visual` (Polygon2D yer tutucu).
- Ayaklar y = 0'da durur (şekil yukarı kaydırılmış), yer çekimi var.
- Durumlar: `IDLE`, `WALK`, `ATTACK`, `RETREAT`, `DEAD` (`state_changed` sinyali).
- Hedef önceliği, her fizik karesinde yeniden seçilir:
  1. **Önündeki bina:** son `move_and_slide`'da çarpılan, `buildings` grubundaki canlı gövde. Zombi duvara dayanmaya devam eder ve menzil gözetmeden vurur.
  2. **Algı menzilindeki (`detect_range`) en yakın canlı birlik/oyuncu** (`units`, `player`): ona yürür, `attack_range` içindeyse durup vurur.
  3. **Yerleşim merkezi** (`settlement_x`, varsayılan 0): oraya yürür, varınca `IDLE`.
- Game Over olunca `IDLE`'da durur.
- Ölüm: `DEAD` olur, `zombies` grubundan çıkar, çarpışması kapanır, `EventBus.zombie_died(self)` yayar ve `death_linger_sec` (0.4 sn) sonra kendini siler.

### 3. Türler (`data/zombies/`): `ZombieStats` kaynağı (`zombie_stats.gd`)
| | can | hız (px/sn) | hasar | bekleme (sn) | menzil | algı |
|---|---|---|---|---|---|---|
| Walker (`walker.tres`) | 60 | 35 | 8 | 1.6 | 14 | 80 |
| Runner (`runner.tres`) | 30 | 75 | 5 | 0.8 | 14 | 120 |

Değerler tahmindir. Walker doğum noktasından merkeze yaklaşık 54 sn'de, Runner yaklaşık 25 sn'de varır (gece 90 sn).

### 4. WaveManager (`scripts/ai/zombies/wave_manager.gd`, `scenes/systems/wave_manager.tscn`)
- `test_map.tscn` → `Systems/WaveManager` olarak eklendi. `../../ZombieSpawnLeft/Right` ve `../../Enemies` düğümlerini kendisi bulur; bulamazsa x = ±1900 ve üst düğümü kullanır.
- `night_started(day)` gelince `start_wave(day)` çalışır ve `wave_started(day, sayı)` yayılır. Zombiler iki doğum noktasından sırayla (sol/sağ) doğar ve gecenin ilk %30'una yayılır (`DayNightManager.time_scale` dikkate alınır).
- Dalga ayarları `data/zombies/wave_config.tres` (`WaveConfig`) dosyasında:
  - Sayı: `4 + 2·(gün−1)`, en çok 40.
  - Runner oranı: gün 2'de %15, her gün +%5, en çok %50.
  - Can artırımı yok (GDD 4.3).
- Dalganın bütün zombileri doğup **öldürülünce** `wave_cleared(day)` yayılır.
- `zombie_died` sinyalini WaveManager değil zombinin kendisi yayar (MIMARI: "ölen nesne kendi sinyalini yollar"). Böylece sinyal iki kez yayılmaz.
- Test için kullanılabilenler: `wave_size_for_day()`, `runner_count_for_day()`, `start_wave(day, spawn_window_sec)`, `spawn_points`, `enemy_container`.

### 5. Gün doğumu: **tasarım kararı, onay bekliyor**
Gün doğunca:
- WaveManager kalan doğumları iptal eder.
- Yaşayan her zombi `RETREAT` durumuna geçer, doğduğu kenara (`spawn_x`) yürür ve orada sessizce silinir. `zombie_died` yaymaz, saldırmaz.
- Zombi çekilirken `zombies` grubunda kalır, yani askerler onu vurabilir. Bu sırada öldürülürse normal ölüm gibi sayılır.
- Bu durumda `wave_cleared` **yayılmaz**: dalga temizlenmedi, atlatıldı. "Geceyi atlattın" için E, `day_started` sinyalini kullanabilir.

### 6. Hedef kukla
Test haritasına hiçbir hile veya kukla eklenmedi. Kuklalar (bir duvar ve bir birlik: gruba eklenmiş gövde + HealthComponent) yalnızca `tests/test_zombi.gd` içinde kurulur.

### 7. Testler (`tests/test_zombi.gd`)
- Dalga boyutu ve Runner oranı günle artıyor, üst sınırda kalıyor, canlar güne bağlı değil, tür farkları doğru.
- AttackComponent: menzil, hasar, bekleme süresi, ölü hedefe saldırmama.
- Zombi duvara saldırıyor ve içinden geçmiyor. Duvar yıkılınca `WALK`'a dönüyor.
- Zombi menzildeki birliğe saldırıyor (yerleşimin ters yönünde olsa bile). Birlik ölünce yerleşime dönüyor.
- Ölüm: `zombie_died(zombi)` yayılıyor, zombi `DEAD` oluyor, gruptan çıkıyor ve siliniyor.
- Dalga: `wave_started(gün, sayı)` yayılıyor, bütün dalga doğuyor, iki doğum noktası da kullanılıyor, hepsi ölünce `wave_cleared(gün)` yayılıyor.
- Gün doğumu: dalga bitiyor, zombi çekilip siliniyor, `zombie_died` ve `wave_cleared` yayılmıyor, kalan doğumlar iptal ediliyor.

## Nasıl test edildi
- `tools/check.sh`: TEMİZ.
- `tools/test.sh`: `test_core` TEMİZ, `test_zombi` TEMİZ.
- Elle bir simülasyon: test haritası `time_scale = 20` ile 3 gece çalıştırıldı (geçici betik, commit'lenmedi). Dalgalar 4 / 6 / 8 zombiyle başladı, Runner'lar gün 2'den itibaren göründü, gün doğumunda zombiler çekildi, hata çıkmadı.
- **Cihazda denenmedi.**

## Bilinen eksikler ve notlar
- `tools/test.sh` sonunda "ObjectDB instances leaked" uyarısı var. Bu uyarı `test_zombi.gd` olmadan da çıkıyor; kaynağı `test_core.gd`'de serbest bırakılmayan bir `Node.new()`. Sonuç TEMİZ olduğu için engel değil.
- Zombilerde can çubuğu, animasyon ve ses yok. Görseller yer tutucu.
- Zombiler birbirleriyle çarpışmaz (maske yalnızca 1 + 5): duvar önünde üst üste yığılırlar. Bilinçli bir sadeleştirme.
- Kayıt (F) yok: WaveManager ve zombiler `saveable` değil. Öneri: gece kaydı yapılmayacaksa gerek yok; yapılacaksa F ile birlikte belirlenir.
- `DayNightManager` açılışta `day_started`'ı ertelenmiş (deferred) yayıyor. O anda sahnede zombi varsa (yalnızca testlerde olur) çekilirler. Test bu yüzden başta iki kare bekliyor.

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **B (İnşa):** zombiler binayı **çarpışmayla** algılar. Saldırılabilir her bina:
  - `buildings` grubunda olmalı,
  - **katman 5'te** çarpışma şekli taşımalı (ör. StaticBody2D),
  - "HealthComponent" adlı alt düğüme sahip olmalı.

  Çarpışma şekli olmayan bina saldırıya uğramaz ve zombiler içinden geçer. Yıkılınca `building_destroyed` yayıp kendini silmesi yeterli; zombiler kendiliğinden yürümeye devam eder.
- **D (Birlikler):** `AttackComponent` + `Targeting` kullanılabilir (yukarıdaki örneğe bakın). Askerlerin vurabilmesi için hedeflerin `zombies` grubunda olması yeterli. Ölü zombiler gruptan hemen çıkar. Birlikler `units` grubunda ve HealthComponent sahibi olmalı; zombiler onları `detect_range` içinde fark eder.
- **A (Oyuncu):** oyuncu `player` grubunda ve "HealthComponent" sahibi olmalı. Zombiler oyuncuyla çarpışmaz, yalnızca menzil üzerinden vurur.
- **E (Arayüz):** `wave_started(day, count)`, `wave_cleared(day)`, `zombie_died(zombie)` (yeni sinyal eklenmedi). Canlı zombi sayısı için `get_tree().get_nodes_in_group("zombies").size()` veya `WaveManager.alive_count`.
- Yeni sınıflar: `AttackComponent`, `Targeting`, `Zombie`, `ZombieStats`, `WaveConfig`, `WaveManager`.
- Yeni sahneler: `scenes/enemies/zombie.tscn`, `scenes/systems/wave_manager.tscn`.
- Ortak dosya değişikliği: yalnızca `test_map.tscn` → `Systems` altına WaveManager örneği (görev tanımı gereği).

## Kararlar, onay bekliyor
1. Gün doğumunda kalan zombiler kenara çekilip kaybolur ve `wave_cleared` yayılmaz (madde 5).
2. `zombie_died` sinyalini WaveManager değil zombi yayar (MIMARI ile görev tanımı arasındaki ifade farkı). Sonuç aynı: her ölümde bir kez yayılır.
3. Zombiler oyuncu/birliği algılayınca, yerleşimin ters yönünde olsalar bile onlara yönelir (GDD 9.3 "oyuncuyu algılayabilir"). Yalnızca menzildekine saldırması istenirse `detect_range` değeri `attack_range` değerine eşitlenebilir.
4. Bütün denge değerleri tahmin (GDD 21).
