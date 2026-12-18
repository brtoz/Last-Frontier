# T. Performans: Rapor

Dal: `bolum/performans` · GDD 17.5, 17.6 · **Cihazda denenmedi** (tüm ölçümler bulut kapsayıcısında, 4 çekirdek x86, xvfb'de yazılımsal OpenGL/llvmpipe).

## Ölçüm sonuçları (önce / sonra)

Senaryo (`scenes/bench/bench.tscn`): gerçek harita (`test_map.tscn`), 9 binanın hepsi kurulu, 25 birlik (9 işçi, 11 asker, 3 doktor, 2 mühendis; 3ü başlangıç birliği), 60 dalga zombisi (30 Walker, 15 Runner, 6 Brute, 9 Spitter; ölen yerine yenisi doğar), gece. Haritanın kendi bölge karşılaşmaları da sahnede (toplam 155 zombi, 95'i uzak bölgelerde, bölge kapalı). Oyuncu ve binalar ölmez, mühimmat bitmez. 2 sn ısınma, 15 sn ölçüm, FPS sınırı ve dikey eşitleme kapalı.

| Ölçüt | Önce (headless) | Sonra (headless) | Önce (xvfb, çizimli) | Sonra (xvfb) | Sonra (xvfb, DÜŞÜK kalite) |
|---|---|---|---|---|---|
| Fizik karesi ort. (ms) | **10,0 – 10,3** | **4,4 – 4,5** | 9,2 – 10,4 | 4,4 – 4,5 | 4,8 |
| Fizik karesi en kötü (ms) | 14,3 – 24,1 | 5,4 – 6,9 | 12,8 – 14,5 | 5,7 – 8,5 | 6,2 |
| Kare süresi ort. (ms) | (*) | (*) | 12,9 – 15,2 | 10,1 – 10,4 | 6,8 |
| Kare süresi p99 / en kötü (ms) | (*) | (*) | 21,1 – 38,1 / 31,8 – 44,6 | 14,9 – 15,4 / 18,5 – 21,4 | 11,1 / 18,3 |
| FPS (sınırsız) | (*) | (*) | 66 – 78 | 97 – 99 | 147 |
| İşlem (_process) ort. (ms) | 0,8 – 0,9 | 1,0 | 12,4 – 12,8 (çizim dahil) | 12,0 – 13,2 | 9,3 |
| Çizim çağrısı / kare | – | – | 80,5 | 80,6 | 80,6 |
| Düğüm (tepe) | 2469 | 2467 | 2469 | 2467 | 2467 |
| Nesne (tepe) | 5080 | 5078 | 4998 | 4993 | 4985 |
| Statik bellek (MB) | 44,9 | 45,2 | 51,8 | 52,1 | 50,8 |
| Öldürülen zombi (17 sn) | 40 | 39 – 40 | 40 | 39 | 39 |

(*) Ekransız kipte Godot ana döngüsü kare başına ~6,9 ms bekliyor (her zaman 145 FPS); orada kare süresi anlamsız, fizik ve işlem süreleri geçerli.

"Önce" değerleri ölçüm sahnesinin bugünkü sürümüyle, optimizasyonlardan önceki koda (e3c8032) karşı ayrı bir çalışma ağacında alındı. Bench'in `--legacy` kipi (optimizasyonlar kapalı) de benzer değer veriyor: 8,5 – 10,1 ms.

**Davranış karşılaştırması** (30 sn, mühimmat sınırsız): optimizasyonlu 83 öldürme, `--legacy` 85; iki koşuda da 25 birlik hayatta. İlk koşularda (mühimmat sınırlı) iki kip de aynı sayıda (20) öldürdü.

Çalıştırma: `tools/bench/run_bench.sh [saniye] [çıktı_klasörü]`; ek: `QUALITY=0|1|2`, `MODES="headless xvfb"`, `LEGACY=1`. Sonuç JSON olarak yazılır ve `BENCH {...}` satırıyla günlüğe basılır. Varsayılan çıktı `${TMPDIR:-/tmp}/son-sinir-bench`.

## Darboğazlar (ölçüme göre)

Mikro ölçüm (aynı senaryoda, çağrı başına):
- **Askerin zombi araması** 151 µs: `Targeting.nearest_in_groups` her fizik karesinde 155 zombinin her biri için `is_alive` (geçerlilik, ağaçta mı, silinecek mi, `get_node_or_null("HealthComponent")`) çağırıyordu. 10 asker × 60 kare/sn.
- **Zombinin birlik/oyuncu araması** 26 µs, 75 etkin zombi × her kare (Spitter'da kare başına 3 arama).
- **Doktorun hasta araması** 11 µs/kare: her karede `get_injured()` → `get_units()` (iki ara dizi + lambda süzgeç).
- Zombi `_physics_process` toplamı ~14 µs (bunun ~6 µs'si `move_and_slide`).
- Doğrulandı, sorun değil: `RegionManager` uzak bölgeleri kapatıyor (bölgedeki 95 karşılaşma zombisinin `can_process()` değeri false, çarpışmaları fizikten çıkmış). Ama bu zombiler `zombies` grubunda kaldığı için her hedef aramasında taranıyorlardı; hedef önbelleği bu maliyeti de kaldırdı.
- Doğrulandı, sorun değil: fizik katmanları (zombi-zombi ve birlik-zombi çarpışması yok), 200 `Area2D`'nin yalnız 1'i izliyor (oyuncunun etkileşim alanı), 25 `Line2D` atış izi zaten birlik başına tek ve yeniden kullanılıyor, işçi iş yoklaması 0,3 sn'de bir (1,3 µs), `Watchtower.range_mult_at` 1,2 µs.
- Denendi, geri alındı: `AttackComponent` bekleme yokken `_physics_process` kapatma. 100 düğümde ölçülebilir kazanç yok (~0,1 ms), ayrıca açıldığı karede çağrılmadığı için bekleme süresi bir fizik adımı uzuyordu.
- Çizim (xvfb): kare süresinin çoğu yazılımsal çizimde (llvmpipe). 1280x720 pencerede `canvas_items` kipinde tam çözünürlükte çiziliyor; DÜŞÜK kalitedeki düşük çözünürlük çizimi kare süresini 10,3 → 6,8 ms'ye indirdi.

## Yapılan optimizasyonlar

Hepsi küçük commit'lerde, testlerle doğrulandı.
1. **Hedef arama önbelleği** (`scripts/perf/target_index.gd`, `TargetIndex.nearest_in_groups`): `Targeting.nearest_in_groups`'un yatay sürümüyle aynı imza ve sonuç. Her grup fizik karesi başına bir kez taranır (canlı düğümler + x konumları), sonraki aramalar yalnızca sayı dizisini tarar. Aday sırası grup sırasıyla aynı, kare içinde ölen aday en iyi aday olacağı anda yeniden denetlenip atlanır. Fark: konumlar karenin ilk aramasındaki değer (en çok bir fizik adımı eski) ve kare içinde gruba yeni giren düğüm sonraki karede görünür. `TargetIndex.enabled = false` ile eski yola döner. Test: 300 rastgele sorguda `Targeting` ile aynı sonuç.
2. **Düşük frekanslı hedef arama** (zombi ve asker, `retarget_interval = 0.1` sn, `@export`): hedef **yokken** her karede aranır (yeni gelene tepki gecikmez), hedef **varken** daha yakını 0,1 sn'de bir aranır; hedef ölür, silinir ya da menzilden çıkarsa hemen yeniden aranır. Aramalar örnek kimliğine göre karelere yayılır. 0 verilirse eski davranış (her kare).
   - `zombie.gd`: `_search(slot, groups, menzil)` (yakın dövüş 1 yuva, Spitter 3 yuva); dolaşma kipi (L) zamanlayıcıya bağlı olduğu için yalnızca önbelleği kullanır, seyreltilmedi.
   - `unit.gd`: `_find_zombie(menzil, delta)`.
3. **Doktor hasta araması** (`unit_manager.gd` `claim_patient`): aynı sıra ve süzgeç, ara dizi ve lambda olmadan (11 → 3,8 µs).
4. **Nesne havuzu** (`scripts/perf/node_pool.gd`, `NodePool`): Spitter asit topları artık havuzdan (`acid` havuzu). Havuz düğümü sahnenin kökünde, boştaki düğümler gizli ve işlemsiz çocukları olarak bekler, sahneyle silinir. `pool_reset()` yazan düğüm her alınışta sıfırlanır. S'nin efektleri (kan, toz, namlu ışığı) için hazır.

## Kalite seviyeleri

`scripts/perf/quality.gd` (`PerfQuality`, statik). Seviye `Settings.quality`. Oyun mantığı kaliteden etkilenmez (fizik adımı, AI aralıkları aynı).

| Değer | DÜŞÜK | ORTA | YÜKSEK |
|---|---|---|---|
| 2D ışıklar | kapalı | açık | açık |
| Işık gölgesi | kapalı | kapalı | açık |
| Parçacık çarpanı / yayıcı üst sınırı | 0,35 / 12 | 0,65 / 32 | 1,0 / 96 |
| Eşzamanlı kısa efekt üst sınırı | 16 | 32 | 64 |
| Parallax katmanı | 2 | 3 | 4 |
| Gölge dokusu | 512 | 1024 | 2048 |
| Düşük çözünürlük çizimi (640x360'ta çizip büyütme, `CONTENT_SCALE_MODE_VIEWPORT`) | açık | kapalı | kapalı |
| Kare başına en çok fizik adımı | 4 | 6 | 8 |

- **İlk açılış tahmini** (`PerfQuality.ensure_default()`, ayar dosyasında kalite yoksa): ≤ 4 çekirdek ya da < 3 GB bellek → DÜŞÜK; ≤ 6 çekirdek ya da < 5 GB → ORTA; üstü YÜKSEK. Bellek okunamazsa yalnız çekirdeğe bakılır.
- **Bağlama (S için):** doğrudan `PerfQuality.lights_enabled()`, `particle_amount(temel)`, `parallax_layers()`, `max_effects()`; ya da uygulayıcılar `apply_light`, `apply_particles`, `apply_parallax_layer`; ya da kodsuz gruplar:
  - `perf_light` (Light2D): açık/kapalı, gölge.
  - `perf_particles` (GPU/CPUParticles2D): miktar ölçeklenir; temel miktar ilk `amount` ya da `perf_base_amount` meta değeri.
  - `perf_parallax` (CanvasItem): `perf_layer_index` meta değeri (0 = en arka) sınırın üstündeyse gizlenir.
- **`PerfRuntime`** (`scripts/perf/perf_runtime.gd`): ilk açılış tahmini, motor ayarları (`apply_engine`) ve grupları uygular; `settings_changed` ve gruba sonradan giren düğümlerle yeniden uygular. Autoload olarak kaydedilmesi gerekiyor (aşağıda çekirdek değişiklik isteği). Kaydedilene kadar kalite değerleri yalnız okuyan sistemlerde etkili.

## Android ayarları (öneriler; `project.godot` koordinatörün, değiştirmedim)

| Ayar | Öneri | Gerekçe |
|---|---|---|
| `rendering/textures/vram_compression/import_etc2_astc` | `true` | Android dışa aktarma bunu ister. Piksel sanatı dokuları içe aktarmada **Lossless** kalsın (VRAM sıkıştırma piksel kenarlarını bozar); sprite sheet'ler küçük olduğu için bellek sorunu yok (statik bellek ~45-52 MB). |
| `rendering/renderer/rendering_method(.mobile)` | `gl_compatibility` (zaten) | Eski/düşük GPU'larda en geniş destek; 2D için yeterli. |
| `physics/common/physics_ticks_per_second` | 60 (değişmesin) | 30'a inmek fizik maliyetini yarıya indirir ama zamanlama, menzil ve hareket hissini değiştirir. Önce cihazda ölçülsün. |
| `physics/common/max_physics_steps_per_frame` | 4 (mobil) | Yavaş cihazda fizik yetişmeyince "ölüm sarmalı" yerine oyun yavaşlar. Çalışma anında kaliteye göre zaten uygulanıyor (4/6/8); proje varsayılanı da 4 olabilir. |
| `display/window/stretch/mode` | `canvas_items` kalsın | Yazılar keskin. DÜŞÜK kalite çalışma anında `viewport` kipine geçiyor. |
| `display/window/energy_saving/keep_screen_on` | `true` (varsayılan) | Oyun sırasında ekran kararmasın. |
| `display/window/vsync/vsync_mode` | Etkin (varsayılan) | Android'de zaten açık; FPS sınırı `Settings.fps_limit` ile. |
| `application/run/low_processor_mode` | `false` (varsayılan) | Oyun sürekli çizer. |
| Dışa aktarma: mimari | `arm64-v8a` + `armeabi-v7a` | v7a düşük donanımlı eski cihazlar için (GDD 17.6). |
| Dışa aktarma: hedef SDK | 35 | Google Play şartı (yayın sonraki aşamada). |
| Dışa aktarma: `screen/immersive_mode` | `true` | Tam ekran, gezinme çubuğu gizli (W'nin güvenli alanıyla birlikte). |
| Dışa aktarma: yön | landscape / sensor_landscape | GDD 17.5. |
| Dışa aktarma: izinler | yok | Ağ, depolama vb. gerekmiyor (`user://` uygulama içi). |

## Testler
- `tests/test_performans.gd`: önbellek eşdeğerliği (300 rastgele sorgu, eşit uzaklıkta ilk düğüm, aynı karede ölen aday atlanır, kapalıyken eski yol), zombi düşük frekanslı aramayla yine en yakına gider / hedef silinince hemen geçer / aralık 0 eski davranış, asker aynı kontroller, havuz (aynı düğüm döner, havuzdan gelen nesne temiz ve etkin, işi biten asit topu havuza döner, sınır aşılınca silinir), kalite değerleri ve tahmin eşikleri, ilk açılış, uygulayıcılar ve motor ayarları, ölçüm sahnesinin kısa koşusu (20 zombi, 10 birlik, 1 sn) ve temizliği.
- `tools/check.sh`: TEMİZ. `tools/test.sh`: TOPLAM TEMİZ, betik hatası yok.
- Mevcut testler değişmedi ve geçiyor (zombi/birlik tepki testleri 2-3 karede tepki bekliyor; hedef yokken her karede arama bu yüzden korundu).

## Bilinen eksikler
- Cihazda ölçülmedi. Bu kapsayıcının CPU'su orta/düşük bir Android çipinden birkaç kat hızlı; fizik karesi burada ~4,4 ms, düşük donanımda 60 tik/sn için sınıra yaklaşabilir.
- `PerfRuntime` autoload olmadan ilk açılış tahmini ve motor ayarları çalışmıyor (istek aşağıda).
- Zombi `move_and_slide` ve motorun fizik adımı kalan maliyetin çoğu. Daha fazlası (ekran dışı zombilerde fizik seyreltme, 30 tik) oyun davranışını değiştirir, yapılmadı.
- Ekransız kipte kare süresi ölçülemiyor (Godot bekliyor); kare süresi için xvfb sonuçlarına bakılmalı.
- Bench `--quality` verilince `Settings.set_quality` ayar dosyasına yazar (geliştirme makinesinde).

## Cihazda ölçülmesi gerekenler
1. Bench'i cihazda çalıştırmak: geçici olarak ana sahne `res://scenes/bench/bench.tscn` olan debug APK; sonuç `adb logcat | grep BENCH` ile okunur. Üç kalite seviyesinde (ayarlardan) tekrarlanmalı.
2. Gerçek oyunda gece (geç gün, 44 zombi) ve final gecesi (45 + Denek 0): FPS, en kötü kare, 10 dakikada ısınmayla düşüş.
3. DÜŞÜK kalitede düşük çözünürlük çiziminin görünüşü: yazılar okunaklı mı, dokunmatik kontroller doğru yerde mi.
4. İlk açılış tahmininin cihazın gücüyle uyumu (düşük cihaz DÜŞÜK'e düşüyor mu).
5. Bellek (statik ~50 MB + doku) ve pil tüketimi; 30 FPS sınırının etkisi.

## Çekirdek değişiklik istekleri
1. **Autoload:** `project.godot` → `Perf="*res://scripts/perf/perf_runtime.gd"` (`Settings`'ten sonra). İlk açılış kalite tahmini ve kalite değişince motor ayarlarının uygulanması için. (Alternatif: W'nin `App` autoload'u açılışta bir `PerfRuntime` düğümü ekleyebilir.)
2. **`project.godot`:** yukarıdaki Android tablosu (en az `import_etc2_astc = true`; önerilen `max_physics_steps_per_frame = 4`).
3. **`MIMARI.md`:** Gruplar tablosuna `perf_light`, `perf_particles`, `perf_parallax` (T); "Ayarlar" bölümüne `PerfQuality` yardımcısı.
4. İsteğe bağlı: `scripts/combat/targeting.gd` dokunulmadı. Yeni hedef arayan kod `TargetIndex.nearest_in_groups` kullanabilir.

## Diğer bölümlerin bilmesi gerekenler
- **S (Görsel):** ışık/parçacık/parallax için `PerfQuality` ve `perf_*` grupları (yukarıda). Kısa ömürlü efektler için `NodePool.get_pool(self, &"kan", fabrika)`; havuz boyutu için `PerfQuality.max_effects()`. Değiştirdiğim satırlar: `zombie.gd` (`_think` başı, `_search`, `_on_fired` havuz), `unit.gd` (`_think_soldier` içindeki arama satırı, `_find_zombie`, `_ready`'de bir satır). `play()/face()` eklerken çakışma beklenmez, olursa küçüktür.
- **Zombi/birlik betikleri:** yeni `@export var retarget_interval` (zombi ve birlik, 0,1 sn). Hedef seçimi değişirse `_search`/`_find_zombie` üzerinden yapılmalı.
- **Asit topları** artık `Enemies` altında değil, sahne kökündeki `Pool_acid` düğümünde.
- **W (Menü):** kalite seçeneği `Settings.set_quality` ile; `PerfRuntime` değişikliği uygular. DÜŞÜK seviyede ekran 640x360'ta çizilip büyütülür (menü yazıları da pikselli görünür).
- **Yeni sınıflar:** `TargetIndex`, `NodePool`, `PerfQuality`, `PerfRuntime`, `PerfBench`.

## Onay bekleyen kararlar
1. Hedef varken yeniden arama aralığı 0,1 sn (zombi ve asker); hedef yokken her kare.
2. Kalite tablosu (yukarıda), özellikle DÜŞÜK'te ışıkların kapalı olması ve **düşük çözünürlük çizimi** (640x360 → büyütme; dolum yükü ~10 kat az, yazılar pikselli).
3. İlk açılış eşikleri: ≤ 4 çekirdek ya da < 3 GB → DÜŞÜK; ≤ 6 çekirdek ya da < 5 GB → ORTA; üstü YÜKSEK.
4. Kare başına en çok fizik adımı 4/6/8 (yavaş cihazda oyun takılmak yerine yavaşlar).
5. Fizik tik hızı 60'ta kalsın (30'a inmek cihaz ölçümüne kadar ertelendi).
6. Ölçüm senaryosu: 60 zombi sabit (ölen yenilenir), oyuncu/binalar ölümsüz, sınırsız mühimmat, gece.
