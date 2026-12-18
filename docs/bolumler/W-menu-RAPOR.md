# W. Menü ve Android: Rapor

**Dal:** `bolum/menu` · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (`tests/test_menu.gd`, ~110 kontrol) · **cihazda denenmedi** (Android yaşam döngüsü, geri tuşu, gerçek güvenli alan/çentik, dokunma; ekran görüntüsüne de bakılmadı, yerleşim yalnızca testle doğrulandı).

## Ne yapıldı
1. **Ana menü** (`scenes/ui/menu/main_menu.tscn`, artık ana sahne): başlık, **Devam** (kayıt yoksa gizli), **Yeni Oyun** (kayıt varsa onay sorar; onayda kaydı siler, yoksa doğrudan başlar), **Ayarlar**, **Çıkış** (onaylı; `get_tree().quit()`). Yer tutucu gece atmosferi (gökyüzü, ay, siluetler, titreyen lamba, kayan sis). `AudioManager.set_music(&"menu")`. Oyuna geçiş `test_map.tscn`; Devam, sahneyi yükleyip `SaveManager.load_game()` çağırır.
2. **Duraklatma menüsü** (`pause_menu.tscn`, `test_map` → `UI` altında): Devam, Ayarlar, Kaydet ve Ana Menü. Açılınca `get_tree().paused`; yalnız kendi duraklattığını açar (başka pencere duraklatmışsa kapanınca bozmaz). Giriş yolları: yönetim ekranının başlık satırındaki yeni **Duraklat** düğmesi (`EventBus.pause_menu_requested`), geri tuşu, uygulamanın arka plana alınması. Game Over'da açılmaz.
3. **Ayarlar ekranı** (`settings_screen.tscn`, menüden ve duraklatmadan): Ana ses, Müzik, Efekt, Ortam, Arayüz kaydırıcıları; Grafik (Düşük/Orta/Yüksek); FPS (30/60); "İpuçlarını sıfırla". `Settings` API'si, anında uygulanır. İki sütunlu (360 px yüksekliğe sığsın diye).
4. **Android yaşam döngüsü** (`scripts/app/app.gd`, autoload **`App`**): `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT` → duraklatma menüsü açılır + `SaveManager.request_autosave(true)`; geri gelince menü açık kalır. `quit_on_go_back` kapalı (`project.godot` `run/quit_on_go_back=false` + kodda). **Geri tuşu** (`NOTIFICATION_WM_GO_BACK_REQUEST`; masaüstünde menüdeyken `ui_cancel`): öncelik sırası: ayarlar → duraklatma → araç menüsü → yönetim ekranı → (diyalog/final/Game Over: işlemsiz) → duraklatma menüsünü aç. Ana menüde: ayarlar/onay açıksa kapatır, yoksa çıkış onayı.
5. **Güvenli alan ve oranlar:** HUD ve dokunmatik kontroller zaten `UiStyle.safe_insets` / `TouchControls.compute_insets` kullanıyor. Yeni ekranlar `MenuLayout.content_rect` (güvenli alan + kenar boşluğu) ile yerleşir; 640x360, 780x360 (19.5:9), 640x480 (4:3), 480x360 görüntü boyutlarında paneller görüntü içinde kalıyor (test). **Öneri (stretch):** mevcut `canvas_items` + `expand` + `integer` ölçek kalsın; telefonda tam sayı ölçek kenarlarda siyah şerit bırakabilir (ör. 2400x1080 → ×3 = 1920x1080 kullanılır). Art Bible kuralı korunuyorsa bu kabul edilmeli; aksi halde `scale_mode=fractional` denenip pikselli görüntü kalitesine bakılmalı. Cihazda görülmeden değiştirmedim.
6. **İlk oyun ipuçları** (`hint_overlay.tscn`, `test_map` → `UI` altında): hareket, Kullan, inşa, menü; 3 sn sonra, 12 sn arayla, 7 sn görünür; dokunuşu engellemez; oyun duraklıyken ilerlemez; `StoryState.chapter <= 1` iken. Görüldü kaydı `user://hints.cfg` (`HintStore`), Ayarlar'dan sıfırlanır.
7. **Test:** `tests/test_menu.gd`: menü düğmeleri (kayıt var/yok, ≥32 px), yeni oyun onayı ve kayıt silme, Devam isteği, ayar kaydırıcıları/kalite/FPS → `Settings`, duraklatma ve duraklatmanın korunması, geri tuşu öncelikleri, Duraklat düğmesi, Game Over, Kaydet ve Ana Menü, arka plana alınca kayıt, güvenli alan hesabı, 4 oranda yerleşim, ipuçlarının bir kez gösterilmesi ve sıfırlanması. Gerçek kayıt/ayar/ipucu dosyalarına dokunmaz.

## Ortak dosyalara dokunuşlar
- `project.godot`: ana sahne → `main_menu.tscn`; `App` autoload (en sonda); `run/quit_on_go_back=false`.
- `scripts/core/event_bus.gd`: W bloğuna `pause_menu_requested`.
- `scripts/ui/management_menu.gd`: başlık satırına **Duraklat** düğmesi (`pause_button()`), izin verilen küçük ekleme.
- `scenes/world/test_map.tscn`: `UI` altına `HintOverlay` (yönetim menüsünün önüne) ve `PauseMenu` (GameOver'ın önüne).

## Kararlar (onay bekliyor)
1. Ana sahne artık menü; `SaveManager`'ın "ana sahne = oyun" varsayımı yüzünden `App`, oyuna girince `SaveManager.require_main_scene = false`, menüye dönünce `true` yapar (menüde boş dünya kaydın üstüne yazılmasın). `test_map` doğrudan açılırsa (F6) `App` bunu da algılar.
2. Çıkış düğmesi de onay sorar; geri tuşuyla çıkış onayı açıkken ikinci geri onayı **kapatır** (çıkmaz).
3. Arka plana alınınca oyun duraklatma menüsüyle duraklar (menü açık kalır); diyalog açıkken geri tuşu işlemsiz (diyalog atlanamaz).
4. İpuçları zamanlayıcıyla sırayla gösterilir (olay tetikli değil); hikâye bölümü 0 ve 1'de.
5. "Kaydet ve Ana Menü" kayıt başarısızsa menüye dönmez, "Kaydedilemedi" yazar.
6. Ana menü Devam düğmesi kayıt yoksa gizlenir (pasif değil).

## Bilinen eksikler
- Cihazda denenmedi: arka plana alma/geri tuşu bildirimleri, çentik, kaydırıcı dokunuşu gerçek cihazda doğrulanmalı. Görsel yer tutucu.
- Arka plana almada kayıt iki kez tetiklenebilir (`SaveManager` kendi bildirimiyle de yazar); zararsız.
- `Devam`, sahneyi iki kez yükler (geçiş + `load_game` yeniden yükleme); kısa bir takılma olabilir.
- Android'de "çıkış"ın gerçekten kapandığı cihazda görülmedi.

## Çekirdek değişiklik isteği
- Önerim: `SaveManager._is_game_scene()` ana sahne yerine `test_map` yolunu (ya da bir "oyun sahnesi" grubunu) tanısın; şimdilik `App` bayrakla çözüyor.
- Önerim: `Settings`'e ipucu bayrağı eklenirse `HintStore` ayrı dosya yerine oraya taşınabilir.

## Diğer bölümler için
- Yeni sinyal: `EventBus.pause_menu_requested`. Yeni autoload: `App` (`start_new_game`, `continue_game`, `go_main_menu`, `quit_game`, `handle_back`). Yeni gruplar: `main_menu`, `pause_menu`, `settings_screen`. Yeni sahneler: `scenes/ui/menu/{main_menu,pause_menu,settings_screen,hint_overlay}.tscn`.
- Yeni pencere ekleyen bölümler geri tuşunda kapanmasını istiyorsa `App.handle_back()` listesine eklenmeli (`is_open()`/`close()` taşıyan `UI/<Ad>` düğümü).
- Menü müziği: `AudioManager.set_music(&"menu")`; oyuna geçince `day`/`night` ayarlanır.
