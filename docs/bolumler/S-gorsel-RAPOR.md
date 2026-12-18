# S. Görsel Entegrasyon: Rapor

Dal: `bolum/gorsel`. Durum: tamam. `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ. **Cihazda denenmedi.**

## Ne yapıldı
Varlıkların kendi betiklerine dokunmadım. Görsel mantık `scripts/visual/` altında. Sahnelere yalnızca bir `VisualComponent` ve bir sürücü düğümü eklendi. Sürücü, sahibin durumunu okur ve sinyallerini dinler. T aynı anda zombi ve birlik betiklerinde çalışabilir; çakışma olmaz.

| Dosya | Görev |
|---|---|
| `scripts/visual/visual_kit.gd` (`VisualKit`) | Kare yolu, çalışma anında kare atama (`apply_frames`), ayak hizası, animasyon süresi, inşaat karesi, kaliteye bağlı sayılar, `frames_override` (test ve deneme için) |
| `scripts/visual/character_animator.gd` (`CharacterAnimator`, düğüm adı `Animator`) | Oyuncu, birlik ve zombi: durum → animasyon, yön, rol/tür → kare dosyası, ceset, ekran dışında durma |
| `scripts/visual/building_visual.gd` (`BuildingVisual`) | Bina: idle / idle_2 / idle_3 / damaged, yıkılınca enkaz ve toz, gece ışıkları |
| `scripts/visual/build_site_visual.gd` (`BuildSiteVisual`, `SiteVisual`) | İnşa noktası: `construction` karesi ilerlemeye göre, toz |
| `scripts/visual/prop_visual.gd` (`PropVisual`) | Nesneler: tek kare `idle`, depoda açılınca `open` |
| `scripts/visual/fx.gd` (`Fx`) | Efektler: namlu ışığı, kan, toz, kıvılcım, tükürük, kükreme, ceset/enkaz |
| `scripts/visual/night_light.gd` (`NightLight`) | Gece ışığı (`PointLight2D`), kaliteye bağlı |
| `scripts/visual/day_night_visual.gd` (`DayNightVisual`) | CanvasModulate ve gökyüzü renk geçişi, ışıklara karanlık düzeyi, oyuncu gece ışığı |
| `scripts/visual/flame.gd` | Ateş yer tutucusunun titremesi |
| `scenes/effects/campfire.tscn`, `lamp_post.tscn`, `light_gradient.tres` | Kamp ateşi, lamba direği, ışık dokusu |
| `scenes/world/regions/region_background.gd` | Doku katmanları (`environment/<bölge>/layer_<n>.png`) ve kaliteye bağlı katman sayısı |

### 1. Karakter animasyonları
- Oyuncu, birlik ve zombi sahnelerine `VisualComponent` ve `Animator` eklendi.
- Eşleme:
  - **Hareket:** yürüme `walk`. Hız `run_speed` üstündeyse `run`; `run` yoksa `walk`.
  - **Birlik durumları:** `WORKING` → `work`. Dururken `DEFENDING`/`FIGHTING` → `defend`, `INJURED` → `injured`.
  - **Saldırı:** `AttackComponent.attacked/fired` → animasyon süresince `attack`.
  - **Hasar:** zombi `hit`, oyuncu `injured` (0,35 sn); hepsinde 0,08 sn kırmızı parlama ve kan.
  - **Ölüm:** zombi ve birlikte ceset (aşağıda). Oyuncu silinmez; `death` son karede kalır.
- Yön `face()`: hedef varsa hedefe, yoksa hareket yönüne. Duvara dayanan zombi (yer değiştirmiyor) yürüme oynatmaz.
- Kare dosyası:
  - Birlikte role göre seçilir (`units/<rol>`); rol değişince yeni dosyaya geçer.
  - Zombide `stats.id`'ye göre seçilir (`zombies/<id>`); tek zombi sahnesi beş türü de karşılar.
  - Dosya yoksa yer tutucu geri gelir.
- **Ölüm:** düğüm eskisi gibi silinir; animasyonu ondan bağımsız bir ceset sprite'ı oynatır (`Fx.remains`): death + 1,2 sn bekleme + 0,4 sn solma. Gerekçe aşağıda, karar 1.
- Ekran dışındaki karakterin sprite'ı durur ve animasyon hesabı atlanır (Art Bible 9).

### 2. Binalar
- **İnşa noktası:** BUILDING durumunda binanın kare dosyasındaki `construction` animasyonu ilerlemeye göre karesinde durur (4 kare: %0-25-50-75). İnşaat başında ve her %25'te toz çıkar.
- **Bina görünümü:**
  - Seviye 1 `idle`, seviye 2 `idle_2`, seviye 3 `idle_3` (yoksa bir alt seviye).
  - Can %50 altında `damaged`; onarılınca geri döner.
  - Bina tamamlanınca toz çıkar.
- **Yıkım:** bina eskisi gibi hemen silinir. Yerinde 3 sn `destroyed` enkazı ve toz kalır. Kare yoksa yer tutucu taş yığını kalır.
- Kare dosyası yüklüyse binanın bütün yer tutucu `ColorRect`/`Polygon2D` parçaları gizlenir.

### 3. Parallax
- Kaynak: `assets/environment/<bölge>/layer_<n>.png`.
  - `layer_0`: gökyüzü, kameraya sabit.
  - `layer_1..`: uzaktan yakına, hızlar 0,10 / 0,30 / 0,60 / 0,80.
- Doku alt kenarı zemindir. Yatayda doku genişliğinde tekrar eder, bölge sınırına kırpılır, konumlar tam sayıdır.
- Doku yoksa mevcut çizim kalır.
- Görünen parallax katmanı: düşük 1, orta 2, yüksek hepsi. Önce uzak katmanlar çizilir. Gökyüzü her kalitede çizilir.

### 4. Gündüz/gece
- `DayNightVisual` (`test_map → Visuals/DayNight`), saate göre CanvasModulate ve gökyüzünü ayarlar.
- Renkler Art Bible 3.2'den:

| Saat | 05:24 | 06:00 | 07:12-17:36 | 19:12 | 20:36 |
|---|---|---|---|---|---|
| Evre | gece | şafak | gün | akşam | gece |
| Modulate | `#5f73b5` | `#c8d2e8` | `#ffffff` | `#ffc9a0` | `#5f73b5` |
| Gökyüzü | `#2e3f7a` | `#8a4a6a` | `#6fa8c8` | `#d9744a` | `#2e3f7a` |

- Final gecesi tutmasında (`night_hold`) hava gece kalır.
- Işıklar:
  - Kamp ateşi x = 16; lambalar x = ±320 (`Visuals/Lights`).
  - Gözetleme kulesi feneri, atölyeler, hastane ve araştırma masası.
  - Oyuncunun çevresinde küçük ışık.
- Işıklar karanlık arttıkça yanar. Düşük kalitede kapalı, ortada gölgesiz, yüksekte gölgeli. Şu an gölge düşüren `LightOccluder2D` yok.
- Gece okunabilirliği:
  - Orta ve yüksek kalitede oyuncu ışığı yanar.
  - Düşük kalitede ışık olmadığı için gece rengi %35 açılır.
  - Etkileşim istemi E/R arayüzünde (CanvasLayer); renk filtresinden etkilenmez.
- Masaüstünde ekran görüntüsüyle kontrol edildi (gündüz, akşam, gece, düşük kalite gece).

### 5. Efektler
`CPUParticles2D` kullanıldı: gl_compatibility ve düşük donanım için güvenli.

| Efekt | Tetikleyici |
|---|---|
| Namlu ışığı | Asker menzilli atışı (mevcut iz çizgisinin yanında); yüksek kalitede ek kıvılcım |
| Kan | Zombi (koyu yara kırmızısı) veya insan (açık kırmızı) hasar alınca ve ölünce |
| Toz | İnşaat başlangıcı ve ilerlemesi, bina tamamlanması, yıkım |
| Kıvılcım | Zombi binaya vurunca |
| Tükürük | Spitter ateş edince (ağızda) |
| Kükreme | Denek 0 kükreyince (genişleyen halka ve toz) |

- Parçacık sayısı: yüksek ×1, orta ×0,6, düşük ×0,3. Efekt başına en çok 32.
- Aynı anda en çok 3 parçacık efekti (düşük kalitede 2). Namlu ışığı bu sınıra girmez.
- Efektler `test_map → Visuals/Effects` kapsayıcısına eklenir.

### 6. Nesneler
`VisualComponent` ve `PropVisual` eklenenler:
- 6 toplanabilir kaynak
- Terk edilmiş depo (açılınca `open`)
- 5 engel (görsel `Visual` düğümünün içinde, temizlenince onunla birlikte gizlenir)
- Kurtarılmayı bekleyen hayatta kalan (`scenes/units/survivor.tscn`, kullanıcı isteğiyle sonradan eklendi): kare dosyası rolüne göre seçilir (`units/<rol>`, ör. doktor adayı `units/doctor`), `idle` oynar. Lamba sarısı etkileşim vurgusu (`Marker`) kare varken de görünür kalır. Kurtarılınca eskisi gibi gizlenir.
- Araç noktaları: hurda `vehicle_wreck`; onarılmış `vehicle` (Drive ve ReturnPoint); hedef tabelası `vehicle_sign`
- Belge ve hikâye noktası

Toplanınca ve temizlenince sahibin mevcut davranışı (gizleme) aynen sürer.

### 7. Piksel düzeni
- `snap_2d_transforms_to_pixel` zaten açık: çizimde konumlar tam piksele yuvarlanır.
- Sprite'lar nearest filtreyle çizilir. Efekt, ceset ve parallax konumları ayrıca yuvarlanır.
- Ayak hizası: `VisualComponent.offset` verilmemişse sprite `-kare_yüksekliği/2` kaydırılır. Karenin alt kenarı zemine (düğüm konumu) oturur; 48 px karede -24, 64 px'te -32.

## Koordinatör için: beklenen kare dosyaları
Her kare dosyası `assets/<kat>/<id>/<id>_frames.tres` (`SpriteFrames`) olmalı. Yoksa yer tutucu görünür.
- Kare dosyasında olmayan animasyon yedeğe düşer: run → walk, idle_3 → idle_2 → idle, defend/work/injured → idle.
- Bütün çizimler sağa bakar; sola bakış `flip_h` ile yapılır.
- Karenin son satırı ayak tabanıdır; gövde yatayda ortadadır.
- `VisualComponent.offset`'i boş bırakın: hizayı kare yüksekliğinden kendisi hesaplar.

### Karakterler (kare, FPS ve döngü Art Bible 5'e göre)
| Dosya | Kare | Animasyonlar |
|---|---|---|
| `characters/player/player_frames.tres` | 48x48 | idle, walk, run, interact, injured, death |
| `units/worker/worker_frames.tres` | 48x48 | idle, walk, work, attack, defend, injured, death |
| `units/soldier/soldier_frames.tres` | 48x48 | aynı (attack = atış) |
| `units/doctor/doctor_frames.tres` | 48x48 | aynı (work = tedavi) |
| `units/engineer/engineer_frames.tres` | 48x48 | aynı (work = tamir) |
| `zombies/walker/walker_frames.tres` | 48x48 | idle, walk, attack, hit, death (run yok) |
| `zombies/runner/runner_frames.tres` | 48x48 | idle, walk, run, attack, hit, death |
| `zombies/brute/brute_frames.tres` | 64x64 | idle, walk, run, attack, hit, death |
| `zombies/spitter/spitter_frames.tres` | 48x48 | idle, walk, attack (tükürme), hit, death |
| `zombies/denek0/denek0_frames.tres` | 64x64 (Art Bible: Special Infected) | idle, walk, run, attack (kükreme de bunu oynar), hit, death |

- `attack`, `hit`, `interact`, `injured` ve `death` döngüsüz olmalı: süreleri kare sayısı ve FPS'ten hesaplanır.
- `death` son karede kalır; ceset bu karede 1,2 sn bekler, sonra solar.
- Run eşikleri:
  - Oyuncu 82 px/sn: joystick %75'ten fazla itilince run; klavyede hep run.
  - Zombi 55 px/sn: Runner (75) koşar. Walker kükremeyle hızlansa da run'ı olmadığı için walk oynatır.
  - Birlik 100 px/sn: duvar dışındaki hızlı yürüyüş; birliklerde run yoksa walk.

### Binalar (`buildings/<BuildingData.id>/<id>_frames.tres`; boyut Art Bible 7)
Kimlikler: `wall` (16x48), `watchtower` (32x112), `storage`, `farm`, `engineering_workshop`, `ammo_workshop` (64x56 - 80x64), `hospital` (96x72), `research_desk`.

| Animasyon | Kare | Not |
|---|---|---|
| `construction` | 4 (iskele, %33, %66, bitmiş) | FPS önemsiz: ilerlemeye göre karesinde durur |
| `idle` | 1 (ya da döngülü birkaç kare) | Seviye 1 |
| `idle_2`, `idle_3` | 1 | Yalnızca seviyesi olan binalar |
| `damaged` | 1 | Can %50 altında |
| `destroyed` | 6 @12, döngüsüz | Enkaz; son karede 3 sn bekler, sonra solar |

Taban (karenin son satırı) zemindir. Bütün animasyonlarda kare boyutu aynı olmalı.

### Nesneler (`environment/<id>/<id>_frames.tres`, tek kare `idle`)
| Kimlik | Boyut önerisi |
|---|---|
| `wood_pickup`, `metal_pickup`, `food_pickup`, `ammo_pickup`, `medicine_pickup`, `fuel_pickup` | 16x16 (Art Bible 7: 2 kare @3 süzülme olabilir) |
| `supply_cache` | `idle` (kapalı) + `open` (açık); ~32x24 |
| `debris`, `barricade`, `broken_bridge`, `checkpoint_gate`, `locked_door` | Mevcut yer tutucu boyutunda (~32-64 genişlik) |
| `vehicle_wreck` (hurda), `vehicle` (onarılmış), `vehicle_sign` (hedef tabelası) | 64x28; tabela ~16x32 |
| `document`, `story_point` | 16x16, 16x32 |

Hayatta kalan ayrı dosya istemez: birlik kare dosyalarının (`units/<rol>`) `idle` animasyonunu kullanır.

### Parallax
`environment/<bölge>/layer_0.png` (640x360 gökyüzü, isteğe bağlı), `layer_1.png`, `layer_2.png`, `layer_3.png`: 512 px genişlikte, dikişsiz tekrar eden; yükseklikler Art Bible 8'de (160/144/128). Bölge kimlikleri: `orman, baslangic, kasaba, askeri, yeralti, hastane, sanayi, sehir, siginak`.

## Nasıl test edildi
`tests/test_gorsel.gd` (TEMİZ):
- **Sahne sözleşmesi:** her varlık sahnesinde VisualComponent, doğru `frames_path` ve sürücü var. Beş zombi türü ve dört rol için beklenen yol doğru.
- **Animasyon eşlemesi** (kodla üretilen SpriteFrames ile):
  - Zombi: walk, run, idle, attack, hit, yön. Ölünce death oynatan ceset çıkıyor; düğüm ve ceset kaldırılıyor. Run yoksa walk'a düşüyor.
  - Birlik: walk, work, defend, injured, attack. İşçi → asker kare değişimi; kare dosyası olmayan role geçince yer tutucu geri geliyor. Ceset ve kaldırma.
  - Oyuncu: walk, run, injured, interact. Ölünce death oynuyor, düğüm kalıyor.
- **Bina:** idle, idle_2, idle_3, damaged, onarım. Yıkımda destroyed enkazı; kare yokken yer tutucu enkaz. Kulede ışık var.
- **İnşaat:** karesi ilerlemeye göre (0, %50, son); boş noktada ve iptalde gizli.
- **Kalite:** parallax katman sayısı (gerçek bölge sahnesinde), ışık açık/kapalı ve gölge, parçacık sayısı, eşzamanlı efekt sınırı.
- **Gece rengi:** anahtar saatlerde renk; gece ve gündüz CanvasModulate; ışığın yanıp sönmesi; düşük kalitede açılma.
- **Hayatta kalan:** kare yolu; kare yokken yer tutucu; rolüne göre kare (doktor); etkileşim vurgusu kalır; kurtarılınca gizlenir.
- **Kare dosyası yokken** zombi, bina ve toplanabilir yer tutucuları görünür.
- **Piksel:** snap ayarı, nearest filtre, 48 ve 64 px ayak hizası.

Ek olarak Xvfb altında `test_map` açılıp gündüz, akşam, gece ve düşük kalite gece ekran görüntüleri alındı: renk geçişi ve ışıklar görünüyor. **Android cihazda denenmedi.**

## Onay bekleyen kararlar
1. **Ölüm animasyonu bağımsız cesetle:** zombi ve birlik düğümünün silinme süresini uzatmak yerine ölüm anında aynı karelerle bağımsız bir ceset sprite'ı oynatılıyor. Böylece:
   - Zombi ve birlik betikleri değişmedi (T ile çakışma yok).
   - Ölü düğüm sistemlerde (gruplar, hedefleme, nesne havuzu) daha uzun yaşamıyor.
   - Görünen sonuç aynı.
2. **Gün/gece saatleri:** şafak 05:24-07:12, akşam 17:36-20:36 (yukarıdaki tablo). Final gecesi tutmasında hava gece kalır.
3. **Düşük kalitede gece:** %35 daha açık (ışık yok, okunabilirlik için). Orta ve yüksekte oyuncu çevresinde 56 px'lik ışık var.
4. **Işık yerleri:** kamp ateşi x = 16, lambalar x = ±320 (duvarların içi). Işıklı binalar: kule feneri, atölyeler, hastane, araştırma masası.
5. **Efekt bütçesi:** aynı anda en çok 3 parçacık efekti (düşükte 2); parçacık çarpanı 1 / 0,6 / 0,3. Namlu ışığı sınırsız (tek çokgen, 0,05 sn).
6. **Hasar tepkisi:** birliklerde `hit` animasyonu yok (GDD 13.3), yalnızca kırmızı parlama. Oyuncu hasar alınca 0,35 sn `injured`.
7. **Ateş eden asker:** atışlar arasında dururken `defend` oynar.
8. **Run eşikleri:** oyuncu 82, zombi 55, birlik 100 px/sn.
9. **Düşük kalitede parallax:** en uzak katman kalır; gökyüzü dokusu her kalitede çizilir.
10. **Zamanlamalar:** bina `damaged` eşiği %50; enkaz 3 sn; ceset 1,2 sn.
11. **Nesne kimlikleri:** yukarıdaki tablo; kategori `environment`. Depo açılınca `open`.
12. **Ekran dışı:** ekran dışındaki karakter animasyonu durur.

## Çekirdek değişiklik istekleri
1. **`VisualComponent.set_frames(f: SpriteFrames)`:** çalışma anında kare değiştirme API'si (rol değişimi, tek sahnede beş zombi türü, inşa noktasındaki bina türü). Şu an `VisualKit.apply_frames` bileşenin iç alanlarını (`sprite`, `frames`, `current_anim`) doğrudan yönetiyor. API gelirse `apply_frames` ona yönlendirilebilir.
2. **`scripts/world/test_map.gd` renk kodu kaldırılmalı:** `_process` her karede CanvasModulate'i eski iki renkle ayarlıyor. `DayNightVisual` `process_priority = 100` ile ondan sonra çalışıp üzerine yazıyor; iki kod gereksiz.
3. **(İsteğe bağlı) `project.godot`:** `rendering/2d/snap/snap_2d_vertices_to_pixel=true`. Çokgen yer tutucular ve parçacıklar da tam piksele otursun.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni gruplar:**
  - `night_lights`: NightLight düğümleri.
  - `fx_particles`: etkin parçacık efektleri.
  - `fx_remains`: ceset ve enkaz.
- **Yeni sahne düğümleri:**
  - Varlık sahnelerinde `VisualComponent`; ayrıca `Animator`, `BuildingVisual` (Node2D), `SiteVisual` ya da `PropVisual`.
  - `test_map → Visuals` (`DayNight`, `Lights`, `Effects`).
  - Sahne kökünde `Visuals/Effects` yoksa efektler sahne köküne eklenir.
- **T (performans):**
  - Kendi eklediğim ışık, parçacık ve parallax katmanlarının kalite bağlantısını yaptım (`VisualKit.particle_scale/parallax_layers/lights_enabled/light_shadows`). T başka sistemleri bağlarken bunları kullanabilir.
  - Zombi nesne havuzu kurulursa ceset bağımsız olduğu için sorun çıkmaz. Ancak havuzdan dönen zombide `Animator._dead` sıfırlanmalı (gerekirse `CharacterAnimator`'a `reset()` eklerim).
- **U (ses):** efektlerle aynı anlarda ses çalınacaksa olaylar şunlar: `AttackComponent.attacked/fired`, `HealthComponent.damaged/died`, `Zombie.roared`, `EventBus.construction_started/building_completed/building_destroyed`.
- **Kare denemesi:** varlık gelmeden kodla üretilen kareleri denemek için `VisualKit.frames_override[yol] = sprite_frames`.
