# A. Oyuncu ve Kontroller: Rapor

**Dal:** `bolum/oyuncu`

## Ne yapıldı
- `scenes/player/player.tscn` + `scripts/player/player.gd` (`class_name Player`): `CharacterBody2D`, `player` grubu, katman 2 / maske 1, 16x32 yer tutucu, `HealthComponent` (max = `Balance.PLAYER_MAX_HEALTH`), `InteractArea` (maske 6), `Camera2D`.
- Hareket yalnızca yatay (`move_left`/`move_right`), `@export speed`/`gravity`. `WorldBounds/Left|Right` işaretçilerinde durur; doğuşta `PlayerSpawn` konumuna yerleşir (`use_spawn_marker`). Saldırı yok.
- Kamera oyuncunun çocuğu, yumuşak takip, limitler harita sınırlarından. `TempCamera` silindi.
- Dokunmatik kontroller (`scenes/ui/touch_controls/touch_controls.tscn`, betikler `scripts/ui/touch_controls/`): sol altta sanal joystick (yalnız yatay), sağ altta bağlama duyarlı etkileşim butonu (`get_prompt()` gösterir, hedef yoksa soluk/etkisiz), sağ üstte menü butonu (`open_menu`). Hepsi çoklu dokunuşa uygun (`InputEventScreenTouch/Drag`, parmak indeksi izlenir). Klavye: A/D, E, Esc.
- Güvenli alan: `DisplayServer.get_display_safe_area()` boşlukları görüntü birimine çevrilir (`TouchControls.compute_insets`), yerleşim `size_changed` ile yenilenir; yerleşim viewport boyutuna göre olduğundan farklı oranlarda çalışır.
- Etkileşim: en yakın ve `can_interact()` olan `Interactable` seçilir, değişince `EventBus.interaction_target_changed`; `interact` eylemi `interact(player)` çağırır.
- Ölüm: `HealthComponent.died` → `EventBus.player_died`, hareket ve etkileşim durur (oyuncu silinmez). Can değişimi → `EventBus.player_health_changed` (doğuşta bir kez ilk değer yayılır).
- `test_map.tscn`: `Player/Player` örneği, `UI/TouchControls` eklendi.

## Test
- `tools/check.sh`: TEMİZ. `tools/test.sh`: TEMİZ (`tests/test_oyuncu.gd`: etkileşim seçimi, sinyaller, ölüm, sınırlar, joystick eylemleri, güvenli alan).
- Başsız ortamda ana sahne yüklenip oyuncunun zemine oturduğu ve sağa yürüdüğü doğrulandı.
- **Cihazda denenmedi** (gerçek dokunmatik, çoklu parmak ve güvenli alan Android'de doğrulanmalı).

## Kararlar (onay bekliyor)
- Düğmeler `InputEventAction` yollar; dinleyen herkes `Input.is_action_pressed("interact"/"open_menu")` veya `_unhandled_input` kullanabilir. E bölümü menüyü `open_menu` ile dinlemeli.
- Joystick sabit konumlu, ölü bölge `project.godot`'taki eylem ölü bölgesi (0.2).
- Oyuncu sahne düğümü adı `Player/Player`; bulmak için `player` grubu kullanılmalı.

## Bilinen eksikler
- Yer tutucu görsel, animasyon yok. Menü butonu yazısı yer tutucu ("Menü").
- Oyuncu konumu/canı kayıt sözleşmesi (`saveable`) uygulanmadı; görev tanımında yoktu, F ile birlikte belirlenmeli.

## Çekirdek değişiklik isteği
Yok.

## Diğer bölümler için
- `interaction_target_changed(target)`: hedef `null` olabilir. `player` grubu, `Player` sınıfı (`current_target`, `is_dead`).
- Etkileşilecek nesneler `Interactable` (katman 6) olmalı; `prompt`/`get_prompt()` buton metnidir (kısa tutun, ~12 karakter).
- Dokunmatik kontroller `UI` (CanvasLayer 10) altında; E bölümü HUD'ı yerleştirirken sağ üst (menü) ve alt köşeleri boş bırakmalı.
