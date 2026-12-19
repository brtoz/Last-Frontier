# A4 Raporu: Hava, Gizli Alanlar ve Ekipman

**Dal:** `bolum/hava-gizli` · **GDD:** 3.4, 4.3, 13.2, 14.1 · **KARARLAR:** 43, 58, 60

**Cihazda denenmedi.** Android cihaz testi yapılmadı. Masaüstünde ekransız testlerle ve Xvfb ekran görüntüleriyle (1280x720) denetlendi.

## Özet
| Konu | Durum |
|---|---|
| Yağmur görseli (çizgiler, sıçrama, karanlık filtre, kaliteye bağlı damla sayısı) | Yapıldı |
| Yağmur sesi (`AudioDirector.rain` ← `weather_changed`) | Yapıldı |
| Sis görseli (katmanlı, parallax, gece daha yoğun) | Yapıldı |
| Final ve Denek 0 gecesinde sis engeli (`Weather.block_fog`) | Yapıldı (StoryDirector) |
| 8 bölgede gizli oda (şartlar, ödül, belge, kayıt, `secret_found`) | Yapıldı |
| 8 ekipman verisi ve ikonu | Yapıldı |
| `WaveManager.next_wave_sides()` | Yapıldı |
| Pixelbolt çizimleri: 3 gizli oda görünüşü, 8 ikon | Yapıldı |
| `tests/test_hava_gizli.gd` | TEMİZ |
| `tools/check.sh` | TEMİZ |
| `tools/test.sh` | Yalnızca 2 çeviri denetimi kırmızı (aşağıda, plan gereği B1'e kalıyor) |

## 1. Hava görseli ve sesi
**Dosyalar:** `scripts/visual/weather_visual.gd` (`WeatherVisual`), `weather_rain.gd` (`WeatherRain`), `weather_fog.gd` (`WeatherFog`).

**Yerleşim:** `test_map` → `Visuals/Weather` (yeni düğüm). Çizim kameranın görünen alanına göre yapılır, bu yüzden bütün bölgelerde görünür.

**Davranış:**
- `EventBus.weather_changed` ile hedef belirlenir. Geçiş `fade_time` (2,5 sn) sürer; `snap()` geçişi atlar.
- **Yağmur** (z 30, Effects'in üstünde, HUD'un altında):
  - Eğik 1 px çizgiler ve zemine düşen damlada kısa sıçrama.
  - Hafif mavi-gri karanlık filtre (`filter_color`, alfa 0,26).
  - Damla sayısı `base_drops` (160) × `PerfQuality` parçacık çarpanıdır: DÜŞÜK 20, ORTA 104, YÜKSEK 160. DÜŞÜK değeri `low_quality_drops` ile verilir (en aza iner).
  - Tek düğüm, tek `draw_multiline` çağrısı.
- **Sis:**
  - Arka katmanlar (z −40) bölge arka planının (z −50) önünde, dünyanın arkasındadır. Parallax hızları 0,3 ve 0,6 (ART-BIBLE 8 ile uyumlu).
  - Ön katman (z 15) alçaktır, ayakları örter. Görünen alana hafif pus da çizer.
  - Rüzgârla yavaşça sürüklenir.
  - Gece daha yoğun ve yüksektir (`DayNightVisual.darkness` ile alfa ×1,3, yükseklik ×1,35).
  - DÜŞÜK kalitede yalnızca ilk arka katman çizilir.
  - `Weather.block_fog` true iken sis çizilmez.
- Kalite değişince (`settings_changed`) damla ve sis desenleri yeniden kurulur.

**Ses:** `scripts/audio/audio_director.gd` içinde küçük ekleme (izinli istisna). `weather_changed` dinlenir ve `rain = kind == Weather.RAIN` yapılır; mevcut setter `AudioManager.set_weather(&"rain")` çağırır. Açılışta `Weather.current` okunur.

## 2. Final ve Denek 0 gecesinde sis yok
**Yer:** `scripts/story/story_director.gd` (izinli küçük ekleme): `story_blocks_fog()` (statik) ve `update_fog_block()`.

**Kural:**
- Engel şu durumlarda kuruludur:
  - `final_gecesi` var, `final_gecesi_tamam` yok.
  - ya da `denek0_gecesi` var, `denek0_olduruldu` yok.
- Bu bayraklar WaveManager'ın `final_due()` / `denek0_due()` şartlarıyla aynıdır.

**Ne zaman denetlenir:**
- Her `story_flag_set`'te. Böylece bayrak konduğu anda, gece gelmeden kurulur:
  - Denek 0 bayrağı Bölüm 8 bitince konur.
  - Final bayrağı Karar 2 = yayın seçilince konur.
- Her gün doğumunda (Weather'ın zarından sonra çalışır).
- Kayıt yüklenince (`_sync_state`).

**Kurulunca:**
- `Weather.block_fog = true` olur.
- Bugünkü ya da yarınki hava sisse açık havaya çevrilir.
- `Weather` zarı sis atmaz.
- Gece temizlenince (`final_gecesi_tamam` / `denek0_olduruldu`) engel kalkar.
- Denek 0 öldürülmeden gece atlatılırsa Denek 0 ertesi gece yine gelir; engel de sürer.

## 3. Gizli alanlar
**Dosyalar:** `scripts/world/secrets/secret_room.gd` (`SecretRoom`, `Interactable`), `scenes/world/secrets/secret_room.tscn`.

**Görünüş:**
- `look`: `CRACKED_WALL` (çatlak duvar), `HATCH` (kilitli bodrum kapağı), `TUNNEL` (çökmüş tünel).
- Pixelbolt kareleri `assets/environment/secrets/<secret_wall|secret_hatch|secret_tunnel>/` altındadır. Animasyonlar:
  - `idle`: kapalı. Çatlaktan sızan loş turuncu ışık arada bir titrer (ipucu). Lamba sarısı kullanılmadı, açıkça işaretlenmez.
  - `open`: açık. Karanlık iç, loş ışık, sandık ya da merdiven.

**Şartlar** (eksikse istem nedeni söyler, hiçbir şey olmaz):
- `requires_engineer`: yerleşimde en az bir mühendis olmalı (`UnitManager.get_counts()`).
- `required_equipment`: o ekipman bulunmuş olmalı.
- `day_only`: gece açılamaz.

**İçerik** (bir kez verilir):
- `Equipment.grant(reward_equipment)`.
- `reward_resources`: doğrudan stoğa girer (`ResourceManager.add`, çantayı atlar).
- İsteğe bağlı `document`: QuestManager arşivine eklenir, `document_found` yayılır.

**Sinyal ve kayıt:**
- Açılınca `EventBus.secret_found(region_id, secret_id)` yayılır. `last_loot` alanı verilen kaynakları tutar.
- Kayıt: `saveable`, kimlik `secret:<bölge>_<kimlik>`, veri `{"opened": bool}`. Eski kayıtta alan yoksa oda kapalı başlar.
- Grup `secret_rooms`. Yardımcılar: `SecretRoom.all(tree)`, `block_reason()` (`&""`, `opened`, `engineer`, `equipment`, `night`), `can_open()`, `try_open()`.

### Yerleşim
Her bölge sahnesine yeni `Secrets` kapsayıcısı eklendi; yalnızca bu kapsayıcıya dokunuldu.

**Konum kuralları:**
- Konum, bölgenin sol kenarına göredir.
- Engel, karşılaşma ve depolardan en az 60 px uzaktadır (test denetler).
- Toplanabilirlerin ve hikâye işaretlerinin arasına konuldu.

| Bölge | Düğüm | x | Görünüş | Şart | Ekipman | Kaynak | Belge |
|---|---|---|---|---|---|---|---|
| Orman | `orman_av_kileri` | 2345 | kapak | yok | Fener | odun 8, yiyecek 4 | `avci_notu` |
| Kasaba | `kasaba_bodrum` | 1775 | çatlak duvar | gündüz | Büyük Çanta | yiyecek 6, ilaç 2 | |
| Askerî | `askeri_siginak` | 575 | kapak | mühendis | Dürbün | mühimmat 15, metal 5 | `nobetci_defteri` |
| Hastane | `hastane_morg` | 2000 | çatlak duvar | gündüz | Sahra Çantası | ilaç 5, yiyecek 3 | `hemsire_notu` |
| Yer Altı | `yeralti_havalandirma` | 2330 | tünel | Fener | Gaz Maskesi | ilaç 3, mühimmat 8 | |
| Sanayi | `sanayi_servis_tuneli` | 2075 | tünel | mühendis | Alet Çantası | metal 10, odun 6 | |
| Şehir | `sehir_metro_kapagi` | 1675 | kapak | Alet Çantası | Telsiz Yükselticisi | mühimmat 10, yakıt 4 | `metro_bakim_kaydi` |
| Son Sığınak | `siginak_depo` | 375 | çatlak duvar | mühendis + gündüz | Sağlam Botlar | yiyecek 6, yakıt 4 | |

**Zincirler:**
- Orman'ın Fener'i Yer Altı'nı açar.
- Sanayi'nin Alet Çantası Şehir'i açar.
- Belge metinleri bu ipuçlarını verir: avcı notu feneri, nöbetçi defteri mühendisi, metro kaydı eski tip kilidi anar.

### Belgeler
- Yeri: `data/quests/documents/gizli/*.tres`. 4 kısa metin, `DocumentData` modeliyle, HIKAYE tonunda.
- **Neden alt klasör:** `test_hikaye.gd`, `data/quests/documents/` üst klasöründeki her belgenin bir `StoryMarkers` işaretinde durmasını şart koşuyor. Gizli oda belgeleri işarette değil odanın içinde, bu yüzden alt klasöre kondu.
- QuestManager klasörü alt klasörsüz tarar. Bu yüzden oda, belge verisini kendisi tanıtır (`register_document`): açılışta ve `load_completed`'da. Yüklenen kayıtta da arşivde görünür.

## 4. Ekipman
Dosyalar: `data/equipment/<id>.tres` (`EquipmentData`). İkonlar `assets/ui/equipment/<id>.png` (16x16, Pixelbolt).

| Kimlik | Ad | Etki (veri) |
|---|---|---|
| `fener` | Fener | `bonuses: player_light_radius 72` (A3 uygular; `Equipment.has(&"fener")` de yeterli) |
| `buyuk_canta` | Büyük Çanta | `bonuses: bag_capacity 10` |
| `durbun` | Dürbün | `modifiers: soldier_range 1.1` |
| `alet_cantasi` | Alet Çantası | `modifiers: build_speed 1.15, repair_speed 1.15` |
| `saglam_botlar` | Sağlam Botlar | `bonuses: stamina_max 40` |
| `sahra_cantasi` | Sahra Çantası | `modifiers: heal_rate 1.25` |
| `gaz_maskesi` | Gaz Maskesi | `modifiers: spitter_infection 0.5` |
| `telsiz_yukseltici` | Telsiz Yükselticisi | bayrak gibi: `Equipment.has(&"telsiz_yukseltici")` + `WaveManager.next_wave_sides()` |

Adlar ve etkiler görev tablosuyla aynı. Tek ek: Fener'e `player_light_radius` ek değeri verildi (A3 isterse kullanır).

### `WaveManager.next_wave_sides() -> Array[int]`
**Yer:** `scripts/ai/zombies/wave_manager.gd` (izinli küçük ekleme).

**Döndürdüğü:**
- Bugünün gecesindeki dalganın doğum noktaları: 0 sol, 1 sağ.
- Sıra zombi sayısına göre çoktan aza; ilk eleman ana yöndür.
- Gece çağrılırsa o gecenin dalgasını verir.

**Hesap:**
- Saf hesaptır, zar atmaz.
- `build_plan` ile aynı yön kuralını kullanır: final ve Denek 0 dahil, henüz başlamamış `add_extra` saldırıları da dahil.
- Yardımcı: `wave_side_counts(day, chapter, final, with_denek0) -> Array[int]` (`[sol, sağ]` sayıları).
- Gece başladıktan sonra o geceye eklenen ek saldırılar sayılmaz; o anda zombiler zaten görünür.

## 5. Pixelbolt (KARARLAR 43, 44: 0.26.0 sabit)
**Tarifler:** `art/pixelbolt/hava_gizli/`
- `tarif_gizli.py`: 48x48 ızgarayı kodla kurar ve `secret_*.json` yazar.
- `tarif_ikon.py`: 16x16 ikonları elle çizer ve `equipment_icons.json` yazar.
- `build.sh`: Pixelbolt render, `godot_tres.mjs` ve önizlemeler.
- Yeniden üretmek için: `art/pixelbolt/hava_gizli/build.sh`.

**Önizlemeler:** `art/onizleme/hava_gizli/` (6x/8x).

**Ekran görüntüleri** (Xvfb, 1280x720): `art/onizleme/hava_gizli/oyun_ici/`
- `a4_1_yagmurlu_gunduz.png`: yerleşimde yağmurlu gündüz.
- `a4_2_sisli_gece.png`: sisli gece. Arka katmanlar evlerin önünde, ön katman ayaklarda.
- `a4_3_gizli_oda_kapali.png`, `a4_4_gizli_oda_acik.png`: Kasaba bodrum duvarı, kapalı ve açık.
- `a4_5_gizli_askeri.png` (kapak), `a4_5_gizli_sanayi.png` (tünel).

## Test
`tests/test_hava_gizli.gd` (TEMİZ) şunları denetler:
- **Hava görseli:**
  - `weather_changed` ile açılıp kapanıyor.
  - `block_fog` sis görselini kapatıyor.
  - Damla sayısı DÜŞÜK < ORTA < YÜKSEK, DÜŞÜK ≤ 24.
  - Gece sis daha yoğun.
- **Yağmur sesi:** AudioDirector varken yağmurda `AudioManager.weather_id == &"rain"`, sonra boş.
- **Sis engeli (StoryDirector):**
  - Denek 0 ve final bayraklarıyla gece gelmeden kuruluyor; sis tahmini temizleniyor.
  - Gün doğumunda sürüyor.
  - `denek0_olduruldu` / `final_gecesi_tamam` ile kalkıyor.
- **Bölgeler:**
  - 8 bölgede tam bir oda; Başlangıç'ta yok.
  - Bölge kimliği ve `secret:<bölge>_<id>` kayıt kimliği doğru.
  - 8 farklı ekipman; şart türlerinin üçü de var.
  - Belgeler bölgeye ait.
  - Engel, karşılaşma ve depolardan uzak.
- **Şartlar:** mühendis (sahte UnitManager ile), ekipman (Alet Çantası), gece. İstem metinleri eksiği söylüyor.
- **Ödül:**
  - Ekipman veriliyor, kaynaklar stoğa giriyor.
  - `secret_found(region, id)` yayılıyor; belge QuestManager arşivine giriyor.
  - İkinci açılış yok.
- **Kayıt:** geri gelince oda açık; boş veriyle kapalı. `LOAD_ORDER`'da `secret:` var.
- **Ekipman:** 8 veri yükleniyor (ad, açıklama, ikon). Etkiler `TechManager.modifier` ve `Equipment.bonus` ile okunuyor.
- **`next_wave_sides`:**
  - Gün 1–12 ve bölüm 1/4/8 için `build_plan` yön sayılarıyla aynı.
  - Final iki yönden geliyor.
  - Bekleyen ek saldırı ana yönü değiştiriyor.

**Sonuçlar:**
- `tools/check.sh`: TEMİZ.
- `tools/test.sh`: `test_hava_gizli` ve diğer bütün testler TEMİZ. İki istisna, ikisi de yeni Türkçe metinlerin İngilizce çevirisinin olmamasından:
  - `test_dil_arayuz.gd`: `en_ui.po`'da 3 eksik anahtar.
  - `test_dil_icerik.gd`: `data/` içinde 32 çevrilmemiş metin.
- PLAN-ASAMA9 "Riskler" bu durumu öngörüyor: Dalga A metinleri Türkçe yazılır, çeviriler B1'de toplu yapılır, koordinatör geçici izin listesi tutar. `locale/` A4'ün klasörü olmadığı için `.po` dosyalarına yazılmadı. Önerilen çeviriler aşağıda.
- `test_kayit` sırasında görülen `Parse JSON failed` satırları bozuk kayıt testinden gelir; önceden de vardı, betik hatası değildir.

## Bilinen eksikler
- **HUD bildirimi yok** (B1'in işi):
  - `secret_found` / `equipment_found` gelince "Gizli oda: Dürbün bulundu, +15 mühimmat" gibi bir bildirim gösterilmiyor.
  - Veri hazır: `SecretRoom.last_loot`, `Equipment.get_data(id).display_name`.
- **Fener ışığı** A3'ün işi. Ekipman verisi ve `has(&"fener")` hazır.
- **Yağmur ve gece:** Yağmurun karanlık filtresi gece CanvasModulate ile çarpılır. Gece yağmuru biraz daha koyu görünür; bilinçli bırakıldı.
- **Hava ve bölgeler:** Yağmur ve sis Yer Altı Tesisi girişinde de görünür. Bölgeye göre kapatma yapılmadı; bölge dışarıda sayıldı.
- **Görüntü ve ses:** Görüntüler masaüstünde denetlendi. Cihazda performans ve ses denenmedi.

## Onay bekleyen kararlar
1. **Damla sayıları:** DÜŞÜK 20, ORTA 104, YÜKSEK 160. Karanlık filtre alfası 0,26.
2. **Sis değerleri:** gündüz alfa 0,26, gecede ×1,3. Parallax 0,3 / 0,6 / 1,0 (ön).
3. **Gizli oda yerleri, şartları, ödülleri** yukarıdaki tabloda. Zincirler: Fener → Yer Altı, Alet Çantası → Şehir.
4. **Belge klasörü:** gizli oda belgeleri `data/quests/documents/gizli/` alt klasöründe (test_hikaye uyumu için).
5. **Fener:** `player_light_radius 72` ek değeri.
6. **Denek 0 sis engeli:** Denek 0 öldürülene kadar sürer; ölmeden atlatılan gecelerde de sis yok.
7. **İpucu rengi:** gizli odalar lamba sarısıyla değil, loş turuncu ışık sızıntısıyla belli edilir (Art Bible: lamba sarısı etkileşim vurgusu).

## Çekirdek değişiklik istekleri
- Yok. Kullanılan çekirdek API'ler yeterli: `Weather.block_fog/set_current/set_forecast`, `Equipment`, `TechManager`, `EventBus.secret_found`, `LOAD_ORDER` `secret:`.
- Öneri (zorunlu değil): `QuestManager.document_dir` taraması alt klasörleri de kapsarsa gizli belgeler oda yüklenmeden de arşivde tanınır. Şu an oda kendisi tanıtıyor.
- **Test değişiklik isteği (koordinatör):** `test_dil_*` için Dalga A izin listesi, ya da B1 çevirileri.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sınıflar:**
  - `SecretRoom` (grup `secret_rooms`).
  - `WeatherVisual`, `WeatherRain`, `WeatherFog`.
- **Sinyal:** `EventBus.secret_found(region_id, secret_id)` (temelde vardı; artık yayılıyor).
- **Yeni sahneler:**
  - `scenes/world/secrets/secret_room.tscn`.
  - `test_map` → `Visuals/Weather`.
  - Bölge sahnelerinde `Secrets` kapsayıcısı.
- **API'ler:**
  - `WaveManager.next_wave_sides()`, `wave_side_counts(...)`.
  - `StoryDirector.story_blocks_fog()`, `update_fog_block()`.
- **B1:**
  - HUD'da Telsiz Yükselticisi varsa (`Equipment.has(&"telsiz_yukseltici")`) gündüz `next_wave_sides()` okunup yön çizilebilir; günde bir kez ya da `day_started` sonrası yeterli.
  - Ekipman sayfası: `Equipment.catalog()` ile `icon`, `display_name`, `description`.
  - Hava tahmini: `weather_forecast_changed`.
- **A3:**
  - `Equipment.bonus(&"bag_capacity")`, `bonus(&"stamina_max")`.
  - Fener: `has(&"fener")` ya da `bonus(&"player_light_radius")`.
- **A1:** `TechManager.modifier(&"spitter_infection")` (Gaz Maskesi 0,5), `heal_rate` (Sahra Çantası 1,25).
- **B3 (bölgesel yükleme):** `SecretRoom` bölge içinde durur; devre dışı bölgede etkileşim olmaz. Durumunu kaydeder, yükleme sırası `secret:`.

## Çeviri önerileri (B1 için, `msgid` → `msgstr`)
**en_ui.po**
- `%s: karanlıkta açılamaz` → `%s: too dark to open`
- `%s: mühendis gerekli` → `%s: needs an engineer`
- `Çatlak duvar` → `Cracked wall`

**en_content.po:** ekipman

| Türkçe | İngilizce |
|---|---|
| Fener | Flashlight |
| Gece yanında taşıdığın güçlü bir el feneri. Karanlıkta çevreni aydınlatır. | A powerful flashlight you carry at night. It lights up your surroundings in the dark. |
| Büyük Çanta | Large Backpack |
| Sağlam kumaştan dağcı çantası. Çantaya 10 birim daha sığar. | A sturdy climbing pack. Holds 10 more units. |
| Dürbün | Binoculars |
| Askerî dürbün. Askerler hedefi daha uzaktan seçer (menzil +%10). | Military binoculars. Soldiers pick targets from farther away (range +10%). |
| Alet Çantası | Toolbox |
| Eksiksiz bir alet takımı. İnşa ve onarım %15 hızlanır. | A complete tool set. Building and repairs are 15% faster. |
| Sağlam Botlar | Sturdy Boots |
| Kalın tabanlı yürüyüş botları. Dayanıklılık +40. | Thick-soled hiking boots. Stamina +40. |
| Sahra Çantası | Field Medkit |
| Ordu sahra ilk yardım çantası. Tedavi %25 hızlanır. | An army field first-aid kit. Treatment is 25% faster. |
| Gaz Maskesi | Gas Mask |
| Filtreli maske. Tükürenlerin bulaştırma olasılığı yarıya iner. | A filtered mask. Halves the chance of infection from Spitters. |
| Telsiz Yükselticisi | Radio Booster |
| Telsizin menzilini artıran anten. Gece sürünün hangi yönden geleceği önceden duyulur. | An antenna that extends the radio's range. You hear in advance which way the night horde will come. |

**en_content.po:** oda adları

| Türkçe | İngilizce |
|---|---|
| Yaprak örtülü kapak | Leaf-covered hatch |
| Çatlak bodrum duvarı | Cracked basement wall |
| Kilitli sığınak kapağı | Locked bunker hatch |
| Çatlak morg duvarı | Cracked morgue wall |
| Çökmüş havalandırma tüneli | Collapsed ventilation tunnel |
| Çökmüş servis tüneli | Collapsed service tunnel |
| Paslı metro bakım kapağı | Rusty metro maintenance hatch |
| Çatlak depo duvarı | Cracked storeroom wall |

**en_content.po:** belge başlıkları

| Türkçe | İngilizce |
|---|---|
| Avcı kulübesindeki not | Note from the hunter's cabin |
| Nöbetçi defteri | Sentry logbook |
| Hemşire Aydın'ın notu | Nurse Aydın's note |
| Metro bakım kaydı | Metro maintenance log |

Belge gövdeleri (4 metin) `data/quests/documents/gizli/*.tres` içinde; HIKAYE sözlüğüyle B1 çevirir.
