# F. Kayıt Sistemi

**Dal:** `bolum/kayit` · **GDD:** 16, 17.5, 18.1 (Kayıt), 18.2

Önce oku: `docs/MIMARI.md` (özellikle "Kayıt sözleşmesi"), `docs/KARARLAR.md`, tüm `docs/bolumler/*-RAPOR.md` dosyalarının kayıtla ilgili kısımları.

## Mevcut durum
Şu düğümler `saveable` grubunda ve sözleşmeyi (`get_save_id`, `get_save_data`, `load_save_data`) zaten uyguluyor: `GameState`, `ResourceManager`, `DayNightManager` (autoload'lar), her `BuildSite`, her `ResourcePickup`, `UnitManager` (birlikler ve kurtarılanlar). Zombiler ve `WaveManager` kaydedilmiyor (C raporu). Oyuncu henüz kaydedilmiyor.

## Yapılacaklar
1. **`SaveManager` autoload** (`scripts/save/save_manager.gd`). `project.godot` `[autoload]` bölümüne kendin ekle (bu ortak dosyada sana tanınan istisna). API: `save_game() -> bool`, `load_game() -> bool`, `has_save() -> bool`, `delete_save()`. Sonuçta `EventBus.save_completed(ok)` / `load_completed(ok)` yayılır.
2. **Dosya biçimi:** `user://save/` altında JSON. İçinde biçim sürümü, oyun sürümü, tarih ve her `saveable` düğümün verisi `{save_id: data}`. Bozulmaya karşı (GDD 16): önce geçici dosyaya yaz, sonra yerine taşı; önceki kayıt `.bak` olarak dursun; yüklerken ana dosya okunamaz veya bozuksa (JSON hatası, eksik alan, sağlama toplamı tutmuyor) yedeğe dön; ikisi de bozuksa yeni oyun başlar ve hata günlüğe yazılır, oyun çökmez.
3. **Yükleme akışı:** sahneyi yeniden yükle (`GameState.restart` benzeri, ama autoload'ları sıfırlayıp ardından veriyi uygula), sonra tüm `saveable` düğümlere `load_save_data` çağır. Sıra önemli: önce autoload'lar (kaynak, gün/gece, oyun durumu), sonra inşa noktaları, sonra `UnitManager`, sonra oyuncu. Kayıtta olup sahnede bulunmayan kimlikler uyarıyla atlanır; sahnede olup kayıtta olmayanlar varsayılan hâlinde kalır.
4. **Oyuncu kaydı:** `scripts/player/player.gd`'ye kayıt sözleşmesini ekle (konum ve can). A'nın dosyasında sana tanınan tek istisna bu; başka bir şeyi değiştirme.
5. **Otomatik kayıt (GDD 16):** her gün doğumunda (`day_started`, gün 1 hariç), uygulama arka plana alınınca / kapatılırken (`NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_CLOSE_REQUEST`, `NOTIFICATION_APPLICATION_FOCUS_OUT`) ve önemli olaylarda (bina tamamlandı, hayatta kalan kurtarıldı; art arda kaydı önlemek için en az birkaç saniye aralıkla).
6. **Oyun açılışı:** kayıt varsa otomatik yükle ve kaldığı yerden devam et (ana menü MVP'de yok).
7. **Yönetim ekranına "Kaydet" ve "Yükle" butonları** (`scripts/ui/management_menu.gd`, E'nin dosyasında sana tanınan istisna; mevcut düzeni bozmadan ekle). Sonuç kısa bir yazıyla gösterilsin ("Kaydedildi" / "Kayıt bulunamadı").
8. **Kararını verip raporda "karar, onay bekliyor" olarak yazacakların** (GDD'de yok):
   - Gece kaydı: zombiler kaydedilmiyor. Gece kaydedip yükleyince ne olur? (Öneri: gece kaydedilen oyun yüklenince o gecenin dalgası baştan başlar; manuel kayıt gece de serbest.)
   - Game Over sonrası kayıt: ölünce kayıt silinir mi (yeni oyun), yoksa son otomatik kayıttan devam mı? (Öneri: Game Over'da kayıt silinir, "Yeniden Başla" yeni oyun başlatır; GDD 1.2 "oyuncunun ölümü oyunun sona ermesine neden olur".)
9. `tests/test_kayit.gd`: tam gidiş-dönüş (kaynak, gün/saat, bina durumu ve inşaat ilerlemesi, birlik rolleri ve konumları, kurtarılanlar, toplanmış kaynak noktaları, oyuncu konumu ve canı), bozuk ana dosyada yedeğe dönüş, ikisi de bozukken çökmeden yeni oyun, otomatik kaydın tetiklenmesi. Testler gerçek `user://` dizinini kirletmemeli (test için ayrı yol kullan).
10. Kontrol: `tools/check.sh`, `tools/test.sh` TEMİZ. Ek olarak test haritasında birkaç gün oynatıp kaydet, yükle ve durumun aynı olduğunu bir betikle doğrula (geçici betik, commit'leme), sonucu rapora yaz.

## Kapsam dışı
Birden çok kayıt yuvası, bulut kaydı, ayarlar dosyası.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.
