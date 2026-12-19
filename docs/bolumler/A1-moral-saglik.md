# A1. Moral ve Sağlık

**Dal:** `bolum/moral-saglik` · **GDD:** 6.3, 6.5, 6.6

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md`.
- `docs/MIMARI.md`: Sahiplik, Yerleşim/Hava/Ekipman sözleşmesi (Aşama 9), Teknoloji sözleşmesi.
- `docs/KARARLAR.md` (56, 57).
- Raporlar: `D-birlik-RAPOR.md`, `J-birlik2-RAPOR.md`, `Z-RAPOR.md`.

Aynı anda çalışan oturumlar:
- A2 (binalar, nüfus): `scripts/buildings/`.
- A3 (oyuncu, çanta): `scripts/player/`, pickups.
- A4 (hava, gizli alanlar, ekipman): `scripts/visual/weather*`, `scripts/world/secrets/`.

## Yapılacaklar
1. **Moral olayları** (`Settlement.add_morale(delta, reason)`).
   - Değerler `data/units/` içinde yeni bir `morale_events.tres` dosyasında tutulur.
   - Olaylar:
     - Birlik ölümü −8 (`unit_died`).
     - Aç kalınan gün −5 (`food_distributed` ile `hungry > 0`).
     - Kayıpsız gece +4 (gece sonu, o gece ölüm yoksa).
     - Kurtarma +3 (`survivor_rescued`).
     - Görev tamamlama +2 (`quest_completed`).
     - Yağmurlu gün −1 (`weather_changed` ile `rain`).
   - `reason` Türkçe kısa metindir, örneğin "Bir hayatta kalan öldü". Arayüz bu metni `tr()` ile basar.
   - Bağlantı tek bir düğümde toplanır, örneğin `scripts/ai/units/morale_events.gd`. Bu düğüm `UnitManager` altına ya da `test_map` → `Systems`'e eklenir.
2. **Moral etkileri:** iş hızı ve asker hasarı `Settlement` üzerinden zaten `TechManager.modifier` ile gelir.
   - `build_speed`, `repair_speed`, `production_speed` ve `soldier_damage` anahtarlarının birliklerde gerçekten okunduğunu doğrula.
   - Okunmayan yer varsa ekle. İşçi iş hızı hangi anahtarla okunuyorsa raporla.
3. **Enfeksiyon** (KARARLAR 57).
   - Zombi yakın saldırısıyla yaralanan birlik %25 olasılıkla enfekte olur. Spitter isabeti %35 olasılıkla enfekte eder.
   - Spitter için `TechManager.modifier(&"spitter_infection")` ile çarpılır. Gaz Maskesi ekipmanı (A4) bu anahtarı yarıya indirir.
   - Enfekte birlik çalışmaz, savaşmaz ve bakım noktasına çekilir.
   - Tedavi: doktor + 1 ilaç (`medicine_per_treatment` çarpanı). Hastane varsa tedavi hızlanır. Mevcut yaralı tedavi yolu kullanılır.
   - Tedavi edilmeden 3 gün doğumu geçerse birlik ölür. Ölümden bir gün önce bir uyarı sinyali/istemi verilir: HUD bildirimi için mevcut bildirim yolu varsa onu kullan, yoksa B1'e bırak ve raporla.
   - Sinyaller: `EventBus.unit_infected` ve `EventBus.unit_cured`.
   - Durum kayda girer: birliğin kayıt verisine `infected` ve `infected_days` eklenir. Eski kayıtta bu alanlar yoksa varsayılan değer kullanılır.
   - Değerler `data/units/` içindedir.
4. **Birlik durumları** (GDD 6.5): `RESTING`, `FOLLOWING` ve `REPAIRING` ayrı durumlar olur.
   - `RESTING`: gece sonunda savaşan askerler ve iyileşen yaralılar kısa süre dinlenir. Süre veride.
   - `REPAIRING`: mevcut onarım işinin kendi durumu.
   - `FOLLOWING`: askere "Eşlik" ayarı açıksa, gündüz duvar dışındaki oyuncuyu belli mesafeden izler ve yakındaki zombilere ateş eder.
     - Varsayılan kapalı. En çok 2 asker eşlik eder.
     - Gece öncesi geri dönüş payı mevcut kurala uyar.
     - API: `UnitManager.set_escort(unit, on)` ve `UnitManager.escorts()`. Düğmeyi B1 çizer.
5. **Fog/menzil:** asker menzilini `TechManager.modifier(&"soldier_range")` ile çarp. Sis (Weather) ve Dürbün (Equipment) bu anahtarı kullanır.
6. `tests/test_moral_saglik.gd`:
   - Her moral olayı doğru miktarı verir.
   - Kademe çarpanları birlikte uygulanır.
   - Enfeksiyon olasılığı tohumla deterministik çalışır.
   - Enfekte birlik çalışmaz ve savaşmaz; tedavi ilaç harcar.
   - 3 gün sonunda ölüm ve 1 gün önce uyarı.
   - Kayıt geri gelir; eski kayıt açılır.
   - RESTING, REPAIRING ve FOLLOWING durumlarına geçilir.
   - Eşlik sınırı en çok 2 asker.
   - `soldier_range` okunur.

## Sahiplik
`scripts/ai/units/`, `scenes/units/`, `scenes/systems/unit_manager*`, `data/units/`.

İstisnalar:
- Spitter isabetinin enfeksiyon için birliğe bildirilmesi. `scripts/ai/zombies/` veya `scripts/combat/` içinde en küçük ekleme.
- Moral olay düğümü için `test_map` → `Systems`.

Çekirdek dosyalar (`scripts/core/`) koordinatöründür. Değişiklik gerekiyorsa rapora "çekirdek değişiklik isteği" olarak yaz.

## Kurallar
- Denge değerleri `data/` içinde tutulur.
- Hikâye ve mevcut birlik testleri bozulmamalı.
- Bot denemesi: `override.cfg` + `tools/sim/sim_story.gd` (bkz. `ENTEGRASYON-ASAMA8-B.md`). Bittiğinde `override.cfg`'yi sil. `test.sh`'yi asla `override.cfg` varken çalıştırma.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- Rapor `docs/bolumler/A1-RAPOR.md` yazıldı ("onay bekleyen kararlar" dahil).
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.
