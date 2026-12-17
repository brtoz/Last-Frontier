# E. Arayüz: Rapor

**Dal:** `bolum/arayuz` · **Durum:** görev tanımındaki 6 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ · **cihazda denenmedi** (gerçek dokunma, güvenli alan ve ekran oranları Android'de doğrulanmalı; görsel çıktıya da bakılamadı, ekransız çalışıldı).

## Ne yapıldı
| Dosya | İçerik |
|---|---|
| `scripts/ui/ui_style.gd` | `UiStyle`: ART-BIBLE paleti, yazı boyutu (10 px, başlık 14), tema, düğme/etiket üreticileri, kaynak ve rol adları, saat/süre biçimleri, `safe_insets()` (A'nın `TouchControls.compute_insets` yardımcısını kullanır). |
| `scenes/ui/hud.tscn`, `scripts/ui/hud.gd` | `Hud`: sol üst panel. Gün, saat (`clock_hours()`), gündüz/gece (renkli işaret + yazı), odun ve metal (`resource_changed`), can çubuğu (`player_health_changed`, yeşil/sarı/kırmızı). `shown_resources` listesiyle kaynak eklenir (yiyecek, mühimmat, ilaç, yakıt için ad/renk hazır, MVP'de gizli). İlk değerler doğrudan okunur (sinyal kaçsa bile doğru). Aktif görev alanı yok. |
| `scenes/ui/management_menu.tscn`, `scripts/ui/management_menu.gd` | `ManagementMenu`: nüfus ve rol sayıları, "İşçiyi Asker Yap" / "Askeri İşçi Yap" (`can_change_role` false ise pasif), kaynak durumu, bina listesi (`build_sites` grubu: ad, sol/sağ, boş / inşa ediliyor %N / tamam; soldan sağa sıralı, kaydırılabilir). Açılınca `get_tree().paused = true`, `process_mode = ALWAYS`. `UnitManager` yoksa nüfus bölümü gizlenir, hata yok. |
| `scenes/ui/game_over.tscn`, `scripts/ui/game_over.gd` | `GameOverScreen`: `EventBus.game_over(stats)` ile açılır, oyunu duraklatır. Gün, kurtarılan insan, toplam kaynaklar, öldürülen zombi, hayatta kalma süresi (dk:sn). "Yeniden Başla" `game_restart_requested` yayar (bir kez; sonra pasif). |
| `scenes/world/test_map.tscn` | `UI` altına `Hud` (TouchControls'tan önce, altta çizilir), `ManagementMenu`, `GameOver` (üstte) eklendi. |
| `tests/test_arayuz.gd` | ~95 kontrol (aşağıda). |

Sahnelerin kökü `.tscn`'de, çocuk düğümler kodla kuruluyor (yer tutucu arayüz; elle `.tscn` yazmaktan daha az hataya açık).

## Nasıl test edildi
`tests/test_arayuz.gd`: HUD'un kaynak/can/gün/saat/gece sinyal ve değişimleriyle güncellenmesi, gizli kaynağın görünmemesi ve listeye eklenince görünmesi; HUD'un joystick, etkileşim ve menü butonuyla çakışmaması (gerçek `TouchControls` ile); menünün `open_menu` ile açılıp kapanması, duraklatma, Kapat düğmesi, Game Over'da açılmaması; sahte `UnitManager` ile rol düğmeleri (çağrı, pasiflik, sayı güncelleme), UnitManager yokken/kaybolunca gizlenme; gerçek `BuildSite` ile bina listesi (boş, %50, tamam); Game Over istatistikleri, yeniden başlatma sinyali (testte `GameState.restart` geçici ayrılır), menü açıkken Game Over; `test_map` bağlantıları. `tools/check.sh` ve `tools/test.sh` TEMİZ.

## Kararlar (onay bekliyor)
1. **Menü, `open_menu` BIRAKILINCA aç/kapa yapar** (basınca değil). Sebep: A'nın `TouchButton`'u duraklatılınca `_input` almaz; basınca duraklatırsak bırakma olayını kaçırıp takılı kalır. Bırakma olayını düğme kendi durumunu temizledikten sonra yollar. Duraklıyken dokunmatik menü butonu çalışmadığı için menüde **Kapat** düğmesi var (klavyede Esc de kapatır).
2. HUD kenar boşluğu A'nın kontrolleriyle aynı (güvenli alan + 12 px). ART-BIBLE "≥ 24 px" diyor; A'nın düğmeleri de 12 px kullandığından tutarlı kalmak için 12 aldım. 24 istenirse `Hud.edge_margin` (ve menü/Game Over) değişir.
3. Yönetim ekranı iki sütun: solda nüfus ve kaynaklar, sağda bina listesi. Doktor/mühendis satırı yalnızca sayısı > 0 ise görünür.
4. "Toplam kaynaklar" olarak Game Over anındaki mevcut stok (odun, metal) gösteriliyor; "tamamlanan görev" satırı MVP'de görev olmadığından yok.
5. Yazı: 10 px, başlıklar 14 px, tek tema (`UiStyle.make_theme`). Yer tutucu stil, final font/ikon G ile belirlenmeli.

## Bilinen eksikler
- Yer tutucu görünüm (düz kutular, simge yok). İnşaat/görev ekranı, kaydet/yükle, ayarlar kapsam dışı.
- Menüdeki bina listesi açılışta bir kez kurulur (açıkken oyun durduğu için yeterli).
- Çok küçük/dar ekranda yönetim ekranı panelinin içeriği taşarsa bina listesi kaydırılır, ama sol sütun sığmayabilir (640x360'ta sığıyor, cihazda bakılmalı).
- Testte iki "anchors... size overridden" uyarısı çıkıyor (A'nın `TouchControls.layout()` sahneyi `Control` altına koyunca); hata değil.

## Çekirdek değişiklik isteği
Yok.

## Diğer bölümler için
- **Yeni sinyal/grup yok.** `EventBus` E bloğu boş kaldı.
- **D (birlik):** menü `Const.GROUP_UNIT_MANAGER` grubundaki düğümde `get_counts()`, `can_change_role(from, to)`, `change_role(from, to)` metodlarını arar (üçü de yoksa yok sayar). Menü açıkken sayıları `population_changed` ve `unit_role_changed` ile yeniler. Sözleşmedeki rol sabitleri kullanılıyor.
- **A (oyuncu):** menü butonu hiç değişmeden çalışır (`open_menu`). Duraklıyken butonun `_input`'u çalışmaz; kapatma menünün kendi düğmesinden.
- **Koordinatör/F:** `GameState.restart()` zaten `paused = false` yapıyor; Game Over ekranı sahne yeniden yüklenince kendiliğinden kalkar. Yükleme sırasında menü açık kalmasın diye F `ManagementMenu.close()` çağırabilir.
- **B:** inşa noktasından `state`, `building_data.display_name` ve `job.ratio()` okunur (duck-typing).
