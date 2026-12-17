# E. Arayüz

**Dal:** `bolum/arayuz` · **GDD:** 5.4, 15, 18.1 (UI, Oyun Sonu)

Önce oku: `docs/MIMARI.md` (özellikle "Birlik yönetimi sözleşmesi"), `docs/KARARLAR.md`, `docs/ART-BIBLE.md` (UI bölümü, palet), raporlar `docs/bolumler/A-oyuncu-RAPOR.md`, `B-insa-RAPOR.md`, `C-zombi-RAPOR.md`.

D (birlikler) aynı anda geliştiriliyor; `UnitManager` henüz yok. Ona yalnızca MIMARI'deki sözleşme üzerinden bağlan; bulunamazsa (null) ilgili bölüm gizlenir, hata vermez. Testte sahte bir `unit_manager` düğümüyle dene.

## Yapılacaklar
1. **HUD** (`scenes/ui/hud.tscn`, `test_map.tscn` → `UI` altına): gün sayısı, saat ve gündüz/gece göstergesi (`DayNightManager.clock_hours()`, `is_night()`), odun ve metal (`EventBus.resource_changed`; diğer kaynaklar kolayca eklenebilir yapıda ama MVP'de gizli), oyuncu canı (`EventBus.player_health_changed`). Aktif görev alanı yok (görev sistemi MVP'de yok).
2. Yerleşim: A'nın dokunmatik kontrolleri sol alt (joystick), sağ alt (etkileşim) ve sağ üst (menü) köşelerdedir; HUD bunlarla çakışmaz. Güvenli alan (A'nın `TouchControls.compute_insets` yardımcısını yeniden kullanabilirsin) ve farklı ekran oranları. Okunaklı yazı (640x360'ta en az 8-10 px yükseklik).
3. **Yönetim ekranı** (`scenes/ui/management_menu.tscn`): `open_menu` eylemiyle açılır/kapanır (A'nın menü butonu bu eylemi yollar). İçerik (GDD 15.2, MVP kadarı): nüfus ve rol sayıları, işçi↔asker dönüştürme butonları (`UnitManager.change_role`, `can_change_role` false ise buton pasif), kaynak durumu, bina listesi (`build_sites` grubu: ad ve durum boş/inşa ediliyor %/tamam). Açıkken oyun duraklatılır (`get_tree().paused`); menü `process_mode = ALWAYS`. Raporda "karar" olarak belirt.
4. **Game Over ekranı** (`scenes/ui/game_over.tscn`): `EventBus.game_over(stats)` ile açılır, oyunu duraklatır. Gösterir: gün, kurtarılan insan, toplam kaynaklar, öldürülen zombi, hayatta kalma süresi (dk:sn). "Yeniden Başla" butonu `EventBus.game_restart_requested` yayar (GameState sahneyi yeniden yükler).
5. Tüm butonlar dokunmatik dostu (en az ~32 px yükseklik sanal piksel). Klavye/fare yalnızca masaüstü testi için.
6. `tests/test_arayuz.gd`: HUD'un sinyallerle güncellenmesi, menünün aç/kapa ve duraklatması, rol butonlarının sahte UnitManager ile çalışması ve null'da gizlenmesi, Game Over'ın istatistikleri göstermesi ve yeniden başlatma sinyali.

## Kapsam dışı
İnşaat ekranı ve görev ekranı (GDD 15.3, 15.4; MVP sonrası), kaydet/yükle butonları (F ekleyecek), ayarlar.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.
