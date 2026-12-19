# B1. Arayüz 4 ve Çeviri (RAPOR)

**Dal:** `bolum/arayuz4` · **Durum:** bitti · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (yeni `tests/test_arayuz4.gd` dahil). **Android cihazda denenmedi.** Dokunma, güvenli alan ve gerçek ekran ölçeği cihazda görülmedi.

## Ne yapıldı
1. **HUD durum satırı** (`scripts/ui/hud.gd`). Kaynakların altında tek satır, panel genişliği değişmedi (~250 px, 640x360). Satırda soldan sağa:
   - Moral: kademe simgesi (düşük/normal/yüksek yüz) ve değer, kademe rengiyle. `morale_changed` ile güncellenir.
   - Hava: bugünün simgesi → yarının tahmini (açık/yağmur/sis). `weather_changed` ve `weather_forecast_changed` ile güncellenir.
   - Nüfus: simge + `nüfus/sınır`. Sınır dolunca LAMP rengine döner. `population_cap_changed`, `population_changed`, `unit_spawned` ve `survivor_rescued` ile güncellenir.
   - Dalga yönü: Telsiz Yükselticisi varsa (`Equipment.has(&"telsiz_yukseltici")`) `WaveManager.next_wave_sides()` ok simgeleriyle gösterilir; önce ana yön, sonra ikinci yön. `day_started`, `night_started`, `equipment_found` ve `story_chapter_changed` ile yenilenir. WaveManager `wave_manager` grubunda ya da `Systems/WaveManager` yolunda aranır.
   - Ayrıntılar simgelerin ipucu metninde: "Moral: 24 (Düşük)", "Bugün: Yağmurlu", "Nüfus: 3/10", "Gece sürüsü soldan gelecek".
2. **Bildirimler** (mevcut HUD bildirim satırı):
   - Enfeksiyon: `unit_infected` → "X enfekte oldu: doktor ve ilaç gerekli".
   - Enfeksiyon uyarısı: `unit_infection_warning` → "X yarın ölecek, ilaç gerekli". 1'den fazla gün kaldıysa "X N gün sonra ölecek…".
   - İyileşme: `unit_cured`.
   - Ekipman bulundu: `equipment_found`.
   - Gizli oda bulundu: `secret_found`.
   - Nüfus sınırı doldu: yalnız sınıra ulaşıldığı an, bir kez.
   - Hava: bir gün önceden "Yarın yağmur/sis bekleniyor" (KARARLAR 58).
   - Moral kademe değişimi.
   - Çanta teslimi: `bag_deposited` → "Depoya: +6 Odun, +2 Metal" (A3'ün önerisi).
   - Birlik adı `UiStyle.unit_label(unit)` ile verilir: rol + rolündeki sıra, örneğin "Asker 2".
3. **Yönetim ekranı** (`scripts/ui/management_menu.gd`):
   - **Birlikler sekmesi, yeni "Yerleşim" bölümü:**
     - Moral: değer, kademe ve etkisi ("Etki: iş ×0.85, hasar ×0.9"; değerler `SettlementConfig`'ten okunur).
     - Son olaylar: `Settlement.recent`, en yeni üstte, en çok 5 tane. Biçim "-4: Yağmurlu gün (Gün 1)"; `reason` `tr()` ile basılır.
     - Nüfus/sınır ve Karargâh seviyesi.
     - Enfekte birlikler: kalan gün ve durum (tedavi ediliyor / doktor bekliyor / ilaç yok); son gün kırmızı.
     - Eşlik: başlık "Eşlik: n/2", her asker için aç/kapa düğmesi. Sınır dolunca kapalı düğmeler devre dışı kalır; düğme `UnitManager.set_escort` çağırır.
   - **Kışla nedeni:** Kışla yoksa dönüşüm düğmelerinin altında "Asker eğitmek için Kışla gerekli" yazar (A2).
   - **Binalar sekmesi:**
     - Jeneratör: "tamam, çalışıyor, atölyeler +%15" ya da "yakıt yok, durdu".
     - Atölye: ikinci satırda "Sabah depoya: +N Odun" (`Workshop.pending`).
   - **Sekmeler:** yedinci sekme Ekipman eklendi. Sekme düğmelerinin yatay iç boşluğu 3 px'e indi; yedi sekme 480 px genişlikte İngilizcede de sığıyor.
4. **Ekipman sayfası:**
   - `Equipment.catalog()` sırasıyla bir başlık ("Bulunan ekipman: n/8") ve her ekipman için bir satır.
   - Bulunan: 32 px simge (`assets/ui/equipment/`, 2x), ad ve açıklama.
   - Bulunmayan: "?" simgesi (`icon_unknown`), ad "?" ve "Gizli bir odada bulunabilir.".
   - `equipment_found` ile yenilenir.
5. **Görev satırı:**
   - Game Over'a "Tamamlanan görevler: N" satırı eklendi.
   - Sonsöz ekranında aynı satır ayrı gösteriliyor. Önceki özet satırındaki "Tamamlanan görev N" kısmı tekrar olmasın diye kaldırıldı.
   - Sayı `GameOverScreen.completed_quest_count()` ile hesaplanır: `QuestManager.completed_quests().size()` ile `GameState.stats.quests_completed`'in büyüğü. Görev yöneticisi yoksa istatistik kullanılır.
6. **İpuçları** (`scripts/ui/menu/hint_overlay.gd`, X1 sistemi, `Settings.hints`):
   - Altı yeni tek seferlik bağlamsal ipucu: `morale`, `infection`, `weather`, `secret`, `equipment`, `population`.
   - Tetikler: ilk nedenli moral olayı ya da kademe değişimi; `unit_infected`; yağmurlu/sisli hava ya da tahmin; bir gizli oda hedef seçilince ya da `secret_found`; `equipment_found`; nüfus sınıra ulaşınca.
   - İlgili olayda sıraya girerler (`request_hint`), bölüm sınırı yoktur ve ilk oyun ipuçlarından önce gösterilirler.
   - İpucu balonu HUD'la çakışıyorsa önce HUD'un sağına kaçıyor, yer yoksa HUD ve bildirimlerin altına iniyor. HUD uzayınca balon bildirim satırlarını örtüyordu, bu düzeltildi.
   - **Çanta ipucu:** A3'ün dokunmatik göstergesinde olduğu gibi bırakıldı, çünkü `scripts/ui/touch_controls/` B1'in klasörü değil. Kimliği `bag`, kaydı aynı Settings'te, yani ipucu sistemiyle uyumlu. Ayrıca HUD'a "Depoya: …" bildirimi eklendi.
7. **Çeviri:**
   - 65 yeni arayüz anahtarı `locale/en_ui.po` sonuna `# --- B1 ---` başlığı altında eklendi.
   - A1'in moral nedenleri de bunların içinde. Çıkarıcı bu nedenleri bulsun diye `ManagementMenu.MORALE_REASONS` listesi `# i18n` ile işaretlendi.
   - Sonsöz özetinin eski anahtarı kaldırıldı; yeni anahtar B1 bölümünde.
   - `en_content.po`'da A1–A4'ten eksik veri metni yok; çıkarıcı "eksik 0" veriyor, bu yüzden B1 içerik girdisi eklemedi.
   - `locale/SOZLUK.md`'ye moral, enfekte, eşlik, ekipman ("Gear" sekme), gizli oda, nüfus, hava tahmini, Karargâh (Headquarters/HQ), Kışla ve çanta eklendi.
8. **İkonlar** (16x16, alfa yalnız 0/255):
   - Dosyalar: `assets/ui/icon_{morale_low,morale_normal,morale_high,weather_clear,weather_rain,weather_fog,population,wave_left,wave_right,infected,unknown}.png`.
   - Üreteç: `assets/ui/src/gen_b1_icons.py` (PIL, belirlenimci). Çalıştırma: `python3 assets/ui/src/gen_b1_icons.py`.

## Nasıl test edildi
`tests/test_arayuz4.gd` testi `test_map`'i SubViewport'ta açar:
- **HUD:** moral düşük/yüksek kademesi ve bildirimi; bugünün havası, yarının tahmini ve sis/yağmur uyarısı; nüfus metni, sınır değişince güncellenmesi ve "sınır doldu" bildirimi; Telsiz Yükselticisi yokken dalga yönünün gizli, varken `next_wave_sides()` ile aynı olması.
- **Bildirimler:** enfekte, "X yarın ölecek, ilaç gerekli", 2 gün kala uyarı, iyileşme, ekipman, gizli oda, çanta teslimi.
- **Yönetim ekranı:**
  - moral satırı, etkisi ve iki son olay (sıra, çevrilmiş neden);
  - nüfus satırı ve Karargâh seviyesi;
  - enfekte satırı (kalan gün, son gün);
  - 3 askerle Eşlik: 2 açılınca üçüncü devre dışı, basılsa da sınır aşılmıyor, biri kapanınca üçüncü açılıyor.
- **Ekipman sayfası:** 8 satırın hepsi "?" ve `unknown` simgesi, başlık 0/8. Fener verilince ad, açıklama ve simge doğru, kalan 7 "?", başlık 1/8.
- **Görev satırı:** Game Over'da ve sonsöz ekranında görev satırı var; özet satırında tekrar yok.
- **İpuçları:** sıraya girme, aynı ipucunun iki kez girmemesi, gösterim, görüldü kaydı. Test ayrı bir ipucu dosyası kullanır (`HintStore.path`), gerçek ayarlara dokunmaz.
- **İngilizce (Y1 yöntemi):** `test_dil_arayuz.gd`'nin `check_english`/`check_overflow` işlevleri 640x360, 780x360 ve 480x360'ta dolu durumda çalıştırılır: HUD, yönetim (Birlikler, Binalar, Ekipman), altı ipucu balonu ve Game Over. Ayrıca yedi sekme düğmesinin metni düğmeye sığıyor. `test_dil_arayuz.gd` de bütün sekmeleri (yeni Ekipman dahil) zaten tarıyor.
- **Değişen eski test:** `tests/test_arayuz3.gd` sonsöz denetimi "Tamamlanan görev 5" yerine yeni ayrı görev satırını denetliyor.
- **Ekran görüntüleri** (xvfb, 1280x720, TR ve EN): `docs/bolumler/B1-ekran/{tr,en}_01_hud_gunduz`, `_02_hud_yagmur`, `_03_yonetim_moral`, `_04_yonetim_enfekte_eslik`, `_05_ekipman`, `_06_binalar`, `_07_game_over`. Yeniden üretme: `xvfb-run -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 res://scenes/ui/dev/b1_screenshots.tscn -- --lang en`.

## Bilinen eksikler
- **Cihazda denenmedi.**
- Sonsöz ekranında yalnız görev satırı eklendi; ekran yeniden düzenlenmedi.
- Moral ayrıntısı ve enfekte listesi Birlikler sekmesinde, uzun sayfada kaydırılarak görülüyor. Ayrı bir "Yerleşim" sekmesi sekme sayısını 8'e çıkarırdı, bu yüzden açılmadı.
- Birlik adları "Asker 2" gibi rol + sıra. Birlik ölünce sıra kayar; kalıcı ad yok.
- Ekipman satırları `Equipment.catalog()` sırasıyla diziliyor (bulunanlar ayrıca öne alınmıyor).

## Çekirdek değişiklik istekleri
Yok. Yalnız okuma API'leri (`Settlement`, `Weather`, `Equipment`, `UnitManager`, `WaveManager`, `Workshop`, `Generator`, `Barracks`) kullanıldı; başka bölümün dosyasına dokunulmadı.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal ve grup yok.**
- **Yeni yardımcılar:**
  - `UiStyle.unit_label(unit)`.
  - `Hud.morale_tier_name()`, `Hud.morale_color()`, `Hud.weather_name()`, `Hud.MORALE_ICONS`, `Hud.WEATHER_ICONS`.
  - `HintOverlay.request_hint(id)`, `HintOverlay.CONTEXT_HINTS`.
  - `GameOverScreen.completed_quest_count(tree, stats)`.
  - `ManagementMenu.TAB_EQUIPMENT`.
- **Yeni sahne:** `scenes/ui/dev/b1_screenshots.tscn` (yalnız ekran görüntüsü aracı, oyunda kullanılmıyor).
- **Moral nedenleri:** A1 yeni bir moral nedeni (`reason_*`) eklerse `ManagementMenu.MORALE_REASONS` listesine ve `en_ui.po`'ya da eklenmeli; yoksa Türkçe görünür.
- **B2:** sonsöz ekranına yeni bir öğe eklenirse, ekrandaki görev satırı (`_quests`) özet satırının üstünde duruyor.
- **B3:** `SettlementConfig` çarpanları değişirse yönetim ekranındaki etki metni kendiliğinden güncellenir.

## Onay bekleyen kararlar
1. **Ekipman sekmesinin İngilizce adı "Gear".** Yedi sekme dar ekrana sığsın diye kısa tutuldu. Metinlerde "equipment" kullanılıyor ("Equipment found: 4/8").
2. **HUD'da moral simgesinin yanında sayı (0–100) var,** kademe adı yazmıyor; kademe yüz simgesi ve renkle anlaşılıyor, adı simgenin ipucu metninde.
3. **Dalga yönü ok simgeleriyle gösteriliyor:** ← soldan gelecek, → sağdan gelecek. İki yönden geliyorsa ikisi de çiziliyor, önce kalabalık olan.
4. **Nüfus sınırı bildirimi** yalnız sınıra ulaşıldığı an bir kez veriliyor ("Nüfus sınırı doldu (10/10): Karargâhı geliştir"); sınır artınca ya da biri ölünce yeniden etkinleşiyor.
5. **Hava uyarısı** yalnız yarın yağmur ya da sis varsa veriliyor; açık hava bildirilmiyor.
6. **Çanta ipucu A3'ün göstergesinde kaldı,** taşınmadı.
7. **Bulunmayan ekipmanda "?" adının altında kısa bir yönlendirme var:** "Gizli bir odada bulunabilir."
8. **Sonsöz özetinden "Tamamlanan görev" kısmı çıkarıldı,** ayrı satıra taşındı.
9. **Görev sayısı** görev yöneticisi listesiyle oturum istatistiğinin büyüğü. Eski kayıtlarda istatistik eksik olsa bile liste doğru sayıyı verir.
10. **Eşlik düğmesi metni** "Eşlik: açık/kapalı" ("Escort: on/off"); düğme başına bir asker.
