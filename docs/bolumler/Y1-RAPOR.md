# Y1. Dil: Altyapı ve Arayüz (RAPOR)

**Dal:** `bolum/dil-arayuz` · **Durum:** bitti · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (yeni `tests/test_dil_arayuz.gd` dahil; diğer bütün testler değişmeden geçiyor). **Android cihazda denenmedi** (cihaz dili algılama, dokunma, gerçek ekran oranında İngilizce yerleşim).

## Ne yapıldı
1. **`tr()` dönüşümü (`scripts/ui/`, menü ve dokunmatik kontroller dahil).** Arayüz kodla kurulduğu için (sahnelerde sabit `text` yok) bütün görünen metinler kodda çevriliyor:
   - Yeni yardımcılar (`UiStyle`): `tx(key)` (statik/düğüm dışı `tr()`), `label_t(key)`, `button_t(key)` ve `set_key(control, key)` (anahtarı denetimin `tr_key` meta'sına yazar, metni etkin dilde gösterir), `retranslate(root)` (anahtarlı bütün denetimleri yeniden çevirir; HUD ikon ipuçları için `tr_tip`).
   - Biçimli metinler tek kalıp anahtar: `tr("Yiyecek yetmedi: %d kişi aç kaldı") % n`, `UiStyle.tx("%s (%s): inşa ediliyor %%%d")`. Parça birleştirme kalıba çevrildi (ör. bölge satırı `"%s: açık (buradasın)"`, `"%s: kilitli — %s"`).
   - `UiStyle.resource_name()` ve `role_name()` artık çevrilmiş ad döndürür (HUD, yönetim, maliyet kutuları, Game Over).
2. **Arayüz dışı görünen metinler (yalnız `tr()` eklendi, davranış aynı):** inşa/geliştirme istemleri (`build_site.gd`), maliyet metni (`BuildingData.format_cost`: kaynak adları), engel/depo/toplama/belge/hikâye noktası istemleri, araç istemleri ve bölge adı (`Vehicle._region_name`), araştırma engel nedenleri ve başlığı (`ResearchManager.block_reason/title_of`), dal adları (`ResearchTree.BRANCHES` işaretlendi, ekranda çevriliyor), sonsöz başlığı ve paragrafları (`StoryDirector.ending_title/epilogue_text`: her paragraf ayrı çevrilir, `%d` korunur). Temel `Interactable` istemleri (sahnede verilen "Topla", "Kurtar"…) çekirdek dosyaya dokunmadan `ContextButton`'da ekrana basılırken çevriliyor.
   - Veri metinleri (`display_name`, `title`, `description`, diyalog `speaker`/`text`, seçenekler, belge, görev hedefi, araştırma açıklaması, bölge ipucu) `.tres`'te Türkçe kaldı, ekrana basılırken `tr()` ile çevriliyor. Portre seçimi özgün (Türkçe) konuşan adından yapılır.
3. **Dil seçimi:** Ayarlar ekranının sağ sütununda en üstte **"Dil / Language"** ve **Türkçe / English** düğmeleri (`Settings.set_language`). Değişim anında uygulanır: açık ekranlar `NOTIFICATION_TRANSLATION_CHANGED` ile yenilenir (ana menü, ayarlar, duraklatma, HUD, ipucu balonu, dokunmatik kontroller, yönetim + görev/araştırma sayfaları, araç menüsü, diyalog kutusu açık satırı, final ve Game Over). Kapalı ekranlar açılınca zaten yenilenir.
4. **`locale/en_ui.po`:** 225 arayüz anahtarının tamamı İngilizce (çıkarma betiği eksik 0, fazla 0). Kısa oyun dili: Build, Upgrade, Units, Day 3, Lv.2… Oyun adı ve özel adlar çevrilmedi.
5. **Çıkarma betiği** `tools/i18n/extract.gd` (+ `extract.tscn`, `README.md`):
   - Arayüz kipi: `scripts/**.gd` içindeki `tr("…")`, `tx("…")`, `label_t/button_t("…")`, `set_key(x, "…")` ve sonu **`# i18n`** yorumlu satırlardaki dizgeler (sabit tablolar, `@export` varsayılanları için); `scenes/**.tscn` düğümlerinde `prompt`, `verb`, `action_verb`, `locked_hint`, `locked_reason` (ve Label/Button `text`). Çıktı `tools/i18n/ui.pot`.
   - İçerik kipi (`--content`, Y2 için): `data/**.tres` kaynakları yüklenerek (varsayılan değerler dahil) diyalog satırları ve konuşanlar, seçenekler, `display_name`, `title`, `description`, `text`, `unlock_hint`, `EpilogueData`'nın bütün metinleri; sahnelerdeki `display_name`/`title`/`description`/`unlock_hint` ve gömülü belgeler. Çıktı `tools/i18n/content.pot` (şu an 373 anahtar).
   - Her iki kipte `.po` ile karşılaştırır: `EKSİK` / `FAZLA` listesi; `--strict` eksikte çıkış kodu 1.
   - Komut: `godot --headless --path . res://tools/i18n/extract.tscn -- [--content] [--strict]`.
6. **Taşma denetimi:** İngilizcede 640x360, 780x360 (19.5:9), 480x360 (4:3) görüntüde bütün ekranlar testte ölçülüyor; taşma bulunmadı, düzen değişikliği ya da kısaltma gerekmedi (en dar 480 px'te yönetim başlık satırı ve sekmeler sığıyor).
7. **Ekran görüntüleri** (xvfb, 1280x720): `tools/i18n/ekran/en_*.png` ve karşılaştırma için `tr_*.png`: ana menü, ayarlar (dil seçimi), HUD, yönetim (Birlikler, Binalar, Araştırma, Görevler), diyalog (satır ve seçenekler), duraklatma. Betik: `tools/i18n/screenshots.tscn -- --lang en|tr`.
   - Gözlem: bütün arayüz metinleri İngilizce, panel ve düğmelere rahat sığıyor. Bina/görev/araştırma adları, diyalog satırları ve bölge adları Türkçe görünüyor: bunlar veri metni, Y2'nin `en_content.po`'su gelince İngilizceye geçecek (kod hazır).

## Nasıl test edildi
`tests/test_dil_arayuz.gd`:
- **İngilizce kapsam:** ana menü (+ çıkış onayı), ayarlar, duraklatma (+ içindeki ayarlar), HUD (+ bildirimler, görev satırı), dokunmatik kontroller ve inşa istemi, yönetim ekranının bütün sekmeleri ve Belgeler alt sekmesi, araştırma, araç menüsü, diyalog kutusu (gerçek veri: `bolum1_baslangic`, seçenekli `karar1`), final (gerçek sonsöz) ve Game Over; üç görüntü boyutunda. Görünen her Label/Button metni: `en_ui.po`/`en_content.po` çevirisi (biçimli kalıplar düzenli ifadeyle), sayı/ikon, ya da özel ad listesi. Kalıba uysa bile içinde Türkçe harf kalırsa hata. Veri metni `en_content.po`'da henüz yoksa sayılıp yazdırılır (şu an ekranda görülen 77 veri metni; Y2 bekleniyor), `STRICT_CONTENT = true` yapılınca hata olur.
- **Dil değişimi:** ayarlar ekranındaki düğmeyle `en` → açık ayarlar ve arkadaki ana menü yenilenir, ayar dosyasına `language=en` yazılır (test dosyasına); oyun içinde HUD, açık yönetim ekranı, kaynak satırı, dönüşüm düğmeleri, dokunmatik menü düğmesi yenilenir; `tr`'ye geri dönüş.
- **Taşma:** metin genişliği ≤ kontrol genişliği (sarılmayan etiketler ve düğmeler), kontrol ekran içinde, kaydırma alanında yatayda taşmıyor.
- **Türkçede eski görünüm:** ana menü, ayarlar, HUD, yönetim, kaynak satırı, istem Türkçe metinleri aynı.
- **Çıkarma betiği:** `en_ui.po`'da eksik ve fazla anahtar yok; bilinen anahtarlar bulunuyor; içerik kipi sonsöz başlıklarını (varsayılan değer), bina ve konuşan adını, diyalog satırını buluyor; `.pot` kaçışları ve çok satırlı `.po` okuma.
- Denetimin gerçekten yakaladığı elle doğrulandı (bir çeviri boşaltılınca ve bir çeviri uzatılınca test kırmızıya döndü).

## Onay bekleyen kararlar
1. **Terimler:** Yönetim → **Base** (ekran başlığı; "Management" yerine kısa), Birlikler → Units, İşçi/Asker/Doktor/Mühendis → Worker/Soldier/Doctor/Engineer, Bölge → Region, Sv. → **Lv.**, Mühimmat → **Ammo**, İlaç → Medicine, Görev → Quest (Ana görev → Main quest, Yan görevler → Side quests), Depo açıldı → **Cache opened** (dünyadaki erzak deposu), depo dolu → storage full, Hurda araç → Wrecked vehicle, Hedef → Destination, Kullan → **Use**, Topla → Gather, Sök → Dismantle, Teslim et → Hand over, Devam → Continue, Devam Et (final) → **Keep Playing**, Kaydet ve Ana Menü → Save & Main Menu, Oyun Bitti → Game Over, Yeniden Başla → Restart, İpuçlarını sıfırla → Reset tips, alt başlık → "Keep the base standing before night falls.".
2. **Dil satırı:** başlık iki dilde ("Dil / Language"), dil adları kendi dilinde (Türkçe / English) ve çevrilmez; sağ sütunun en üstünde.
3. **`Leyla'nın Notları`** (konuşan adı) ve Leyla'nın ölümüne değinen giriş cümlesi (`StoryDirector.notes_intro`) kodda tanımlı olduğu için `en_ui.po`'ya kondu ("Leyla's Notes"; "Leyla is gone. But her notes are still with us, and the answers we need are in them."). Y2 aynı anahtarı `en_content.po`'ya da koyarsa zararsız.
4. Sahnelerdeki (`.tscn`) `display_name`/`title` (bölge, hikâye noktası adları) **içerik** sayıldı ve `--content` çıktısına girdi (Y2); istem fiilleri (`prompt`, `verb`, `action_verb`) ve kilit metinleri (`locked_hint`, `locked_reason`) **arayüz** sayılıp `en_ui.po`'ya kondu.
5. **Test koşucusu Türkçede:** `tests/test_runner.gd` başında dil `tr` yapılır (ayar dosyasına yazmadan). Gerekçe: test ortamının dili (POSIX) İngilizceye düşüyor; eski testlerin Türkçe beklentileri bozulmasın. İngilizce denetimleri `test_dil_*` kendisi açıp kapatıyor.
6. Dil değişiminde ekranda **zaten görünen HUD bildirimleri** (birkaç saniyelik) yeniden çevrilmez; yeni bildirimler yeni dilde gelir.
7. Godot'un `auto_translate` davranışı açık bırakıldı (çevrilmiş metin anahtar değilse etkisiz; kodda unutulan bir Türkçe anahtar varsa yine çevrilir).
8. `.pot` çıktıları (`tools/i18n/ui.pot`, `content.pot`) depoya kondu (Y2 ve gözden geçirme için); betik her çalışmada yeniden üretir.

## Diğer klasörlerdeki değişiklikler (sahiplik istisnası: yalnız `tr()`)
`scripts/buildings/build_site.gd`, `building_data.gd`, `scripts/economy/resource_pickup.gd`, `scripts/research/research_manager.gd`, `research_tree.gd` (yalnız `# i18n` işareti), `scripts/story/story_director.gd`, `story_point.gd`, `scripts/world/caches/supply_cache.gd`, `documents/document_pickup.gd`, `obstacles/region_obstacle.gd`, `vehicle/vehicle.gd`, `vehicle/vehicle_point.gd`. Kod davranışı aynı; Türkçede dönen metinler birebir aynı (eski testler değişmeden geçiyor).
- `tests/test_runner.gd`: başa iki satır (yukarıdaki karar 5).
- Çekirdek dosyalara (`scripts/core/`, `scripts/components/`) dokunulmadı.

## Bilinen eksikler
- **Cihazda denenmedi.** İlk açılışta cihaz diline göre seçim (`Settings.default_language`) Android'de doğrulanmalı.
- Veri metinleri Y2'yi bekliyor: `en_content.po` boşken bina/görev/araştırma adları, diyalog ve sonsöz Türkçe görünür. Birleştirmeden sonra `test_dil_arayuz.gd` → `STRICT_CONTENT = true` yapılıp tam denetim açılabilir.
- Yazı tipi Godot varsayılanı; İngilizce ve Türkçe karakterlerin ikisini de gösteriyor (ekran görüntülerinde doğrulandı).
- Ön var olan yükleme döngüsü: `BuildingData` ↔ `ResearchManager` (preload `research_tree.tres`) ↔ araştırma verisindeki bina kaynakları. Binalar önce yüklenirse derleme hatası veriyor; bu oturumda bir kez `tools/check.sh` içe aktarmasında (önbellek tazelenirken) görüldü, ikinci çalıştırmada temizdi. Çıkarma betiği ağacı önce yükleyerek kaçınıyor. Bkz. çekirdek isteği.

## Çekirdek değişiklik istekleri
- Yok (zorunlu değil). **Öneri:** `ResearchManager.DEFAULT_TREE` `preload` yerine ilk kullanımda `load` edilirse yukarıdaki yükleme döngüsü tamamen kalkar (koordinatör/N kararı).

## Diğer bölümlerin bilmesi gerekenler
- **Yeni metin yazan herkes:** düğümde `tr("…")`, statikte `UiStyle.tx("…")`; sabit başlık/düğme için `UiStyle.label_t/button_t`; tablo/varsayılan dizgeler satır sonuna `# i18n`. Kodla metin yazan ekran `NOTIFICATION_TRANSLATION_CHANGED`'de kendini yenilemeli (örnekler `scripts/ui/*`). Yeni anahtar sonrası `extract.tscn -- --strict` eksik listesini verir; `en_ui.po`'ya eklenir.
- **Y2:** `godot --headless --path . res://tools/i18n/extract.tscn -- --content` → `tools/i18n/content.pot` + `en_content.po` eksik/fazla listesi. Kendi geçici betiğinizin anahtar kümesiyle karşılaştırıp uyumlayın; fark varsa (ör. sahnelerdeki bölge/hikâye noktası adları, `EpilogueData` varsayılan başlıkları "Yeni Şafak"/"Kapalı Kapılar") raporunuza yazın. Anahtar `.tres`'teki Türkçe metnin birebir aynısı olmalı (`%d` dahil, `rescued_*`).
- Yeni API: `UiStyle.tx/label_t/button_t/set_key/retranslate`, `SettingsScreen.language_button(lang)`, `QuestPage.retranslate()`, `ResearchPage.retranslate()`. Yeni sinyal, grup ya da sahne örneği yok (test_map değişmedi).
