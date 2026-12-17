# A. Oyuncu ve Kontroller

**Dal:** `bolum/oyuncu` · **GDD:** 5, 15.5, 17.5, 18.1 (Oyuncu)

## Yapılacaklar
1. `scenes/player/player.tscn`: `CharacterBody2D`, `player` grubunda, katman 2 (player), maske yalnızca 1 (world). Yer tutucu görsel (yaklaşık 16x32 piksel dikdörtgen). Alt düğüm `HealthComponent` (max = `Balance.PLAYER_MAX_HEALTH`).
2. Hareket: yalnızca sağa/sola, yerçekimi ile zemin üzerinde. Hız `@export`. Harita sınırlarında (`WorldBounds`) durur. Oyuncu saldıramaz (GDD 5.1).
3. Kamera: oyuncuyu yatayda yumuşak takip eden `Camera2D`, harita sınırlarıyla kırpılmış. `test_map.tscn`'deki `TempCamera` düğümünü sil.
4. Dokunmatik kontroller (`scenes/ui/touch_controls/`): sol altta sanal joystick (yalnız yatay eksen kullanılır), sağ altta bağlama duyarlı etkileşim butonu (yakındaki nesnenin `get_prompt()` metnini gösterir, nesne yoksa gizli/soluk), sağ üstte menü butonu (`open_menu` eylemini tetikler). Güvenli alan (`DisplayServer.get_display_safe_area()`) ve farklı ekran oranlarına uyum. Masaüstü testi için A/D ve E tuşları da çalışır.
5. Etkileşim sistemi: oyuncuda `interactables` katmanını (6) izleyen bir `Area2D`; en yakın ve `can_interact()` true olan `Interactable` seçilir, değişince `EventBus.interaction_target_changed` yayılır; butona/E tuşuna basınca `interact(player)` çağrılır.
6. Ölüm: `HealthComponent.died` → `EventBus.player_died`, hareket durur. Can değişimi → `EventBus.player_health_changed`.
7. Oyuncuyu `test_map.tscn`'deki `Player` kapsayıcısına, `PlayerSpawn` konumunda örnekle; dokunmatik kontrolleri `UI` altına ekle.
8. `tests/test_oyuncu.gd`: en az etkileşim seçimi ve ölüm sinyali testleri.

## Kapsam dışı
HUD, Game Over ekranı (E). Kaynak toplama mantığı (B; sen yalnızca `interact()` çağırırsın).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.
