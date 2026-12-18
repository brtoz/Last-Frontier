# N. Teknoloji Ağacı ve Bina Geliştirme: Rapor

**Dal:** `bolum/teknoloji` · **Durum:** bitti · `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (tüm testler) · Cihazda denenmedi.

## Ne yapıldı

### 1. Araştırma Masası
- `data/buildings/research_desk.tres`, `scenes/buildings/research_desk.tscn`, `scripts/buildings/research_desk.gd` (`ResearchDesk`, grup `research_desks`, `WorkPoint`).
- Ön şart Mühendislik Atölyesi, işçi kurar. Maliyet 10 odun + 6 metal, iş 14, can 160.
- `test_map` → `BuildSites/ResearchDesk`, x = -185.

### 2. Araştırma sistemi
- `ResearchData` (`scripts/research/research_data.gd`), alanlar: `id`, `branch`, `title`, `description`, `cost`, `work_required`, `prerequisites`, `required_flags`, `effects`, `unlocks_building` ve **`upkeep`** (günlük bakım; bkz. kararlar).
- `ResearchTree` (`data/research/research_tree.tres`): ağacın tamamı ve dal adları (`ResearchTree.BRANCHES`). Klasör taramak yerine liste kullanılıyor, çünkü dışa aktarılan Android paketinde `res://` dosyaları yeniden adlandırılıyor.
- `ResearchManager` (`scenes/systems/research_manager.tscn`, `Systems` altında; gruplar `research_manager`, `saveable`, kimlik `research`):
  - `can_start(id)`, `start(id)` (maliyeti öder, masanın `WorkPoint`'inde `Job.Type.RESEARCH` işi açar), `active()`, `active_progress()`, `is_done(id)`, `available()`.
  - Arayüz (R) için: `all_research()`, `branches()`, `research_in_branch(b)`, `get_research(id)`, `status(id)` (`LOCKED/AVAILABLE/ACTIVE/DONE`), `block_reason(id)` (Türkçe neden metni), `cancel()` (iade eder), `has_desk()`, `completed()`, `is_suspended(id)`, yerel sinyal `progressed(id, ratio)`.
  - Statik yardımcılar: `ResearchManager.is_research_done(tree, id)`, `title_of(tree, id)`, `find(tree)`.
  - Aynı anda tek araştırma. İşçi de mühendis de çalışabilir, mühendis 2 kat hızlı (`UnitStats.engineer_research_mult`). İşçiler gece işi bıraktığı için araştırma yalnız gündüz ilerler.
  - Masa yıkılırsa iş kapanır ama ilerleme korunur; masa yeniden kurulunca iş kaldığı yerden açılır.
  - Araştırma bitince etkiler `TechManager.add` ile yazılır ve `EventBus.research_completed` yayılır.
- İşçi önceliği: `UnitStats.job_priority` = BUILD > REPAIR > CLEAR > **RESEARCH** > PRODUCE.

### 3. Ağaç (GDD 10): 5 dal, 16 araştırma
| Dal | Araştırma | Etki | Şart |
|---|---|---|---|
| Savunma | Gelişmiş Duvarlar | `wall_health` ×1.5 | |
| | Güçlendirilmiş Kuleler | `tower_range` ×1.25, kule Sv.3 | |
| | Çelik Takviye | `wall_health` ×1.3, `building_health` ×1.2, duvar Sv.3 | Gelişmiş Duvarlar |
| Üretim | Verimli Üretim | `production_speed` ×1.25 | |
| | Geniş Depolar | `storage_capacity` ×1.3, depo Sv.3 | |
| | Seri Üretim | `production_speed` ×1.2, çiftlik/mühimmat Sv.3 | Verimli Üretim |
| Sağlık | İlk Yardım Eğitimi | `heal_rate` ×1.3 | |
| | İlaç Üretimi | Hastane'de ilaç üretimi | İlk Yardım + bayrak `leyla_katildi` |
| | Gelişmiş Tedavi | `medicine_per_treatment` ×0.5, `heal_rate` ×1.25 | İlaç Üretimi + `yeralti_kayitlari` |
| Mühendislik | İnşaat Teknikleri | `build_speed` ×1.3, `repair_speed` ×1.3 | |
| | Jeneratör | `build_speed` ×1.15, `production_speed` ×1.15; günde 1 yakıt | İnşaat Teknikleri + `askeri_kayitlari` |
| | Elektrik Sistemleri | `production_speed` ×1.15, `repair_speed` ×1.25, `tower_range` ×1.1 | Jeneratör |
| | Mekanik Savunmalar | `wall_health` ×1.2, `building_health` ×1.2 | Elektrik Sistemleri |
| Askerî | Asker Eğitimi | `soldier_damage` ×1.2 | |
| | Mühimmat Verimliliği | `ammo_per_shot` ×0.75 | |
| | Silah Geliştirmeleri | `soldier_damage` ×1.25, `soldier_fire_rate` ×1.2 | Asker Eğitimi + `askeri_kayitlari` |

Maliyetler 25 ile 60 iş arasında, odun/metal ağırlıklı; bazılarında yiyecek, ilaç, mühimmat ya da yakıt var. Değerlerin hepsi tahmin (GDD 21).

### 4. Etkilerin bağlanması (MIMARI anahtarları)
| Anahtar | Okuyan yer |
|---|---|
| `wall_health` / `building_health` | `Building.compute_max_health()`. Hangi anahtarın okunacağını `BuildingData.health_modifier_key` belirler (duvar `wall_health`, diğerleri `building_health`). Çarpan değişince mevcut binaların azami canı **can oranı korunarak** güncellenir. |
| `tower_range` | `Watchtower.range_multiplier()` (seviye × teknoloji). DefendPoint'e `range_reach` (24 px) yakın duran askerin menzili `Watchtower.range_mult_at()` ile çarpılır (`Unit`). |
| `build_speed` | `Unit._job_speed_mult` (BUILD işi) ve `BuildSite` otomatik inşa. |
| `repair_speed` | `Unit._job_speed_mult` (REPAIR işi). |
| `production_speed` | `ProductionBuilding.production_multiplier()` (seviye × teknoloji), Hastane ilaç üretimi. |
| `storage_capacity` | `EconomyManager.apply_capacity` → `EconomyConfig.capacity_for_units(type, depo_katkısı, çarpan)`. Çarpan bütün kapasiteye (temel + depolar) uygulanır. |
| `heal_rate` | `Unit.treat` (doktor tedavisi) ve yaralının dinlenerek iyileşmesi. |
| `medicine_per_treatment` | `Unit._spend_medicine`. Kesirli maliyet doktorda alacak olarak birikir (×0.5 → iki tedavide bir ilaç). |
| `soldier_damage`, `soldier_fire_rate` | `Unit._configure_attack` (hasar ×, bekleme ÷). `tech_modifier_changed` gelince yeniden kurulur. |
| `ammo_per_shot` | `Unit.ammo_cost()` / `_spend_ammo`. Kesirli maliyet askerde alacak olarak birikir (×0.75 → 4 atışta 3 mühimmat). |
| `vehicle_fuel_cost` | P okuyacak (bana düşmüyordu). Şu an bu anahtarı değiştiren bir araştırma yok. |

### 5. Bina seviyeleri (GDD 8.3)
- `BuildingLevel` kaynağı (`scripts/buildings/building_level.gd`): `cost`, `work_required`, `required_research`, `health_mult`, `production_mult`, `capacity_mult`, `range_mult`. Çarpanlar 1. seviyeye göre (birikmez).
- `BuildingData.levels: Array[BuildingLevel]` (`levels[0]` = 2. seviye), `max_level()`, `level_data(lv)`, `level_mult(lv, alan)`. `BuildingData.required_research` alanı da eklendi (inşa için araştırma şartı; şu an hiçbir binada kullanılmıyor).
- `Building.level`, `set_level()`, `can_upgrade()`, sinyal `level_changed`. Seviye atlayınca can oranı korunur.
- Seviyeler:

  | Bina | Sv.2 | Sv.3 (araştırma şartı) |
  |---|---|---|
  | Savunma Duvarı | can ×1.5 | can ×2.2 (Çelik Takviye) |
  | Gözetleme Kulesi | can ×1.3, menzil ×1.2 | can ×1.6, menzil ×1.4 (Güçlendirilmiş Kuleler) |
  | Depo | kapasite katkısı ×1.75 | ×2.5 (Geniş Depolar) |
  | Gıda Üretim Alanı / Mühimmat Atölyesi | üretim ×1.4 | ×1.8 (Seri Üretim) |

- `BuildSite`: bina kuruluyken bir sonraki seviye varsa etkileşim metni "Geliştir: Savunma Duvarı Sv.2 (10 odun, 2 metal)" olur (eksik kaynak ya da araştırma da yazılır). Etkileşimde maliyet ödenir ve BUILD işi açılır (`builder_role` geçerli). Bina bu sırada çalışmayı sürdürür. İş bitince `Building.set_level` çağrılır ve `EventBus.building_upgraded(building, level)` yayılır. Arayüz için: `level()`, `is_upgrading()`, `next_level_data()`, `can_upgrade()`, `start_upgrade()`.
- Kayıt: BuildSite verisine `level`, `health_ratio` ve geliştirme sürüyorsa `upgrade_work` eklendi. Yüklemede can, oran üzerinden kurulur; böylece yükleme sırası ne olursa olsun seviye ve teknoloji çarpanı doğru kalır.

### 6. Hastane'de ilaç üretimi
`Hospital` (Building olarak kaldı) "İlaç Üretimi" tamamlanınca `medicine_slots` (1) adet PRODUCE işi açar. 12 iş = 1 ilaç ve 1 yiyecek harcanır; hız `production_speed` ile çarpılır. Değerler `hospital.gd`'de `@export`. Kayıt `stored_work`. Hastane'yi `ProductionBuilding`'e çevirmedim, çünkü I'nin testindeki `Hospital.GROUP`/`Hospital.all` ile çakışıyordu.

### 7. Kayıt
Kimlik `research`: `completed`, `suspended`, `last_upkeep_day`, `active`, `work_done`. Yüklenince `TechManager.clear()`, etkiler yeniden uygulanır, aktif iş kaldığı yerden açılır.

## Nasıl test edildi
`tests/test_teknoloji.gd` şunları kontrol ediyor:
- **Ağaç verisi:** 5 dal × 3-4 araştırma; anahtarlar MIMARI listesinde; ön şartlar var.
- **Seviye verisi:** seviyeli binaların seviye bilgileri doğru.
- **Araştırma başlatma:** masa şartı, kaynak, ön şart, bayrak; sinyal; tek seferde bir araştırma; iptalde iade.
- **İlerleme:** masa yıkılınca ilerleme korunuyor; bitişte etki yazılıyor.
- **Okuyan sistemler:**
  - duvar ve bina canı (oran korunuyor)
  - üretim hızı, depo kapasitesi
  - kule menzili, inşa hızı
  - iyileşme hızı, kesirli ilaç maliyeti
  - asker hasarı ve atış hızı, kesirli mühimmat maliyeti
  - mühendisin 2 kat araştırma hızı, iş önceliği
  - gerçek bir işçinin araştırma işini alıp çalışması
- **Bakım:** jeneratörün yakıt bakımı; yakıt yoksa duruyor, gelince yeniden çalışıyor.
- **Hastane:** ilaç üretimi.
- **Bina geliştirme:** Geliştir etkileşimi, maliyet, `building_upgraded`, can oranı, araştırma şartı, depo seviyesi kapasitesi, iptalde iade, seviye ve geliştirme ilerlemesinin kaydı/yüklemesi.
- **Araştırma kaydı/yüklemesi.**

Mevcut testlerin hepsi geçiyor. Cihazda denenmedi.

## Bilinen eksikler
- Araştırma ve geliştirme ekranları yok (R). Geliştirme şimdilik yalnız bina noktasındaki etkileşimle yapılıyor.
- `vehicle_fuel_cost`'u değiştiren araştırma yok (P anahtarı okuyunca eklenebilir).
- Kışla ve asker yetiştirme kapsam dışı.

## Çekirdek değişiklik istekleri
1. **`SaveManager.LOAD_ORDER`:** `"research"` kimliği listede yok, bu yüzden şu an en sona yükleniyor. Öneri: `"story"`'den hemen sonra (`build_site:` ve `economy`'den önce). Bina canı oran üzerinden kurulduğu için sıra bozuk olsa da sonuç doğru; yine de teknoloji çarpanlarının erken kurulması daha temiz.
2. **`docs/MIMARI.md`** (koordinatör) şunları içersin:
   - grup `research_manager`, `research_desks`
   - kayıt kimliği `research`
   - `Building.level` / `BuildingData.levels` (`BuildingLevel`)
   - `BuildingData.health_modifier_key` ve `required_research`
   - `ResearchManager` API'si
   - yeni bayrak `leyla_katildi`
   - Sahiplik: N'ye `scripts/research/` ve `scenes/systems/research*` zaten verilmiş, `data/research/` de öyle.
3. Bu değişiklikler N'nin istisnaları içinde yapıldı, bilgi için: `scripts/ai/units/unit.gd` ve `unit_stats.gd` (teknoloji okumaları, RESEARCH önceliği, `engineer_research_mult`); `scripts/economy/economy_manager.gd` ve `economy_config.gd` (`capacity_for_units`, `storage_capacity`). Eski `capacity_for` ve `Storage.count` duruyor. `test_map.tscn`'e `Systems/ResearchManager` sahne örneği de eklendi (görev tanımı istiyordu).

## Diğer bölümlerin bilmesi gerekenler
- **R (Arayüz 3):**
  - Araştırma ekranı `ResearchManager` API'siyle kurulur (yukarıda). Yönetici `get_tree().get_first_node_in_group(&"research_manager")` ile bulunur. Dal adları `ResearchTree.branch_title(b)` ile alınır.
  - Geliştirme ekranı `BuildSite.next_level_data()`, `can_upgrade()`, `start_upgrade()`, `is_upgrading()`, `level()` ve `BuildingData.max_level()` ile kurulur.
- **Q / M (hikâye, görev):**
  - Yeni bayrak `leyla_katildi`: Dr. Leyla yerleşime katılınca konmalı; İlaç Üretimi'ni açar.
  - `askeri_kayitlari` Jeneratör'ü ve Silah Geliştirmeleri'ni açar; `yeralti_kayitlari` Gelişmiş Tedavi'yi açar.
  - Bölüm 3'teki "Araştırma Masası" hazırlık görevi `building_completed` (bina kimliği `research_desk`) ya da `research_completed` olaylarını dinleyebilir.
- **P:** `vehicle_fuel_cost` okununca bir araştırma eklenebilir (onay sonrası).
- **Sinyaller:** EventBus'taki N bloğu kullanıldı (`research_started`, `research_completed`, `building_upgraded`); yeni EventBus sinyali eklenmedi. `Building.level_changed` yerel bir sinyal.

## Karar, onay bekliyor
1. **Jeneratör bakımı:** Jeneratör bir bina değil, bir araştırma olarak eklendi. Her gün doğumunda 1 yakıt harcıyor (gün 1 hariç, aynı gün iki kez ödenmiyor). Yakıt yoksa o gün etkisi duruyor. Bunun için `ResearchData.upkeep` alanı eklendi.
2. **İlaç Üretimi:** Dr. Leyla bayrağı (`leyla_katildi`, yeni bayrak) ister. Hastane'de 1 işçi yuvası var; 12 iş = 1 ilaç, girdi olarak 1 yiyecek harcanır.
3. **Kesirli maliyet:** `ammo_per_shot` ve `medicine_per_treatment` çarpanları 1'in altına inince maliyet birim başına alacak olarak birikiyor.
4. **Can oranı:** Bina canı seviye ya da teknoloji değişince oranı korunarak ölçekleniyor (yarı canlı duvar yarı canlı kalır).
5. **Geliştirme iptali:** İptal edilen ya da bina yıkılınca yarıda kalan geliştirmenin maliyeti tamamen iade ediliyor (KARARLAR #6 gibi). Yıkılan bina 1. seviyeden yeniden kurulur.
6. **Araştırma iptali:** `cancel()` maliyeti iade ediyor, ilerleme siliniyor.
7. **Depo teknolojisi:** `storage_capacity` çarpanı temel kapasite dahil bütün kapasiteye uygulanıyor.
8. **Kule menzili:** Seviye 1 kulede menzil bonusu yok; bonus 2. seviye ve araştırmayla geliyor. Asker DefendPoint'e 24 px yakınsa kulede sayılıyor.
9. **Değerler:** Ağaç ve seviye maliyetleri, iş miktarları, çarpanlar ve Araştırma Masası konumu (x = -185) tahmin.
