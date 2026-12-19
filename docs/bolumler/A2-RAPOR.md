# A2. Binalar ve Nüfus: Rapor

Dal: `bolum/binalar2`. Durum: tamam. `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (bütün testler). **Android cihazda denenmedi.**

## Ne yapıldı

### 1. Yedi yeni bina (`data/buildings/*.tres`, `scenes/buildings/*.tscn`, `scripts/buildings/`)
Hepsi mevcut bina sistemini kullanıyor: maliyet, iş, seviye (`BuildingLevel`), araştırma şartı, `builder_role`, kilit modeli.

| Bina (kimlik) | Sınıf | Seviye | Ne yapar |
|---|---|---|---|
| Kışla (`barracks`) | `Barracks` | 2 | İşçi→asker çevirme şartı. Asker hasarı +%10 (Sv.2 +%20). |
| Odun Atölyesi (`wood_workshop`) | `Workshop` | 3 | 1 işçi yuvası; biriken iş partisi başına 2 odun, gün doğumunda teslim. |
| Metal Atölyesi (`metal_workshop`) | `Workshop` | 3 | Aynı model; parti başına 1 metal. |
| İlaç Deposu (`medicine_depot`) | `CapacityBuilding` | 2 | İlaç kapasitesi +15 (Sv.2 +30). |
| Tamir İstasyonu (`repair_station`) | `RepairStation` | 2 | Mühendis kurar. Gündüz bütün hasarlı binaları bina başına 1,5 can/sn onarır (Sv.2 ×1,6), `repair_speed` ile çarpılır. |
| Jeneratör (`generator`) | `Generator` | 2 | `jenerator` araştırması ister, mühendis kurar. Günde 2 yakıt; çalışırken atölyelere +%15 (Sv.2 +%25), projektörler ve pencere ışığı yanar. |
| Karargâh (`headquarters`) | `Headquarters` | 3 | Yeni oyunda Sv.1 kurulu gelir; seviyesi `Settlement.set_hq_level` ile nüfus sınırını belirler (10/16/24). |

Ortak eklemeler:
- `BuildingData`: `generator_boost`, `effect_value`, `effect_radius`, `upkeep`, `capacity_bonus`, `effect_at(level)`.
- `BuildingLevel.effect_mult`.
- `BuildSite.prebuilt_level`: Karargâh noktası boşsa yeni oyunda bina bu seviyede kurulur. Kayıt yüklenirse kayıttaki durum geçerli.
- `ProductionBuilding._on_batch_done()` kancası (davranış aynı). `production_multiplier()` artık `generator_boost` binalarda Jeneratör çarpanını da katıyor.

**Atölye modeli:** Çiftlik modeli korunuyor (PRODUCE işi, `work_per_batch`, seviye × `production_speed` × Jeneratör). Tek fark, biten partilerin `pending` olarak beklemesi ve `day_started`'da stoğa geçmesi. Teslim gün başına bir kez yapılıyor (`last_delivery_day` kayıtta, yüklemede yinelenmiyor). Depo doluysa sığmayan kısım bekliyor; 12 partiden fazlası birikirse üretim duruyor.

**Kışla şartı:** Çevirme yolu `UnitManager.can_change_role` (`scripts/ai/units/unit_manager.gd`). Oraya 2 satırlık bir denetim eklendi: `Barracks.soldier_training_allowed(tree)`.
- Kışla kuruluysa çevirme serbest.
- Sahnede Kışla inşa noktası yoksa da serbest. Bu durum birlik birim testleri ve bench için; bu sayede `test_birlik*` değişmedi.
- Var olan askerlere dokunulmuyor (eski kayıtta Kışla yoksa askerler korunur).

**Kışla hasar çarpanı (yöntem):** `TechManager.add` kullanılmadı. `Barracks.DamageSource` (RefCounted) bir kez `TechManager.register_source` ile kaydediliyor. `source_modifier(&"soldier_damage")` her okumada sahnedeki Kışla'dan `1 + effect_at(level)` hesaplıyor.
- `TechManager.clear()` yalnız araştırma çarpanlarını sildiği için araştırma kaydı yeniden kurulsa da bonus kaybolmuyor.
- Kışla kurulunca, yıkılınca ya da seviyesi değişince `TechManager.notify_changed([soldier_damage])` çağrılıyor. `Unit` saldırı değerini kendisi yeniliyor; birlik koduna dokunulmadı.

### 2. Jeneratör birleştirmesi (tek model)
**Seçilen model: bakım ve etki binada.**
- `data/research/jenerator.tres`: `effects` ve `upkeep` kaldırıldı, `unlocks_building = generator` eklendi, açıklama güncellendi. Araştırma artık yalnız Jeneratör binasının inşa şartı.
- Yakıt yalnız `Generator.pay_upkeep(day)` içinde harcanıyor:
  - gün başına bir kez,
  - yeni kurulunca o günün bedeli,
  - yakıt yoksa durur; yakıt gelince bedeli ödeyip yeniden çalışır,
  - kayıttan kurulurken harcamaz.
- `ResearchManager`'ın genel bakım mekanizması yerinde duruyor, ama artık bakımlı araştırma yok.
- **Denge farkı:** eski araştırma `build_speed` ×1,15 ve küresel `production_speed` ×1,15 veriyordu. Yeni bina yalnız atölyeleri hızlandırıyor:
  - Odun, Metal ve Mühimmat Atölyesi (`generator_boost`).
  - Çiftlik ve inşaat hızı etkilenmiyor.

### 3. Nüfus sınırı (KARARLAR 63)
- `survivor.gd`:
  - `is_story_character()` (varsayılan false) ve `has_room()` eklendi.
  - Sınır doluyken istem "Yer yok: Karargâh'ı geliştir" oluyor; etkileşim bir şey yapmıyor.
- `story_survivor.gd`: `is_story_character()` true döner. Kemal, Leyla, Selim ve Erdem (`StorySurvivor` alanları) sınırı aşar.
- `UnitManager.rescue()` doğrudan çağrıldığında sınır uygulanmıyor. Bu yalnız testler ve hikâye yolları için.
- Karargâh nüfus sınırını kurulunca, seviye değişince, yüklemede (bina yeniden kurulunca) ve yıkılınca (0 → `no_hq_cap` 10) bildiriyor.
- **1.0.0 kayıtları:** kayıtta `build_site:Headquarters` yoksa hazır kurulu Karargâh (Sv.1) kalıyor; `Settlement` sınırı 10.

### 4. Görseller (Pixelbolt 0.26.0, V2/X2 zinciri)
- Yeni dosya `tools/art/bina_binalar2.mjs`: yedi binanın çizimi.
- `tools/art/bina_tarif.mjs`:
  - yeni listeyi içe aktarıyor;
  - seviye görünümleri artık `2..levels` döngüsüyle üretiliyor (2 seviyeli binalarda yalnız `idle_2`).
  - Mevcut tarifler bayt bayt aynı kaldı (yeniden üretilip denendi).
- Her bina için şunlar üretildi:
  - `construction` (4 kare), `idle` (+ `idle_2`/`idle_3`), `damaged`, `destroyed` (Pixelbolt `bodies` fiziğiyle çöküş);
  - X2 ışık katmanı `<id>_light.png` / `<id>_light_frames.tres`.
- Döngülü idle'lar:
  - Odun Atölyesi: dönen testere ve talaş.
  - Metal Atölyesi: ocak ateşi ve duman.
  - Tamir İstasyonu: kaynak kıvılcımı.
  - Jeneratör: gösterge lambası ve egzoz.
- Yönetim ekranı ikonları (16x16, X1 paleti): `art/pixelbolt/buildings/icons_a2.icons.json` → `assets/ui/icon_bld_<id>.png`. `build_bina.sh` içinde `icons` kimliğiyle üretiliyor. Bunlar olmadan `test_cila_arayuz` kırılıyordu.
- Yeniden üretim:

  ```
  tools/art/build_bina.sh --tarif barracks wood_workshop metal_workshop medicine_depot repair_station generator headquarters icons
  ```

- Önizlemeler `art/onizleme/buildings/<id>.png` (+ GIF'ler) ve `art/onizleme/ui/icons_a2_8x.png`.

### 5. Yerleşim (`test_map` → `BuildSites`)
Yedi bina mevcut duvarların (±350) içine sığmadığı için duvarlar dışarı alındı ve üç nokta kaydırıldı.

| Nokta | x |
|---|---|
| WallLeft | **-640** (eski -350) |
| MetalWorkshop | -545 |
| MedicineDepot | -440 |
| WoodWorkshop | -380 |
| Storage, ResearchDesk, Tower, Farm | -250, -185, -120, -40 (değişmedi) |
| Headquarters | 85 (kamp ateşinin yanında, `prebuilt_level = 1`) |
| Barracks | 180 |
| EngineeringWorkshop | **280** (eski 70) |
| AmmoWorkshop | **365** (eski 170) |
| Hospital | **465** (eski 270) |
| Generator | 555 |
| RepairStation | 625 |
| WallRight | **700** (eski 350) |

- Nokta merkezleri arası en az 48 px. Bina sprite'ları birbiriyle çakışmıyor.
- Noktalar şu nesnelerin etkileşim alanlarından uzak: araç (-300), tabela (15), belge (-480), odun (-600) ve depo (520) toplanabilirleri.
- Kayıtlar düğüm adıyla tutulduğu için konum değişikliği kayıtları bozmuyor.

## Nasıl test edildi
`tests/test_binalar2.gd` (TEMİZ):
- **Veri:** veri, kareler, seviye görünümleri, ışık katmanı, ikon.
- **Her bina:** inşa edilir ve en üst seviyeye yükseltilir.
- **Atölye:**
  - parti gün doğumunu bekler; teslim bir kez yapılır;
  - `production_speed` ve seviye çarpanı uygulanır;
  - Metal Atölyesi metal üretir;
  - kayıt geri gelir.
- **Jeneratör:**
  - kurulunca 2 yakıt;
  - gün doğumunda **yalnız 2** yakıt (araştırma ayrıca harcamaz); aynı gün ikinci harcama yok;
  - atölye +%15, çiftlik etkilenmez;
  - yakıt bitince durur ve ışıklar söner; yakıt gelince yeniden çalışır;
  - Sv.2 +%25; kayıttan kurulunca yakıt harcamaz.
- **Tamir İstasyonu:** 1,5 can/sn, `repair_speed` okunur, azami canı aşmaz, gece onarmaz, gündüz kendiliğinden onarır.
- **İlaç Deposu:** +15 / +30 kapasite; yıkılınca kapasite geri döner.
- **Kışla:**
  - Kışla yokken çevirme yok, var olan asker korunur;
  - kurulunca çevirme serbest ve hasar ×1,1; Sv.2'de ×1,2;
  - araştırmayla çarpılır; `TechManager.clear()` bonusu silmez;
  - yıkılınca bonus gider, askerler kalır.
- **Nüfus:**
  - Karargâh hazır kurulu, sınır 10;
  - sınır doluyken normal kurtarma engellenir ve istem doğru;
  - hikâye karakteri (StorySurvivor, `leyla`) sınırı aşar;
  - Sv.2'de 16 (yer açılınca kurtarılır), Sv.3'te 24.
- **test_map:**
  - yedi nokta duvarların içinde ve çakışmasız; Karargâh ve Kışla merkeze yakın;
  - yeni oyunda Karargâh Sv.1; haritada Kışla şartı geçerli;
  - kayıt→yükleme sonrası Karargâh Sv.2, Kışla Sv.2 ve bonusu, atölyenin bekleyen ürünü geri geliyor;
  - Karargâh noktası ve settlement olmayan (1.0.0 biçimi) kayıtta Karargâh Sv.1 ekleniyor.

**Ekran görüntüleri** (Xvfb, 1280x720, arayüz gizli; geçici betik repoya eklenmedi): `art/onizleme/oyun_ici/a2_{gunduz,gece}_{sol,sag}.png`.
- Gündüz: binalar ve seviye görünümleri.
- Gece: pencere ışıkları ve çalışan Jeneratörün projektörleri.

**Android cihazda denenmedi.**

## Bilinen eksikler
- Yönetim ekranında yeni binaların üretim bilgisi ve "Kışla gerekli" nedeni yok. Rol düğmesi yalnız pasif görünüyor. Bu iş B1'in.
- Tamir İstasyonu alanı sınırsız (`effect_radius = 0`); sırayla değil, bütün hasarlı binaları aynı anda onarıyor.
- Bot sürücüsü (`tools/sim/sim_story.gd`) Kışla kurmuyor. Bu hâliyle işçiyi askere çeviremez; koordinatör güncellemeli.
- Atölye üretimi yalnız gün doğumunda stoğa geçiyor; gün içinde HUD'da birikimi gösteren bir şey yok.

## Onay bekleyen kararlar
1. **Duvarlar genişletildi:** WallLeft -640, WallRight 700 (eski ±350). Ayrıca Mühendislik Atölyesi, Mühimmat Atölyesi ve Hastane sağa kaydırıldı. Yedi bina başka türlü çakışmadan sığmıyordu. Savunma geometrisi değişti (zombiler duvara daha erken varır, lambalar ±320'de iç tarafta kalır). B3 bot denemesinde bakmalı.
2. **Jeneratör tek model binada:** araştırmanın küresel `build_speed`/`production_speed` ×1,15 etkisi kalktı; yerine yalnız atölyelere +%15 geliyor.
3. **Kilit yok:** Kışla dahil hiçbir yeni noktada X2 bölüm kilidi yok. Kışla `bolum2_tamam` ile kilitlenirse 2. bölüme kadar hiç asker yetiştirilemezdi.
   - Kışla ucuz tutuldu: 12 odun, 2 metal.
   - İstenirse kilit `test_map` noktasına `required_flag` olarak eklenir.
4. **Sayılar** (başlangıç tahmini, `data/buildings/`):
   - Kışla: 12 odun, 2 metal; Sv.2 16 odun, 10 metal.
   - Odun Atölyesi: 20 iş → 2 odun. Metal Atölyesi: 30 iş → 1 metal. İkisi de Sv.3 için `seri_uretim` ister.
   - İlaç Deposu: +15 ilaç kapasitesi.
   - Tamir İstasyonu: 1,5 can/sn.
   - Jeneratör: 8 odun, 10 metal, günde 2 yakıt.
   - Karargâh: Sv.2 30 odun, 15 metal; Sv.3 45 odun, 30 metal. Yıkılırsa yeniden kurulumu 25 odun, 10 metal.
5. **Yakıt bitince:** Jeneratör gün içinde yakıt gelirse bedeli ödeyip hemen yeniden çalışıyor (gün doğumunu beklemiyor).
6. **Kışla şartı yalnız Kışla noktası olan sahnelerde** geçerli (birim testleri ve bench etkilenmez).
7. **Görsel ve metin taslakları:** bina çizimleri, ikonlar, "Yer yok: Karargâh'ı geliştir" ve İngilizce karşılıkları.

## Başka bölümlerin dosyalarında yapılan değişiklikler
- `scripts/ai/units/unit_manager.gd` (A1): `can_change_role` içinde 2 satırlık Kışla denetimi. Görev tanımı "çevirme yolunu bul ve Kışla şartına bağla" diyordu. A1 aynı fonksiyona dokunursa küçük birleştirme çakışması çıkabilir.
- `scripts/ai/units/survivor.gd` ve `story_survivor.gd`: yalnız sınır denetimi (izinli istisna).
- `tests/test_teknoloji.gd` (N): jeneratör bakım testi yeni modele uyarlandı (araştırma yakıt harcamaz, binayı açar). Bina tarafının testi `test_binalar2`'de.
- `tests/test_kayit.gd` (F): rol değişiminden önce haritada Kışla kuruluyor (1 satır).
- `locale/en_content.po` ve `locale/en_ui.po` (B1/Y2): 6 bina adı, yeni Jeneratör araştırma açıklaması ve "Yer yok" istemi eklendi; eski açıklama çıkarıldı. Bu yapılmazsa `test_dil_*` STRICT kırılıyordu. B1 metinleri gözden geçirebilir.
- `assets/ui/icon_bld_<yeni id>.png` (X1'in klasörü): yeni bina ikonları. Kaynak benim klasörümde (`art/pixelbolt/buildings/icons_a2.icons.json`).
- `tools/art/bina_tarif.mjs`: yeni bina listesinin içe aktarılması ve seviye döngüsü (mevcut çıktı aynı).

## Çekirdek değişiklik istekleri
Yok. Kışla bonusu var olan `TechManager.register_source` API'siyle uygulandı.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni gruplar:** `barracks`, `generators`, `headquarters`, `repair_stations`, `capacity_buildings`. Atölyeler `production_buildings` grubunda.
- **Yeni sınıflar ve API:**
  - `Barracks.soldier_training_allowed(tree)`, `Barracks.damage_bonus(tree)`.
  - `Generator.is_powered(tree)`, `Generator.workshop_mult(tree)`, `Generator.powered`.
  - `Workshop.pending`, `Workshop.deliver(day)`.
  - `RepairStation.rate()`.
  - `CapacityBuilding.total_bonus(tree, type)`.
  - `Headquarters.current_level(tree)`.
  - `BuildSite.prebuilt_level`.
  - `Survivor.is_story_character()`, `Survivor.has_room()`.
- **B1:**
  - yönetim ekranında atölye üretimi (`Workshop.pending`, `get_status()`), Jeneratör durumu ve "Kışla gerekli" nedeni;
  - HUD nüfus/sınır için `Settlement.population()`/`population_cap()` ve `population_cap_changed`.
- **A3:** yerleşim alanı (duvarların içi) artık x ∈ [-640, 700]. Çanta teslimi sabit ±350 kullanıyorsa güncellenmeli; duvar noktalarından okunması önerilir.
- **Koordinatör:**
  - `sim_story.gd` bot sürücüsü işçi→asker için önce Kışla kurmalı.
  - `vehicle.gd` içindeki konum yorumu (duvarlar ±350) artık eski; davranış etkilenmiyor (park -300 hâlâ duvarların içinde).
- Yeni sinyal yok; EventBus'a dokunulmadı.
