# I. Ekonomi Genişlemesi: Rapor

**Dal:** `bolum/ekonomi` · **Durum:** görev tanımındaki 8 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (10 test dosyası) · **cihazda denenmedi**

## Ne yapıldı

B'nin `BuildingData` / `Building` / `BuildSite` sistemi genişletildi; yeni bir inşa sistemi yazılmadı.

| Dosya | İçerik |
|---|---|
| `scripts/buildings/building_data.gd` | Yeni alanlar: `prerequisite: BuildingData` (ön şart binası), `builder_role` (inşa işinin `required_role`'ü), üretim: `produce_type`, `produce_amount`, `work_per_batch`, `batch_input`, `worker_slots`. Yardımcılar: `is_advanced()`, `is_producer()`, `prerequisite_met(tree)`. |
| `scripts/buildings/building.gd` | `Building.exists(tree, id)`, `Building.count_of(tree, id)` (yıkılmamış binalar, `data.id` ile). |
| `scripts/buildings/build_site.gd` | Ön şart yoksa prompt `"Hastane: Mühendislik Atölyesi gerekli"`, ödeme alınmaz. İnşa işine `job.required_role = building_data.builder_role`. `debug_auto_produce` / `debug_produce_speed` bayrakları binaya aktarılır. Kayıtta bina ek verisi (`"building"`). |
| `scripts/buildings/storage.gd` | `Storage` (Building), grup `storages`. Kurulunca/çıkınca `EconomyManager`'a haber verir. `Storage.count(tree)`. |
| `scripts/buildings/production_building.gd` | `ProductionBuilding` (Building), grup `production_buildings`. Tamamlanınca `worker_slots` adet `Job.Type.PRODUCE` işi ilan eder (hedef: `WorkPoints/SlotN` Marker2D). `job.progressed` → iş birikir → `work_per_batch` dolunca girdi harcanır, ürün eklenir. Depo dolu / girdi yoksa iş birikmez. Bina gidince işleri `JobBoard.cancel` eder. Arayüz için: `get_status()` (`IDLE/WORKING/FULL/NO_INPUT`), `active_workers()`, `batch_ratio()`, `produced` sinyali, `ProductionBuilding.all(tree)`. |
| `scripts/buildings/hospital.gd` | **`Hospital`** (Building), grup **`hospitals`**. `DoctorPoint`, `BedPoint` Marker2D; `get_doctor_position()`, `get_bed_position()`, `doctor_slots()`, `Hospital.all(get_tree())`. |
| `scripts/economy/economy_config.gd` + `data/economy/economy.tres` | `EconomyConfig`: temel kapasite, depo başına artış, kişi başı yiyecek. |
| `scripts/economy/economy_manager.gd` + `scenes/systems/economy_manager.tscn` | `EconomyManager` (grup `economy_manager`, `saveable`, kimlik `"economy"`): kapasite = temel + depo sayısı × artış → `ResourceManager.set_capacity`; gün doğumunda yiyecek dağıtımı → `EventBus.food_distributed(fed, hungry)`. |
| `data/buildings/{storage,farm,engineering_workshop,ammo_workshop,hospital}.tres`, `scenes/buildings/…tscn` | Beş yeni bina (yer tutucu görseller, `collision_layer = 0`). |
| `scenes/world/test_map.tscn` → `BuildSites` | Yeni noktalar: `Storage` (-250), `Farm` (-40), `EngineeringWorkshop` (70), `AmmoWorkshop` (170), `Hospital` (270) ve `EconomyManager` düğümü (bkz. Karar 1). |
| `tests/test_ekonomi.gd` | 60+ kontrol. |

### Denge (tahmin, GDD 21; hepsi veri dosyalarında)
| Bina | Maliyet | İş | Can | Not |
|---|---|---|---|---|
| Depo | 10 odun, 4 metal | 12 | 250 | Her depo: +40 odun, +25 metal, +25 yiyecek, +50 mühimmat, +10 ilaç, +10 yakıt |
| Gıda Üretim Alanı | 8 odun | 10 | 150 | 3 yuva, 10 işçi-sn = 1 yiyecek |
| Mühendislik Atölyesi | 12 odun, 6 metal | 16 | 200 | işçi kurar; gelişmiş binaların ön şartı |
| Mühimmat Atölyesi | 8 odun, 6 metal | 14 | 180 | **gelişmiş**: atölye + mühendis; 2 yuva, 8 işçi-sn: 1 metal → 5 mühimmat |
| Hastane | 14 odun, 6 metal | 18 | 200 | **gelişmiş**: atölye + mühendis; 2 doktor yuvası (bilgi) |

Temel kapasite (depo yokken): odun 50, metal 30, yiyecek 30, mühimmat 60, ilaç 15, yakıt 15. Başlangıç kaynakları (`Balance`) bunun içinde kaldığı için **çekirdek değişiklik gerekmedi**.

### Yiyecek (KARARLAR #19)
`day_started(day)` → (ertelenmiş) `feed(day)`: gün 1 ve daha önce dağıtılmış günler atlanır (`last_fed_day`, kayıtta). Nüfus = `UnitManager.get_units().size()` (oyuncu hariç). Kişi başı 1 yiyecek; yetmezse `fed = floor(stok / 1)`, `hungry = nüfus - fed`. Erteleme sayesinde kayıt yüklenirken `DayNightManager`'ın yeniden yaydığı `day_started` ikinci kez yiyecek harcamaz.

## Nasıl test edildi
- `tests/test_ekonomi.gd`: depo kur → kapasite artar, yık → geri düşer; ön şart yokken prompt "gerekli", ödeme/iş yok; atölyeden sonra inşa başlar, iş `required_role = engineer`; sahte işçi işi alamaz, sahte mühendis alır; Hastane listesi/noktaları; çiftlik yuva kadar PRODUCE işi ilan eder, yarım partide üretim yok, 10 işçi-sn = 1 yiyecek, depo doluyken iş birikmez (`FULL`), yer açılınca sürer; `debug_auto_produce` gündüz çalışır, gece durur; metal → mühimmat, metal yokken durur (`NO_INPUT`); yiyecek: gün 1 yok, yeterli (3/0), aynı gün tekrar yok, yetersiz (1/2, `day_started` sinyaliyle); kayıt: üretim ilerlemesi, `last_fed_day`, yüklenen deponun kapasiteyi kurması, bina gidince PRODUCE işlerinin panodan kalkması.
- `tools/check.sh`, `tools/test.sh`: TEMİZ.
- Ayrıca gerçek `test_map.tscn` geçici bir betikle (repoya eklenmedi) ~1200 fizik karesi çalıştırıldı: kapasite uygulandı, Hastane atölyesiz "gerekli" dedi, D'nin işçileri Çiftlik ve Atölyeyi kurdu, Hastane `debug_auto_build` ile ilerledi, çiftlik yiyecek üretti; betik hatası yok.

## Kararlar (onay bekliyor)
1. **`EconomyManager` test haritasında `BuildSites` altında.** Bana tanınan tek ortak dosya istisnası `BuildSites` olduğu için oraya kondu. Doğru yeri `Systems/EconomyManager`; koordinatör birleştirirken taşıyabilir (yolla bulunmuyor, grup `economy_manager`).
2. **Üretim, depo dolu veya girdi yokken birikmez**; işçi yuvada durmaya devam eder ama çalışması boşa gider. (Alternatif: işi panodan çekmek. İşçilerin gidip gelmesini önlemek için böyle bırakıldı.)
3. **Yeni binalar yolu kesmez** (`collision_layer = 0`, KARARLAR #2'deki kule gibi); zombiler `buildings` grubu üzerinden hedefleyip vurabilir.
4. **Mühendislik Atölyesini işçi kurar** (mühendis şartı yok); yoksa ön şart kilitlenirdi.
5. **Ön şart yalnızca inşaatı başlatırken** bakılır. Atölye sonradan yıkılırsa yapılmakta/yapılmış gelişmiş binalar kalır.
6. **Test haritası bayrakları:** `debug_auto_produce` Farm ve AmmoWorkshop'ta açık; `debug_auto_build` yalnızca mühendis isteyen Hastane ve Mühimmat Atölyesi'nde açık (mühendis yokken başka türlü bitmezler). Diğerlerini D'nin işçileri kurar. Otomatik ilerleme yalnızca iş sahipsizken çalışır; gerçek işçiyle çift sayım olmaz.
7. **Depo yıkılınca stok kesilmez**: kapasite düşer, fazla stok kalır ama yeni ekleme olmaz (`ResourceManager` davranışı).
8. Hastanede `BedPoint` (yaralı yeri) de eklendi; J kullanmazsa zararsız.
9. Tüm maliyet/kapasite/üretim değerleri tahmin.

## Bilinen eksikler
- **Yakıt** toplanır ve depolanır (kapasitesi var) ama Aşama 5'te tüketilmez (görev tanımı gereği).
- İlaç üretimi yok (GDD'de üretim binası tanımlı değil; ilaç bölgelerden/depolardan gelir).
- Bina geliştirme/seviye yok (Aşama 6). Üretim/kapasite arayüzü yok (K).
- `ResourceManager.reset()` kapasiteyi siler; oyunda yalnızca `GameState.restart()` çağırıyor ve hemen ardından sahne yeniden yüklendiği için yönetici kapasiteyi tekrar kurar.
- Yer tutucu görseller.

## Çekirdek değişiklik istekleri
Yok. (İsteğe bağlı: `SaveManager.LOAD_ORDER`'a `"economy"` eklenebilir; şu an "kalanı" grubunda yükleniyor ve yiyecek dağıtımı ertelendiği için sıra sorun değil.)

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal yok.** Kullanılan: `resource_capacity_changed`, `food_distributed(fed, hungry)` (gün doğumundan bir kare sonra yayılır), `building_completed/destroyed`. Yerel sinyal: `ProductionBuilding.produced(building, type, amount)`.
- **J (birlikler):**
  - **Hastane:** sınıf **`Hospital`**, grup **`hospitals`**; `Hospital.all(get_tree())`, `hospital.get_doctor_position()`, `hospital.get_bed_position()`, `hospital.doctor_slots()`. Hastane doktor işi ilan etmez; doktor davranışı J'de.
  - **Üretim:** `Job.Type.PRODUCE` işleri `ProductionBuilding`'lerden gelir (`work_required = INF`, hedef binanın `WorkPoints/SlotN` noktası). İşçiler `claim_nearest(..., [Job.Type.BUILD, Job.Type.PRODUCE])` ile alıp `add_work` çağırmalı; gece `release`. J gelince test haritasında `debug_auto_produce` kapatılabilir.
  - **Mühendis:** gelişmiş binaların BUILD işleri `required_role = Const.ROLE_ENGINEER`. Mühendis gelince Hastane/Mühimmat Atölyesi noktalarındaki `debug_auto_build` kapatılabilir.
  - **Açlık:** `food_distributed(fed, hungry)`.
- **K (arayüz):** `ResourceManager.get_capacity(type)`; `ProductionBuilding.all(tree)` → `data.display_name`, `get_status()`, `active_workers()`, `data.worker_slots`, `batch_ratio()`; ön şart metni `BuildSite.get_prompt()` içinde.
- **F / koordinatör (kayıt):** `BuildSite` verisine BUILT durumunda isteğe bağlı `"building": {"stored_work": n}` eklendi (eski kayıtlar sorunsuz yüklenir). Yeni kimlik `"economy"`: `{last_fed_day}`. Kapasite kaydedilmez; yüklenen depolardan yeniden hesaplanır.
- **Gruplar:** `storages`, `production_buildings`, `hospitals`, `economy_manager`.
