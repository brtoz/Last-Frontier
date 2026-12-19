# A4. Hava, Gizli Alanlar ve Ekipman

**Dal:** `bolum/hava-gizli` · **GDD:** 3.4, 4.3, 13.2, 14.1

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md`.
- `docs/MIMARI.md`: Sahiplik, Aşama 9 sözleşmesi (`Weather`, `Equipment`), Görsel sözleşmesi, PerfQuality.
- `docs/ART-BIBLE.md`.
- `docs/KARARLAR.md` (43, 58, 60).
- Raporlar: `P-dunya2-RAPOR.md`, `L-kesif-RAPOR.md`, `S-gorsel-RAPOR.md`, `U-ses-RAPOR.md`, `X2-RAPOR.md`, `Q-hikaye-RAPOR.md`.

Aynı anda çalışan oturumlar: A1 (birlikler), A2 (binalar), A3 (oyuncu).

## Yapılacaklar
1. **Hava görseli ve sesi.**
   - `Weather` autoload'u hazır: zar, çarpanlar ve kayıt (`scripts/core/weather.gd`). Değerler `data/weather/weather.tres` içinde.
   - **Yağmur:**
     - Ekran alanında yağmur çizgileri ve hafif karanlık filtre. Kaliteye göre parçacık sayısı değişir (`PerfQuality`); DÜŞÜK kalitede en aza iner.
     - Hazır yağmur sesi bağlanır: `AudioDirector.rain` ya da `AudioManager.set_weather`.
   - **Sis:** katmanlı sis şeridi. Gece daha yoğundur. Parallax ile uyumlu olmalı.
   - Bunlar `scripts/visual/weather*.gd` içinde yazılır ve `test_map` görsel kapsayıcısına eklenir. Bölgelerde de görünmeli.
   - **Final ve Denek 0 gecesi:**
     - Bu gecelerde sis olmaz: `Weather.block_fog = true`.
     - Final ve Denek 0 gecesinin ne zaman olduğunu hikâyeden bul (StoryDirector bayrakları ya da `WaveManager`).
     - Engel ilgili gün başlamadan kurulur ve sonra kaldırılır.
2. **Gizli alanlar** (KARARLAR 60).
   - Başlangıç dışındaki 8 bölgenin her birinde bir gizli oda bulunur.
   - Görünüşü: çatlak duvar, kilitli kapak, çökmüş tünel vb. Hafif bir ipucu görünür (ör. ışık sızıntısı) ama açıkça işaretlenmez.
   - Açma:
     - Etkileşimle açılır.
     - Bazıları mühendis ister: yerleşimde mühendis varsa açılır.
     - Bazıları bir ekipman ister (ör. Alet Çantası).
     - Bazıları gece açılamaz.
   - İçeriği: bir nadir ekipman (`Equipment.grant`), bir miktar kaynak (doğrudan stoğa) ve bazen ek bir belge. Ek belge metinleri `data/quests/documents/` modeliyle yazılır (HIKAYE tonuyla, kısa).
   - Sinyal: `EventBus.secret_found`.
   - Kayıt: açılmış odalar kayda girer (`saveable`, kimlik `secret:<region>_<id>`). `LOAD_ORDER`'da `secret:` öneki koordinatör tarafından eklendi (`cache:`'den sonra).
   - Pixelbolt ile gizli oda/kapak çizimleri yapılır (KARARLAR 43).
3. **Ekipman** (`data/equipment/<id>.tres`, `EquipmentData`). Sekiz ekipman ve kimlikleri:

   | Kimlik | Ad | Etki |
   |---|---|---|
   | `fener` | Fener | Gece oyuncu çevresinde ışık (A3 uygular). |
   | `buyuk_canta` | Büyük Çanta | `bonuses: bag_capacity 10` |
   | `durbun` | Dürbün | `modifiers: soldier_range 1.1` |
   | `alet_cantasi` | Alet Çantası | `build_speed 1.15`, `repair_speed 1.15` |
   | `saglam_botlar` | Sağlam Botlar | `bonuses: stamina_max 40` |
   | `sahra_cantasi` | Sahra Çantası | `heal_rate 1.25` |
   | `gaz_maskesi` | Gaz Maskesi | `spitter_infection 0.5` |
   | `telsiz_yukseltici` | Telsiz Yükselticisi | Gece dalgasının geleceği yön önceden bilinir. |

   - Telsiz Yükselticisi için `WaveManager` içinde `next_wave_sides() -> Array[int]` gibi bir API gerekir. `scenes/systems/wave_manager*` ve `scripts/ai/zombies/` içinde en küçük ekleme yapılır (istisna). Yönü HUD'a B1 çizer.
   - Ekipman simgeleri Pixelbolt ile, 16x16 ya da X1 ikon boyutunda yapılır: `assets/ui/equipment/`.
   - Adlar ve etkiler değişirse raporda belirt.
4. **Yerleşim:** her gizli oda bölge sahnesinde yeni bir `Secrets` kapsayıcısı altına eklenir. Odalar bölge genişliğine, engellere ve karşılaşmalara göre konumlandırılır.
5. `tests/test_hava_gizli.gd`:
   - Hava görseli `weather_changed` ile açılıyor ve kapanıyor.
   - Yağmur sesi bağlı.
   - Final ve Denek 0 gecesinde `block_fog` kuruluyor.
   - Her bölgede bir gizli oda var.
   - Açma şartları çalışıyor.
   - Ödül ekipmanı veriyor; aynı oda iki kez açılamıyor.
   - Kayıt geri geliyor.
   - 8 ekipman verisi yükleniyor ve etkileri `TechManager.modifier`/`Equipment.bonus` ile okunuyor.
   - `next_wave_sides` doğru.

## Sahiplik
`scripts/visual/weather*`, `scenes/effects/weather*`, `shaders/` (yeni dosyalar), `data/weather/`, `data/equipment/`, `scripts/world/secrets/`, `scenes/world/secrets/`, `assets/environment/secrets/`, `assets/ui/equipment/`, `art/pixelbolt/` (kendi alt klasörlerin).

İstisnalar:
- Bölge sahnelerinde yalnız `Secrets` kapsayıcısı.
- `test_map` görsel kapsayıcısına hava düğümü.
- `scripts/audio/` içinde yağmur bağlantısı.
- `WaveManager.next_wave_sides`.
- Final ve Denek 0 sis engeli için `scripts/story/` içinde en küçük ekleme.
- `data/quests/documents/` içinde yeni belgeler.

## Kurallar
- Görseller yalnızca Pixelbolt ile üretilir (`npx -y pixelbolt@0.26.0 ...`).
- Ekran görüntüsü (xvfb, 1280x720): yağmurlu gündüz, sisli gece, bir gizli oda kapalı ve açık.
- `override.cfg` ile `test.sh` asla birlikte çalıştırılmaz.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- Rapor `docs/bolumler/A4-RAPOR.md` yazıldı.
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.
