# A3. Oyuncu: Koşu ve Çanta: Rapor

Dal: `bolum/oyuncu2` · GDD 5.2, 5.3, 2 · KARARLAR 59

**Cihazda denenmedi.** Masaüstünde ekransız testler ve xvfb ekran görüntüleriyle denendi. Android cihaz testini kullanıcı yapacak.

## Ne yapıldı

### 1. Koşu ve dayanıklılık
- `scripts/player/player_stamina.gd` (`PlayerStamina`, oyuncu sahnesinde `Stamina` düğümü):
  - Üst sınır: `base_max` (100) + `Equipment.bonus(&"stamina_max")`.
  - Koşarken saniyede `drain_per_sec` (20) azalır. Yürürken ya da dururken saniyede `regen_per_sec` (12) dolar.
  - Sıfıra inince `exhaust_cooldown` (2 sn) boyunca koşulamaz.
  - Ekipman üst sınırı artırınca, dolu olan dayanıklılık yeni sınıra dolar.
  - Sinyal: `EventBus.player_stamina_changed(value, max)`. Her karede değil; 0,5 birimlik değişimde ve sınırlarda yayılır.
- `player.gd`:
  - `@export run_threshold := 0.85`, `run_multiplier := 1.6`.
  - Koşu isteği joystick değerinden okunur (`VirtualJoystick.current_value`, statik). Klavye A/D tam eksen verdiği için eksen değeri kullanılmadı; yoksa masaüstünde hep koşulurdu.
  - Masaüstünde Shift yalnızca test içindir.
  - Koşu yalnızca hareket ederken olur.
  - Yeni API: `step_movement(axis, run_request, delta)`, `wants_run()`, `is_running`, `run_input_override` (testler için).
- `run` animasyonu: `CharacterAnimator.run_speed` oyuncu sahnesinde 82'den 125'e çıktı.
  - Yürüme en çok 110 px/sn, koşu 176 px/sn.
  - Böylece tam itilmiş yürüyüş `walk`, koşu `run` oynar. Önceden tam yürüyüş `run` oynuyordu.
- Joystick'te %85 eşiğine iki küçük çentik çizilir. Eşik aşılınca çentikler parlar.

### 2. Çanta (KARARLAR 59)
- `scripts/player/player_bag.gd` (`PlayerBag`, oyuncu sahnesinde `Bag` düğümü):
  - Kapasite: `base_capacity` (20) + `Equipment.bonus(&"bag_capacity")`.
  - API: `add(type, n) -> eklenen`, `total()`, `free_space()`, `is_full()`, `get_amount()`, `get_all()`, `deposit() -> aktarılan`, `is_in_settlement(x)`, `clear()`, `PlayerBag.of(node)`.
  - Sinyal: `EventBus.bag_changed(contents, capacity)`. İçerik, kapasite ya da ekipman değişince yayılır.
- **Yerleşim alanı:** duvarların içi, `|x - settlement_x| <= settlement_half_width` (0 ± 350).
  - 350, `test_map → BuildSites/WallLeft/WallRight` konumudur. Araç betiği de "duvarlar ±350" der.
  - Duvar kurulmamış olsa da alan aynıdır.
  - Oyunda başka bir "üste/yerleşimde" tanımı yok. Birliklerin `outside_radius` değeri (380) yalnızca hız çarpanı içindir. Araçtaki `at_home()` bölge kimliğine bakar.
- **Boşalma:** oyuncu yerleşimdeyken `deposit_interval` (0,25 sn) aralıkla çanta depoya aktarılır.
  - Aktarım `ResourceManager.add` ile yapılır, ardından `EventBus.bag_deposited(aktarılanlar)` yayılır.
  - Depoya sığmayan kısım çantada kalır. Oyuncu yerleşimde kaldıkça, yer açıldığında kalan da aktarılır.
  - Boş aktarımda sinyal yayılmaz.
- **Toplama** (`resource_pickup.gd`):
  - Kaynak etkileşen aktörün çantasına girer.
  - Çanta doluyken nesne seçili kalır, böylece istem görünür. İstem "Çanta dolu" olur. Kullan'a basmak bir şey vermez.
  - Çantaya kısmen sığarsa sığan kısım alınır. Kalan, aynı kullanımda bekler (`taken`, kayda girer). İstem kalan miktarı gösterir.
  - Çantası olmayan bir aktör (ör. `interact(null)` çağıran eski testler) kaynağı doğrudan stoğa ekler. Bu geriye uyumluluk içindir.
- **Kayıt:** oyuncunun kayıt verisine `bag` eklendi (`{"wood": 5}`).
  - 1.0.0 kaydında alan yoksa çanta boş başlar.
  - Bilinmeyen türler ve eksi değerler atılır.
  - Pickup kaydına `taken` eklendi. Eski kayıtta 0 sayılır.

**Stoğa doğrudan giden yollar (çantayı atlar):**

| Yol | Dosya |
|---|---|
| Görev ödülleri | `quest_manager.gd` `_apply_rewards` |
| Terk edilmiş depo (cache) | `supply_cache.gd` |
| Üretim binaları (çiftlik vb.) | `production_building.gd` |
| Hastane ilacı | `hospital.gd` |
| İnşa iptali iadesi | `build_site.gd` |
| Araştırma iptali iadesi | `research_manager.gd` |
| Engel iadesi | `region_obstacle.gd` |
| Araç onarımı iadesi | `vehicle.gd` |
| Bench | `bench.gd` |

Hikâye (`story_point.gd`) kaynak vermez, yalnızca harcar.

**Çantaya giden tek yol:** `ResourcePickup`. Gündüz karşılaşmalarının (L, `encounter_point.gd`) ödülleri de `ResourcePickup` olarak düştüğü için onlar da çantaya girer.

### 3. Görev ve ipucu uyumu
- `quest_manager.gd`, `collect` hedefini `EventBus.resource_changed` ile ve depodaki miktara (`ResourceManager.get_amount`) bakarak sayar.
- Çantadaki kaynak stokta olmadığı için sayılmaz. Depoya teslimde `ResourceManager.add` → `resource_changed` zinciri hedefi ilerletir.
- **`scripts/quests/` içinde değişiklik gerekmedi.** Tek `collect` görevi `yan_kis_hazirligi` ("Depoda 60 yiyecek biriktir"); metni zaten depodan söz ediyor.
- Toplama ipucu: ilk kez çantaya bir şey girince joystick yanında bir kez "Topladıkların çantaya girer; yerleşime dönünce depoya geçer." gösterilir.
  - Kimlik `bag`, `Settings.hints_seen` içinde tutulur. Ayarlar'daki "İpuçlarını sıfırla" ile yeniden çıkar.
- Bölüm 1 ipucu listesi (`scripts/ui/menu/hint_overlay.gd`) X1/W'nin dosyası olduğu için ona dokunmadım. B1 için öneri aşağıda.

### 4. Dokunmatik göstergeler
- `scripts/ui/touch_controls/player_gauges.gd` (`PlayerGauges`, `TouchControls/PlayerGauges`):
  - Joystick'in sağında, alt kenara hizalı durur. Yerleşimi `TouchControls.layout()` kurar, bu yüzden güvenli alana uyar.
  - **Dayanıklılık halkası:** tepeden saat yönünde dolar. Normalde lamba sarısı, doluyken yeşil. Tükenince kırmızı olur ve %25'e dolana kadar kırmızı kalır.
  - **Çanta:** halkanın içinde sade bir çanta simgesi var; dolulukla simgenin içi dolar. Altında "12/20" yazar: %80'den sonra uyarı rengi, doluyken kırmızı.
  - Kısa bildirimler göstergenin sağında çıkar: "Çanta dolu", "Depoya aktarıldı" ve ilk toplama ipucu.
- Renkler ve yazı X1'in `UiStyle` paletinden alındı.

### 5. Fener
- `scripts/player/player_lantern.gd` (`PlayerLantern extends NightLight`, oyuncu sahnesinde `Lantern`, yarıçap 130):
  - Mevcut gece ışığı yöntemini kullanır: karanlıkla parlar, kaliteye uyar, düşük kalitede kapanır.
  - `Equipment.has(&"fener")` ise tam karanlıkta enerjisi 0,9 olur, değilse 0.
  - Sahiplik `equipment_found` ile ve 0,5 sn'lik denetimle izlenir. Böylece kayıt yüklemesi de yakalanır.
- S'nin küçük oyuncu ışığı (`DayNightVisual`, yarıçap 56) olduğu gibi kalır.

### 6. Bot sürücüsü (`tools/sim/sim_story.gd`)
- Değişiklik yapmadım; gerekmiyor. Bot her adımda stoğu doğrudan dolduruyor (`ResourceManager.add(k, free_space)`) ve pickup kullanmıyor. `sim_denge.gd` de pickup kullanmıyor.
- Bot ileride toplama ve teslim sınayacaksa izlenecek akış:
  1. Pickup'a ışınlan, çanta dolana kadar `pickup.interact(pl)` çağır (`pl.bag.is_full()`).
  2. Yerleşime dön (`|x| <= 350`).
  3. En az 0,25 sn bekle ya da doğrudan `pl.bag.deposit()` çağır.
  4. `bag_deposited` olayını günlüğe yaz.

## Nasıl test edildi
- `tools/check.sh`: TEMİZ.
- `tools/test.sh`: TOPLAM TEMİZ.
- Yeni `tests/test_oyuncu2.gd` şunları sınar:
  - Koşu hızı ×1,6. Dayanıklılık saniyede 20 azalıyor, 12 doluyor. Dururken koşu yok.
  - Tükenince 2 sn bekleme; bekleme bitince yeniden koşu.
  - Joystick %90 ve %86'da koşu, %80'de yürüyüş, bırakınca koşu yok.
  - Sağlam Botlar (+40 → 140) ve Büyük Çanta (+10 → 30). Ekipman gidince 100 ve 20'ye dönüş.
  - Pickup çantaya giriyor, stoğa girmiyor. 20'de doluyor; "Çanta dolu" istemi çıkıyor, dolu çantayla toplanamıyor. Kısmi sığma çalışıyor. Çantasız aktör stoğa ekliyor.
  - Yerleşim sınırı doğru. Dışarıda boşalmıyor, içeride boşalıyor; `bag_deposited` içeriği doğru. Depo doluyken artan çantada kalıyor. Oyuncunun fizik adımı da boşaltıyor.
  - Cache ödülü ve görev ödülü çantayı atlıyor.
  - `collect` görevi çantadayken ilerlemiyor, teslimde tamamlanıyor.
  - Kayıt JSON üzerinden geri geliyor. 1.0.0 kaydı açılıyor, çanta boş. Geçersiz alanlar atılıyor. Pickup `taken` kaydı ve eski pickup kaydı çalışıyor.
  - Göstergeler joystick'in sağında ve ekranda. Halka oranı ve tükenme uyarısı doğru. "12/20" metni, "Çanta dolu" ve "Depoya aktarıldı" bildirimleri çıkıyor.
  - Fener yokken ışık yok; varken gece parlıyor, gündüz sönük; ekipman gidince ışık kalkıyor.
- Ekran görüntüleri (xvfb, 1280x720), `docs/bolumler/A3-ekran/` içinde:
  - `01_kosu_dayaniklilik.png`: koşarken azalan halka, joystick eşik çentikleri parlıyor.
  - `02_canta_dolu.png`: 20/20 kırmızı, "Çanta dolu" bildirimi ve istemi.
  - `03_canta_ipucu.png`: ilk toplama ipucu, 4/20.

### Güncellenen mevcut testler (davranış değişikliği)
- `tests/test_gorsel.gd` (S'nin testi):
  - Önceden "oyuncu 110 px/sn → `run`" bekleniyordu. Artık 110 px/sn tam yürüyüş, `walk` oynar.
  - `run` için koşu hızı (`speed × run_multiplier` = 176) denetleniyor.
- `tests/test_insa.gd` değişmedi. `pickup.interact(null)` çağırdığı için çantasız aktör yoluyla hâlâ stoğa ekliyor.
- **Asıl davranış değişikliği:** oyuncu topladığında kaynak artık doğrudan stoğa girmiyor; çantaya giriyor ve yerleşimde depoya geçiyor.

## Sahiplik dışı değişiklikler (koordinatör onayı)
- `locale/en_ui.po`: 3 yeni anahtarın İngilizcesi eklendi: "Çanta dolu", "Depoya aktarıldı" ve toplama ipucu.
  - Neden: `test_dil_arayuz` eksik anahtarda başarısız oluyor. İzin listesi henüz yok.
  - B1 metinleri yeniden düzenleyebilir.
- `tests/test_gorsel.gd`: yukarıdaki uyarlama.
- `docs/bolumler/A3-ekran/*.png`: rapor ekran görüntüleri.

## Çekirdek değişiklik istekleri
Yok. `EventBus` sinyalleri hazırdı ve kullanıldı; `ResourceManager` ile `Equipment` API'si yeterli.

## Diğer bölümlerin bilmesi gerekenler
- **Sinyaller:**
  - `player_stamina_changed(value, max)`.
  - `bag_changed(contents: {StringName: int}, capacity)`.
  - `bag_deposited(contents)`: yalnızca gerçekten aktarım olunca yayılır.
- **Düğümler:** `Player/Stamina` (`PlayerStamina`), `Player/Bag` (`PlayerBag`), `Player/Lantern` (`PlayerLantern`), `TouchControls/PlayerGauges`. Bulmak için `PlayerBag.of(player)`, `PlayerStamina.of(player)`.
- **A4:**
  - Ekipman kimlikleri `fener` (has), `stamina_max` ve `bag_capacity` (bonuses) okunuyor.
  - Gizli oda kaynak ödülleri, KARARLAR 59'a göre doğrudan `ResourceManager.add` ile verilmeli (çantayı atlar).
- **B1:**
  - HUD, `bag_deposited` için "Depoya: +6 odun" gibi bir bildirim gösterebilir. Şimdilik yalnızca dokunmatik göstergede "Depoya aktarıldı" var.
  - `hint_overlay.gd` listesine çanta ipucu eklenebilir. Öneri: `[&"bag", "Topladıkların çantaya girer; yerleşime dönünce depoya geçer."]`. Eklenirse göstergedeki tek seferlik ipucu kaldırılmalı ya da aynı `bag` kimliği kullanılmalı (`Settings.hints_seen`), çift gösterilmesin.
  - Yeni metinlerin çevirisi gözden geçirilmeli.
- **B3:** Denge değerleri `@export` olarak duruyor:
  - `Player`: `run_threshold`, `run_multiplier`.
  - `Stamina`: `base_max`, `drain_per_sec`, `regen_per_sec`, `exhaust_cooldown`.
  - `Bag`: `base_capacity`, `settlement_half_width`, `deposit_interval`.
  - `Lantern`: `lantern_energy`, `radius`.
- **Koordinatör (bot):** bkz. 6. madde.

## Bilinen eksikler
- Dayanıklılık kayda girmez; yüklemede dolu başlar.
- Dolu çantayla Kullan'a basınca ses ya da titreşim yok; yalnızca istem ve bildirim var.
- Koşunun ayrı bir ses ya da efekti yok.
- Göstergelerin gerçek cihazda dokunuş ve okunurluk denemesi yapılmadı. Düzen 640x360 ölçeğine göre tasarlandı; testlerde varsayılan pencerede denetlendi.

## Onay bekleyen kararlar
1. **Yerleşim alanı:** `|x| <= 350`, yani duvar inşa noktaları arası. Duvar kurulmamış olsa da geçerli.
2. **Kısmi toplama:** çantaya sığan kadar alınır, kalan aynı pickup'ta bekler. Kaynak kaybolmaz.
3. **Dolu çantada istem:** pickup seçili kalır ve istem "Çanta dolu" olur. Seçimden düşseydi oyuncu nedenini göremezdi.
4. **Bekleme sırasında dolma:** tükenme sonrası 2 sn'lik beklemede dayanıklılık dolmaya devam eder.
5. **Koşu animasyonu eşiği:** 125 px/sn. Tam itilmiş yürüyüş artık `walk`.
6. **Karşılaşma ödülleri:** gündüz karşılaşmalarından düşen pickup'lar çantaya girer, çünkü haritadan toplanırlar.
7. **Gece aktarımı:** çanta gece de yerleşimde boşalır.
8. **Çantasız aktör:** çantası olmayan aktör pickup'ı doğrudan stoğa ekler. Bu geriye uyumluluk ve testler içindir; oyunda yalnızca oyuncu toplar.
9. **Fener değerleri:** yarıçap 130, enerji 0,9. Mevcut küçük oyuncu ışığına ek olarak çalışır.
10. **Tek seferlik çanta ipucu:** dokunmatik göstergede gösteriliyor, çünkü ipucu listesi başka bölümün dosyasında.
