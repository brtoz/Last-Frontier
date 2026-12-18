# R. Arayüz 3: Rapor

**Dal:** `bolum/arayuz3` · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (`tests/test_arayuz3.gd` ~110 kontrol) · **cihazda denenmedi** (gerçek dokunma, güvenli alan, Android'de doğrulanmalı). xvfb ile 1280x720 (640x360 ölçekli) ekran görüntülerine bakıldı: diyalog (seçenekli), Görevler, Araştırma, Binalar sekmeleri ve final ekranı okunaklı, ekrana sığıyor.

## Ne yapıldı
Yalnız `scripts/ui/`, `scenes/ui/`, `tests/`, bu rapor; istisnalar aşağıda (araç, `EventBus` R bloğu, `test_map.tscn` UI kapsayıcısı).

1. **Diyalog kutusu** (`dialogue_box.gd`, grup `dialogue_box`): `dialogue_requested` kuyruğa alınır, sırayla gösterilir. Konuşan adı + metin + yer tutucu portre (ada göre renkli, baş harfli); konuşan boşsa anlatıcı (portresiz). Ekrana dokunmak (veya `interact`) ilerletir; `choices` varsa son satırdan sonra ≥32 px düğmeler. Bitişte `dialogue_finished(id, choice)` (seçeneksiz -1). Satırsız ve seçeneksiz diyalog hemen biter (akış takılmaz). Bitiş işleyicisinin yeni diyalog istemesi (zincir) sırayla çalışır. `pauses_game` oyunu durdurur (kutu `PROCESS_MODE_ALWAYS`); kutu yalnız kendi duraklattığını açar, yönetim menüsü açıksa açmaz. **Dokunmatik engeli:** açıkken kardeş `TouchControls` gizlenir, basılı `move_left/right/interact` bırakılır, `open_menu` yutulur; bitince geri gelir. `game_over` kuyruğu temizler.
2. **Görev ekranı:** yönetim menüsüne **Görevler** sekmesi (`quest_page.gd`): Ana görev (açıklama + hedef listesi: ✓ biten, ► etkin ilerlemesiyle, · sıradakiler), Yan görevler, Tamamlananlar, Başarısız. Alt sekme **Belgeler**: `QuestManager.documents()` düğme listesi + kaydırılabilir okuyucu. Menü açıkken sinyallerle (`quest_*`, `document_found`) güncellenir.
3. **HUD görev satırı:** panelde bölge satırının altında "Görev: <hedef> p/g" (hedef tek adımlıksa p/g yok). Etkin ana görev, yoksa ilk etkin görev. `quest_started/progressed/completed/failed` ile güncellenir; başlama ve bitişte bildirim ("Yeni görev: …", "Görev tamamlandı: …").
4. **Geliştirme:** Binalar sekmesinin altında "Geliştirme" bölümü, kurulu her bina için: seviye (Sv.1/3), sonraki seviye maliyeti ve etkisi ("can ×1.5"), neden (araştırma gerekli / kaynak eksik), "Geliştir" düğmesi (`can_upgrade`/`start_upgrade`); geliştirilirken yüzde, en üst seviyede "en üst seviye". Mevcut bina satırları (Label) değişmedi.
5. **Araştırma ekranı:** **Araştırma** sekmesi (`research_page.gd`): dallara göre liste, durum renkle (kilitli soluk / uygun normal / sürüyor LAMP / bitti GOOD), maliyet + süre + açıklama, başlatılamama nedeni (`block_reason`), Başlat / İptal, aktif araştırma çubuğu, Araştırma Masası yoksa kırmızı uyarı.
6. **Araç yolculuk seçimi:** `Vehicle` "Sür" noktası `EventBus.vehicle_menu_requested(vehicle)` yayar; `VehicleMenu` hedef listesini açar (bölge adı, yakıt, neden: "Yalnız gündüz" / "N yakıt eksik" / "Araç yerleşimde değil"), seçilince `travel_to`, oyun duraklar. Tabela gizlendi.
7. **Final ekranı** (`ending_screen.gd`): `story_ending_reached` → kararan ekran (tween), başlık, kaydırılabilir sonsöz, `GameState.stats` özeti (gün, kurtarılan, öldürülen zombi, tamamlanan görev, süre), **Devam Et** (serbest oyun) ve **Yeni Oyun** (kaydı siler, `game_restart_requested`). Açık diyalog varsa bitmesini bekler.
8. **Hata düzeltmesi (K/E kodunda):** `management_menu.gd` ve `game_over.gd` karartma `ColorRect`'i `set_anchors_preset` ile boyutsuz kalıyordu (arka plan hiç kararmıyordu); `set_anchors_and_offsets_preset` yapıldı. Menü ve Game Over artık gerçekten kararıyor.

## Çekirdek/başka bölüm dosyalarına dokunuşlar
- `scripts/world/vehicle/vehicle.gd` (izin verilen istisna): `SELECT` noktası artık etkileşimsiz ve her zaman gizli; `DRIVE` noktası `menu_available()` ise `vehicle_menu_requested` yayar, değilse eski davranış (seçili hedefe git, arayüzsüz sahne); `DRIVE` istemi menü varken "Sür: hedef seç". `select_next()`/`selected_destination()` API'si duruyor.
- `scripts/core/event_bus.gd`: R bloğuna `vehicle_menu_requested(vehicle: Node)`.
- `scenes/world/test_map.tscn`: `UI` altına `DialogueBox`, `VehicleMenu`, `EndingScreen` (GameOver'ın önüne).
- `tests/test_dunya2.gd`: iki beklenti değişti: (a) "araç yerleşimde, Selector görünür" → Selector gizli; (b) "tabela dokunuşu sıradaki hedefe geçirir" → tabela etkileşimsiz, `select_next()` sıradakine geçirir.

## Kararlar (onay bekliyor)
1. Yolculuk ve final ekranı oyunu duraklatır (yönetim ekranı gibi); araç yolculuğu seçilince ekran kapanır.
2. Diyalog açıkken dokunmatik kontroller **gizlenir** (A'nın dosyasına dokunmamak için); yönetim menüsü açılamaz.
3. Final, açık/bekleyen diyalog bitene kadar bekler; "Devam Et"ten sonra yeni final (ikinci final) gösterilebilir. Aynı finali tekrar yayarsa Q'nun sorumluluğu.
4. "Yeni Oyun" mevcut kaydı siler (KARARLAR #14 ile tutarlı; Game Over'daki "Yeniden Başla" da aynı şekilde siliyor).
5. HUD görev satırı yan görevi yalnız ana görev yokken gösterir.
6. Geliştirme düğmeleri ayrı "Geliştirme" bölümünde (bina satırları aynı kaldı).
7. Karartma düzeltmesi (yukarıdaki 8) görünümü değiştirir: menü arkası artık %70 karanlık, Game Over %85.

## Bilinen eksikler
- Yer tutucu görünüm (portre renkli kare + harf, simge yok). Diyalog metni daktilo efektsiz.
- Araştırma çubuğu ve geliştirme yüzdesi menü açıkken oyun duraklı olduğundan yalnız açılış/olayda güncellenir.
- Klavyeyle `interact` diyaloğu ilerletir ama seçimde düğmeye dokunmak gerekir (masaüstü testi için yeterli).
- Cihazda denenmedi.

## Çekirdek değişiklik isteği
Yok. (Öneri: `TouchControls` bir "devre dışı" bayrağı sunarsa diyalog kutusu gizlemek yerine onu kullanabilir.)

## Diğer bölümler için
- Yeni sinyal: `EventBus.vehicle_menu_requested(vehicle)`. Yeni grup: `dialogue_box` (`DialogueBox.is_busy()`, sinyal `idle`).
- Yeni sahneler: `scenes/ui/dialogue_box.tscn`, `vehicle_menu.tscn`, `ending_screen.tscn` (üçü de `test_map` `UI` altında).
- Q: diyalog/final için ek bir şey gerekmez; `dialogue_requested` ve `story_ending_reached` yeterli. Belge metinleri `DocumentData.text`, görev hedef metni `QuestObjective.description` olarak gösterilir (kısa tutun, HUD'da tek satır/iki satır).
- Araç sahneyi yeniden kullanan sahnelerde `VehicleMenu` yoksa "Sür" eskisi gibi en yakın hedefe gider.
