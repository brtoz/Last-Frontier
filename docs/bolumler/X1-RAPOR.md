# X1. Cila: Arayüz, İkonlar ve Portreler (RAPOR)

**Dal:** `bolum/cila-arayuz` · **Durum:** bitti · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (yeni `tests/test_cila_arayuz.gd` dahil, diğer bütün testler değişmeden geçiyor). **Android cihazda denenmedi** (dokunma, çentik/güvenli alan, gerçek ekran ölçeği, simge görünümü).

## Ne yapıldı
1. **Kaynak ikonları HUD'a ve menülere** (`assets/ui/icon_*.png`, V3; 16 px, 1x tam sayı ölçek):
   - HUD: güneş/hilal ikonu (gündüz/gece), kalp + can çubuğu, 6 kaynak `[ikon] miktar/kapasite`. Kaynak adı ikonun yerini aldı (ipucu metninde duruyor); `Hud.resource_text()` eskisi gibi "Odun 10/50" döner (testler ve dış kullanım bozulmadı).
   - Yönetim ekranı: Kaynaklar sekmesinde ikonlar, Birlikler'de rol ikonları, Binalar'da bina ikonları, Geliştirme satırında bina ikonu + `Maliyet: [ikon] sayı …` (eksik kaynak kırmızı) + yukarı ok ikonu.
   - Araştırma: her satırda `Maliyet: [ikon] sayı … süre` (eksik kırmızı); maliyet metni açıklamadan çıkarıldı.
   - Görevler: kaynak ödülü olan görevde `Ödül: [ikon] sayı`.
   - Ortak yardımcı `scripts/ui/ui_icons.gd` (`UiIcons`): `icon()`, `resource_icon()`, `role_icon()`, `building_icon()` (bilinmeyen → `bld_site`), `make_icon(tex, scale)`, `cost_box(cost, prefix, missing)`.
2. **Eksik ikonlar (Pixelbolt):** rol ikonları `icon_role_worker|soldier|doctor|engineer`, bina ikonları `icon_bld_<id>` (8 `BuildingData` kimliği + genel `icon_bld_site`; görevde "9 bina" yazıyordu, veride 8 bina var, 9.'su genel ikon — aşağıdaki kararlar).
3. **Portreler (Pixelbolt, 48x48):** `assets/ui/portraits/` → `lider, ece, kemal, leyla, selim, erdem, telsiz, genel, leyla_notlari`. Görünüşler HIKAYE/V1 ile tutarlı: Lider turuncu atkı + koyu ceket + çanta askısı (cinsiyetsiz); Ece kulaklık-mikrofon, mavi ceket; Kemal kır saç/bıyık, alında sarı camlı gözlük, turuncu tulum; Leyla topuz, gözlük, beyaz önlük + kırmızı haç; Selim sakal, deri ceket, kaşta yara; Erdem bere, mavi-gri üniforma, apolet; Telsiz el telsizi + dalgalar; Genel siluet + "?"; Leyla'nın Notları defter sayfası, el yazısı, haç damgası, kalem.
   - `DialogueBox` konuşan adına göre portreyi gösterir (`scripts/ui/portraits.gd`, `Portraits.id_for/texture_for`): eşleme tablosu büyük/küçük harften ve unvandan bağımsız ("Usta Kemal", "Dr. Leyla", "Yüzbaşı Erdem"), "Leyla'nın Notları" → not portresi, bilinmeyen ad → `genel`, boş ad (anlatıcı) → portre yok. Doku bulunamazsa eski renkli kare + baş harf.
   - `data/dialogues` içindeki bütün konuşanlar (Ece, Erdem, Kemal, Leyla, Selim, Telsiz) kendi portresine eşleniyor (testte denetleniyor). Lider veride henüz konuşmuyor; eşleme hazır.
4. **Ana menü çizimi:** `assets/ui/menu_bg.png` (640x360): alacakaranlık gökyüzü, ay, uzak yıkık şehir ve ölü ağaçlar, kazık duvarlı yerleşim, kule, ışıklı barakalar, kamp ateşi başında turuncu atkılı Lider ve iki kişi. Başlık `assets/ui/title.png` Pixelbolt piksel yazısıyla "SON SINIR", oyunda 2x. Görsel 1x ve tam piksel konumda; 19.5:9'da yatay döşenir, 4:3'te üst gökyüzü / alt zemin rengiyle doldurulur (kesirli ölçek yok). Kamp ateşi üstünde titreyen yarı saydam ışık (kodda). Menü paneli çizimli sahnede üste yaslandı (yerleşim ve ateş görünsün). Dosyalar yoksa W'nin yer tutucu atmosferi çizilir.
   - **Panel çerçevesi:** `assets/ui/panel_frame.png` (24x24, 9 dilim, perçinli koyu taş) → `UiStyle.frame_box()`; ayarlar, duraklatma, yönetim, araç menüsü ve ana menü onay kutusunda.
5. **HUD düzeni:** saat satırı ile can aynı satırda; kaynaklar 3x2 ikon ızgarası, sayı alanı sabit genişlikte (sütunlar kaymaz); evre adı yazısı varsayılan gizli (`show_phase_name` ile açılabilir). Panel ~250x95 (640x360'ta), sağ üst menü düğmesine ve alttaki kontrollere değmiyor; 640x360, 780x360 (19.5:9), 640x480 (4:3), 480x360'ta test ediliyor. İlk oyun ipucu balonu HUD'la çakışırsa altına iniyor. Gece okunabilirliği: arayüz CanvasLayer'da, CanvasModulate'ten etkilenmiyor; opak koyu panel + açık yazı (ekran görüntüsü `03_hud_gece`).
6. **İpucu bayrağı Settings'te (KARARLAR 44):** `Settings`'e küçük API: `is_hint_seen(id)`, `mark_hint_seen(id)`, `reset_hints()`, `migrate_legacy_hints(path)`, `hints_seen`, `path` (test için). Kayıt `user://settings.cfg` → `[hints]`. Açılışta eski `user://hints.cfg` varsa bir kez taşınır ve silinir. `HintStore` API'si aynı, artık Settings'e yönlendiriyor (yalnız `HintStore.path` değiştirilmişse — W'nin test yalıtımı — o dosyayı doğrudan kullanır). `save_settings` tanımadığı bölümleri korur.
7. **Android uygulama simgesi (koordinatör eki):** `assets/ui/app_icon/icon_192.png` (tam simge), `icon_fg_432.png` (ön plan, içerik 256 px, ortadaki 264 px güvenli alanda), `icon_bg_432.png` (gökyüzü + hilal). Konu: kazık duvar önünde büyük kamp ateşi; 32x32 piksel tasarımın 6x/8x büyütmesi, küçük boyda okunur. `project.godot`/export bağlantısı koordinatörde.

## Üretilen görseller ve yeniden üretim
- Komut: **`tools/art/build_ui.sh`** (tarifleri yazar, Pixelbolt 0.26.0 ile render eder, `assets/ui/` ve `art/onizleme/ui/` önizlemelerini günceller; belirlenimci, ~20 sn).
- Tarifler: `art/pixelbolt/ui/{portraits,icons_x1,menu_bg,title,panel,app_icon_192,app_icon_fg_432,app_icon_bg_432}.json`, üreteci `art/pixelbolt/ui/gen_ui.mjs`. V3'ün `icons.json`/`build_ikon.sh`'ına dokunulmadı.
- Önizleme: `art/onizleme/ui/portraits_8x.png`, `icons_x1_8x.png`, `menu_bg_2x.png`, `title_4x.png`, `app_icon_192_2x.png`.
- Kayıt: `docs/pixelbolt/URETIM-KAYDI.md` → "X1" bölümü.

## Değişen ekranlar (ekran görüntüleri `art/onizleme/ui/oyun_ici/`, xvfb 1280x720)
| Dosya | İçerik |
|---|---|
| `01_ana_menu.png` | çizimli menü sahnesi, piksel başlık, düğmeler |
| `02_hud_gunduz.png`, `03_hud_gece.png` | ikonlu HUD (güneş/hilal, kalp, 6 kaynak), gece okunurluğu |
| `04_diyalog_acilis.png`, `05_diyalog_kemal.png` | Telsiz ve Kemal portreli diyalog |
| `06_yonetim_birlikler.png`, `07_yonetim_binalar.png`, `08_yonetim_arastirma.png` | rol/bina ikonları, maliyet ikonları, çerçeveli panel |
| `09_duraklatma.png` | çerçeveli duraklatma paneli |
Konsolda betik hatası yok.

## Nasıl test edildi
`tests/test_cila_arayuz.gd`: 11 V3 ikonu + 4 rol + 9 bina ikonu 16x16 ve alfa yalnız 0/255; her `BuildingData` kimliğinin ikonu var; uygulama simgeleri boyutları ve ön planın 264 px güvenli alanda kalması; 9 portre 48x48 ve alfa 0/255; portre eşlemesi (bilinen, unvanlı, bilinmeyen, boş, Leyla'nın Notları; diyalog verisindeki her konuşan genel portreye düşmüyor); diyalog kutusunda satır satır portre; HUD'da kaynak/evre/can ikonları, gece ikonuna geçiş; 4 en-boy oranında HUD ve bildirimlerin ekran içinde kalması, menü/kontrol düğmeleriyle çakışmaması, düğmeler ≥32 px; menü arka planı 640x360, başlık, dokulu panel, 4 oranda tam piksel konum ve panelin ekran içinde kalması; ipucu bayrağının Settings dosyasına yazılması, yeniden okunması, sıfırlanması, eski dosyanın bir kez taşınıp silinmesi (test dosyalarıyla, gerçek ayarlara dokunmadan); yönetim ekranında ikonlar, maliyet satırında eksik kaynağın kırmızı olması.

## Bilinen eksikler
- **Cihazda denenmedi.**
- Dünyadaki inşa istemi ("İnşa et: Gıda Üretim Alanı (8 odun)") B/X2'nin istem metni; ikon eklenmedi (dosya X1'in değil). Yönetim ekranının Binalar sekmesi "inşa menüsü" olarak yorumlandı.
- Game Over ve final ekranları yeni çerçeveye geçirilmedi (görevde yoktu); düz kutu kalıyor.
- Menü başlığındaki "SON SINIR" ASCII (Pixelbolt yazısında "ı" yok; başlık zaten büyük harf).
- Portreler duruk (göz kırpma/konuşma animasyonu yok).

## Onay bekleyen kararlar
1. HUD'da kaynak adı yerine ikon (ad ikonun ipucunda); evre adı ("Gündüz/Gece") yazısı gizli, ikon gösteriyor. İstenirse `Hud.show_phase_name = true`.
2. Can satırı saat satırıyla birleşti, çubuk 96 → 64 px.
3. Bina ikonları 8 bina + genel `bld_site` (görevdeki "9 bina" böyle yorumlandı; X2 yeni bina eklerse `icon_bld_<id>` eklenmeli, yoksa genel ikon çıkar).
4. Telsiz ve bilinmeyen konuşan için iki ayrı portre (`telsiz` el telsizi, `genel` siluet); görevde tek genel portre isteniyordu.
5. Portre çerçevesi portrenin kendi içinde (1 px ink + taş iç hat, renkli arka plan); karakter başına arka plan tonu.
6. Menü sahnesi 1x, kesirli ölçek yok; geniş ekranda yatay döşeme, uzun ekranda renk dolgusu. Menü düğmeleri üste yaslı.
7. Panel çerçevesi (perçinli) yönetim ve araç menüsüne de uygulandı.
8. `HintStore.path` değiştirilirse (yalnız testler) Settings yerine o dosya kullanılır.
9. Uygulama simgesi konusu: kazık duvar + kamp ateşi (Lider silueti küçük boyda okunmadığı için).

## Koordinatör dosyası istisnası
- `scripts/core/settings.gd`: ipucu API'si (`hints_seen`, `is_hint_seen`, `mark_hint_seen`, `reset_hints`, `migrate_legacy_hints`, `path`, `LEGACY_HINTS_PATH`); `save_settings` artık bilinmeyen bölümleri koruyor ve `path`'e yazıyor. Görevde izin verilen istisna.
- `docs/pixelbolt/URETIM-KAYDI.md`: sona "X1" bölümü (görevde istendi).

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- Yeni sınıflar: `UiIcons` (`scripts/ui/ui_icons.gd`), `Portraits` (`scripts/ui/portraits.gd`). Yeni stil: `UiStyle.frame_box(pad)`.
- Yeni konuşan eklenirse (X2 "Leyla'nın Notları" hazır): `Portraits.MAP`'e satır ya da portre dosyası; yoksa genel portre çıkar.
- `DialogueBox.portrait_id()/portrait_texture()`, `Hud.resource_icon_node/phase_icon/health_icon/icon_count`, `ManagementMenu.icon_count`, `ResearchPage.row_cost_icons`, `QuestPage.reward_icon_count`, `MainMenu.has_background_art/has_title_art/background_origin`, `HintOverlay.panel_rect` (testler için).
- `ManagementMenu.upgrade_info(site, with_cost := true)` imzası geriye uyumlu genişledi.
- Yeni sinyal ya da grup yok. Uygulama simgesi dosyaları `assets/ui/app_icon/` (export bağlantısı koordinatörde).
