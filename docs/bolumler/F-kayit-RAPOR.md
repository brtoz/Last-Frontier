# F. Kayıt Sistemi: Rapor

Dal: `bolum/kayit`. Cihazda denenmedi (yalnızca ekransız Godot).

## Ne yapıldı
- **`SaveManager` autoload** (`scripts/save/save_manager.gd`, `project.godot`'a eklendi): `save_game() -> bool`, `load_game() -> bool` (**`await` ile çağrılmalı**, sahneyi yeniden yükler), `has_save()`, `delete_save()`. `EventBus.save_completed(ok)` / `load_completed(ok)` yayılır.
- **Dosya:** `user://save/save.json`. Zarf: `version`, `game_version`, `saved_at`, `checksum` (SHA-256), `payload` (`{"saveables": {save_id: veri}}` JSON metni; sağlama toplamı metin üzerinden, float biçimi sorun çıkarmaz). Yazma: `.tmp` → doğrula → eski dosya `.bak` → yerine taşı. Okuma: ana dosya JSON/alan/sürüm/sağlama toplamı hatalıysa `.bak`; ikisi de bozuksa `false` döner, oyun olduğu gibi devam eder, `user://save/save_log.txt` ve `push_warning` ile günlüğe yazılır (çökme yok).
- **Yükleme:** önce kayıt okunup doğrulanır (bozuksa sahneye dokunulmaz), sonra `GameState/ResourceManager/DayNightManager/JobBoard` sıfırlanır, sahne yeniden yüklenir (2 kare beklenir), veri sırayla uygulanır: `resources`, `game_state`, `day_night`, `build_site:*`, `pickup:*`, `unit_manager`, `player`, kalanı. Kayıtta olup sahnede olmayan kimlik uyarıyla atlanır; geçersiz veri atlanır.
- **Oyuncu:** `player.gd`'ye `saveable` grubu ve sözleşme eklendi (`x, y, health`, kamera yumuşatması sıfırlanır). Başka değişiklik yok.
- **Otomatik kayıt:** `day_started` (gün 1 hariç), `building_completed`, `survivor_rescued` (en az 5 sn arayla, kare sonunda yazılır); `NOTIFICATION_APPLICATION_PAUSED`, `APPLICATION_FOCUS_OUT`, `WM_CLOSE_REQUEST` (aralık gözetmeden). Yükleme sırasında, Game Over'dayken ve ana sahne dışında (testler) yazılmaz.
- **Açılış:** kayıt varsa ve ana sahne çalışıyorsa ilk kareden sonra otomatik yüklenir.
- **Yönetim ekranı:** "Kaydet" ve "Yükle" butonları + kısa yazı ("Kaydedildi" / "Kaydedilemedi" / "Kayıt bulunamadı" / "Kayıt okunamadı"). Sol sütunun altına eklendi, mevcut düzen değişmedi; yazı menü her açıldığında temizlenir.

## Test
- `tests/test_kayit.gd`: tam gidiş-dönüş (kaynak, gün/saat, istatistik, toplanmış nokta, inşaat ilerlemesi, bina canı, birlik sayı/rol/konum, kurtarılanlar, oyuncu konum/can), bilinmeyen kimlik ve bozuk veri, bozuk ana dosyada yedeğe dönüş, sağlama toplamı, eksik alan, bilinmeyen sürüm, ikisi de bozukken çökmeden devam, otomatik kayıt tetikleri ve aralığı, Game Over'da silme, menü butonları. Testler `user://save_test` kullanır ve temizler.
- `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (tüm test dosyaları).
- Geçici betikle (commit'lenmedi): gerçek ana sahnede zaman 400 kat hızlandırılıp gün 9'a kadar oynatıldı, kurtarma/inşa durumu verildi, kaydedip `load_game()` ile sahne yeniden yüklendi: kaynaklar, gün/evre, rol sayıları, kurtarılanlar, inşa noktası durumları, toplanabilir kullanımları, oyuncu konumu/canı aynı (AYNI=true).

## Kararlar, onay bekliyor
1. **Gece kaydı:** zombiler/`WaveManager` kaydedilmiyor. Gece kaydedilen oyun yüklenince `DayNightManager` `night_started` yayar ve o gecenin dalgası baştan başlar (yeni kod gerekmedi). Manuel kayıt gece de serbest.
2. **Game Over:** `game_over` yayılınca kayıt (ana, `.bak`, `.tmp`) silinir; "Yeniden Başla" yeni oyun. Game Over'dayken otomatik kayıt yazılmaz.
3. Otomatik kayıt aralığı 5 sn (`min_autosave_interval_sec`, `@export`).
4. Yükle butonu başarılıysa menü kapanır (sahne yeniden yüklenir); başarı yazısı gösterilmez.
5. Kayıt klasörü silme/yazma hatası günlüğe yazılır, oyunu kesmez.

## Bilinen eksikler
- Zombiler, dalga durumu ve birliklerin işi kaydedilmiyor (işçiler yüklemeden sonra panodan yeniden iş alır).
- Birden çok yuva, bulut, ayarlar kapsam dışı. "Açılan bölgeler / teknoloji / görev / hikâye bayrakları" MVP'de yok.
- `NOTIFICATION_APPLICATION_PAUSED` / FOCUS_OUT / WM_CLOSE_REQUEST Android'de cihazda denenmedi.
- Test sahnesinde bina düğümü adları `Buildings` altında yükleme sonrası yeniden oluşturulur (B'nin tasarımı), `Buildings` kapsayıcısındaki eski binalar `_clear()` ile silinir.

## Çekirdek değişiklik isteği
Yok.

## Diğer bölümler için
- Yeni `saveable` ekleyen bölüm: `save_id` benzersiz ve sabit olmalı. Yükleme sırası `SaveManager.LOAD_ORDER` önekleriyle (`build_site:`, `pickup:`); listede olmayanlar en sona uygulanır.
- Yükleme sırasında `load_save_data` içinden yayılan sinyaller (`day_started`, `building_completed`) otomatik kaydı tetiklemez (`is_loading()`).
- Yeni sinyal yok (`save_completed`, `load_completed` zaten vardı). `SaveManager.reload_scene_on_load`, `require_main_scene`, `save_dir` yalnızca testler içindir.
