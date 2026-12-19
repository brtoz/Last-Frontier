# X2. Cila: Efektler, Işıklar ve Hikâye Eksikleri (RAPOR)

Dal: `bolum/cila-oyun`. Durum: tamam. `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (bütün testler). **Android cihazda denenmedi.**

## Ne yapıldı

### 1. Efekt kareleri (`scripts/visual/fx.gd`, `fx_sprite.gd`)
- Yeni `Fx.effect(from, kind, pos, dir)`: V3 karesi varsa tek seferlik sprite (`FxSprite`, `AnimatedSprite2D`) `NodePool`'dan alınır. Oynatma bitince havuza döner. Güvenlik süresi de var: `animation_finished` gelmezse sprite yine döner.
- Parçacık eşliği kaliteye göre:
  - DÜŞÜK: yalnız sprite, parçacık yok.
  - ORTA: sprite + yarım miktar parçacık.
  - YÜKSEK: sprite + tam parçacık.
- Kare dosyası yoksa eski parçacık yolu (`Fx.spawn`) aynen kalır.
- Aynı anda en çok `PerfQuality.max_effects()` sprite (16/32/64); havuz boyutu da buradan.
- Eşleme: kan → `blood_zombie`/`blood_human`, toz → `dust`, kıvılcım → `hit_spark`, tükürük → `spit`, kükreme → halka + `dust`, namlu → `muzzle_flash`.
- Bina tamamlanınca toz + `build_sparkle` (`Fx.sparkle`). `Fx.explosion()` hazır; şimdilik tetikleyicisi yok.
- Yerleşim:
  - Yön alan efektler sola `flip_h`.
  - Zemine oturanlarda (`dust`, `build_sparkle`, `explosion`) karenin alt kenarı nokta.
  - Namlu ışığında nokta sol kenar.
  - Konumlar tam piksel.
- Parlayan efektler (namlu, kıvılcım, parıltı, patlama) additive + unshaded (Art Bible 9). Kan, toz ve tükürük normal karışımla çizilir.
- `Fx.spawn` dokunulmadan duruyor (S'nin testleri ona bağlı). Çağıranlar (`character_animator`, `building_visual`, `build_site_visual`) artık `Fx.effect` kullanıyor.

### 2. Kamp ateşi ve lambalar (`scripts/visual/flame_sprite.gd`, `scenes/effects/campfire.tscn`, `lamp_post.tscn`)
- `FlameSprite`: `campfire` / `lamp_flame` kareleri (4 kare @6, döngülü), unshaded. Kare varken yer tutucu çokgenler gizlenir. Lamba direği kalır, alev lambanın başında.
- Işık titremesi kareyle uyumlu: her kare değişiminde `NightLight.set_frame_scale()` çağrılır (çarpanlar 1,0 / 0,85 / 1,12 / 0,92). Bu sırada sinüs titremesi kapanır.
- Lambalar rastgele kareden başlar, birlikte titremez.
- Lamba ışığı alevin ortasına taşındı: y -50 → -60.
- Kare yoksa eski çizim ve `flame.gd` titremesi kalır.

### 3. Pencere ışıkları (`scripts/visual/window_light.gd`, `tools/art/bina_isik.mjs`, `tools/art/build_bina.sh`)
- **Üretim:**
  - `bina_isik.mjs`, V2'nin bina tariflerinden yalnız lamba sarısı pikselleri (palet `y`, `Y`) alır ve `art/pixelbolt/buildings/<id>_light.json` tarifini yazar.
  - `build_bina.sh` bunları Pixelbolt ile `assets/buildings/<id>/<id>_light.png` ve `<id>_light_frames.tres` olarak işler.
  - Animasyonlar: idle, idle_2, idle_3, damaged; kare boyu binanınkiyle aynı.
  - 7 bina: storage, farm, hospital, watchtower, ammo_workshop, engineering_workshop, research_desk. Duvarda pencere yok, atlandı.
  - Yeniden üretim: `tools/art/build_bina.sh` (ya da `tools/art/build_bina.sh storage_light`). Bina varlıkları değişmedi (aynı bayt).
- **Oyunda:**
  - `BuildingVisual`, bina sprite'ının çocuğu olarak `WindowLight` ekler.
  - Katman unshaded çizilir: Godot 4.4 gl_compatibility'de `LIGHT_MODE_UNSHADED` CanvasModulate'ten etkilenmiyor (ölçülerek denendi).
  - Gündüz görünmez. Akşam karanlıkla belirir (`DayNightVisual.darkness / 0,6`), gece tam parlak.
  - Seviyede `idle_2`/`idle_3` karesi kullanılır.
  - Hasarlıda `damaged` karesi: V2'nin kırık pencereleri yüzünden pencerelerin çoğu sönük.
  - Bina yıkılınca katman kapanır.
- **Kalite:** her kalitede açık (tek sprite, ucuz), DÜŞÜK'te de görünür.

### 4. Zemin karoları (`scripts/visual/ground_tiles.gd`)
- `test_map → Ground/Tiles` (`GroundTiles`), `Ground/Visual` (ColorRect) yerine çizer:
  - Üst sıra `ground_top_a/b/c` karolarından tohumlu 256 px'lik şerit.
  - Dolgu, `ground_fill` karosunun rastgele aynalarından kurulan 128x64 blok (taş deseninin ızgarası göze batmasın).
- İkisi de doku tekrarıyla tek dikdörtgen: 2 çizim komutu, yeniden çizim yok, kalite etkisi yok. 16 px ızgarasına hizalı, dikişsiz.
- Karo yoksa ColorRect kalır.
- Bölge sahnelerinin kendi zemini yok (zemin haritanın tek `Ground` düğümü); bu yüzden bölge sahnelerine dokunulmadı.

### 5. Leyla'nın Notları (KARARLAR 45) (`scripts/story/story_director.gd`, `data/dialogues/notlar/`)
- Leyla'nın konuştuğu her diyaloğun not sürümü `data/dialogues/notlar/<aynı_id>.tres`: 10 dosya.
  - Leyla'lı diyaloglar: bolum6_bitis, bolum8_baslangic, bolum8_bitis, bolum9_bitis, bolum10_baslangic, prototip, karar2, yan_denek0, yan_leyla_ilac.
  - `telsiz_bolum8`: Ece'nin "Leyla, bu ne demek?" satırı.
- Konuşan "Leyla'nın Notları", metinler not diliyle ("Notta: ...", "Altı çizilmiş: ...").
- `leyla_oldu` varken StoryDirector, `dialogue_requested` gelince diyaloğun satırlarını not sürümüyle değiştirir. Seçenekler ve `pauses_game` özgünden kalır.
  - Diyalog kutusundan önce bağlanır (`_enter_tree`).
  - Diyalog bitince (`dialogue_finished`) ya da yönetmen sahneden çıkınca özgün satırlar geri konur. Paylaşılan kaynak kalıcı değişmez; yeni oyunda sorun çıkmaz.
- İlk not diyaloğunda, ilk not satırından önce Ece: "Leyla artık aramızda değil. Ama notları bizimle; aradığımız cevaplar onlarda." Bir kez gösterilir; yeni bayrak `leyla_notlari_anildi` kayda girer.
- **Hiç katılmama durumu:** Leyla'yı kurtarmak Bölüm 6'nın zorunlu hedefi (`rescue leyla`). Bu yüzden 6. bölüm bitiş diyaloğundan sonra "katılmamış Leyla" durumu oluşmuyor; ayrı yol gerekmedi. Leyla'lı diyaloglar ancak kurtarıldıktan sonra geliyor.

### 6. Ek saldırı API'si (`scripts/ai/zombies/wave_manager.gd`)
- `WaveManager.add_extra(kinds: Dictionary, side: int, delay_frac: float) -> int`:
  - Dalga başlamadıysa bekler ve bir sonraki `start_wave`'de plana katılır; **`wave_started` sayısına girer**.
  - Bu gecenin dalgası sürüyorsa (ya da bu gece temizlendiyse) hemen plana eklenir.
  - Zamanlama Q'nunkiyle aynı: pencerenin `delay_frac` noktasından başlar, %30'una yayılır.
- Ek alanlar: `extra_count`, `pending_extra_count()`.
- `StoryDirector._add_force_attack` bunu kullanıyor:
  - Zorla kararı gündüz verilince (ve yüklemede, `_sync_state`) saldırı sıradaki geceye alınır.
  - Gece başlarken WaveManager onu planına katar ve sayıya ekler; `sanayi_saldirisi_yapildi` konur.
  - WaveManager sonradan gelirse eski yol gibi kare sonunda o gecenin dalgasına eklenir.
- Q'nun `test_hikaye` force testi değişmeden geçiyor (11 zombi, sağdan, sıralı, bir kez).

### 7. Bölüm kilitleri (`scripts/buildings/build_site.gd`)
- `BuildSite` yeni alanlar: `required_flag`, `locked_reason`, `is_locked()`.
- Kilitliyken:
  - İstem `"<Bina> kilitli: <neden>"`.
  - Etkileşim bir şey yapmaz, kaynak harcanmaz.
- `test_map`'te Çiftlik `bolum2_tamam` ("Bölüm 2'yi bitir"), Araştırma Masası `bolum3_tamam` ("Bölüm 3'ü bitir").
- Bayrak StoryState kaydında; yüklemede durum kendiliğinden doğru. Kurulmuş binaya etkisi yok.
- Kilit bina verisinde değil inşa noktasında. Böylece testlerde elle kurulan çiftlik ve masalar etkilenmiyor.

### 8. Kayıt sırası
`SaveManager.LOAD_ORDER` zaten `..., "player", "story_director", "quests"` (koordinatör eklemiş). Değişiklik gerekmedi, test ediliyor.

## Nasıl test edildi
`tests/test_cila_oyun.gd` (TEMİZ):
- **Efekt:** 8 karenin varlığı; dust sprite'ı yükleniyor, oynuyor, konumu tam piksel, zemine oturuyor; bitince havuza dönüyor ve yeniden kullanılıyor. Sola `flip_h`. Namlu ışığı additive. DÜŞÜK'te yalnız sprite, YÜKSEK'te sprite + parçacık. Kare yokken parçacık yolu. Efekt sınırı.
- **Alev:** kamp ateşi ve lamba kareleri oynuyor, yer tutucu gizli, unshaded, ışık çarpanı kareyle değişiyor. Kare yokken yer tutucu.
- **Pencere ışığı:** 7 ışık katmanı yükleniyor, boyu binayla aynı. Gerçek depo inşa edildiğinde:
  - katman ekleniyor ve unshaded;
  - gündüz görünmez, akşam yarı, gece tam;
  - seviye 2'de `idle_2`, hasarlıda `damaged` (daha az yanan piksel);
  - yıkılınca kapalı.
- **Zemin:** karolar yükleniyor, yer tutucu gizleniyor, şerit 256x16, tekrar açık; karo yokken yer tutucu kalıyor. `test_map`'te `Ground/Tiles` ve iki kilit var.
- **Leyla:** yaşarken özgün satırlar. Öldüyse:
  - ilk seferde Ece'nin değinmesi, sonra "Notta" satırları; ikinci diyalogda değinme yok;
  - bitince kaynak özgüne dönüyor;
  - karar 2'de seçenekler korunuyor;
  - not sürümü olmayan diyalog aynen kalıyor;
  - değinme bayrağı yüklemede korunuyor;
  - yönetmen silinince satırlar geri konuyor.
- **Ek saldırı:**
  - Gündüz eklenen sıraya giriyor ve `wave_started` sayısına giriyor.
  - Dalga sürerken hemen ekleniyor; plan sıralı kalıyor.
  - Force saldırısı plana ve sayıya giriyor, sağdan geliyor, bir kez yapılıyor; ertesi gece yok.
- **Kilitler:** kilitli istem; kaynak harcanmıyor; yönetim ekranında neden; bayrakla açılıyor; yeni oyunda kilitli, yüklemede açık. Araştırma Masası; kilitsiz nokta etkilenmiyor.
- **LOAD_ORDER:** player < story_director < quests.

**Ekran görüntüleri** (Xvfb, 1280x720, YÜKSEK kalite), `art/onizleme/oyun_ici/`:
- `x2_us_gece.png`: üs gece, 23:00. Bütün binalar kurulu (depo/çiftlik/mühimmat seviye 2, hastane hasarlı).
  - Pencereler sıcak sarı parlıyor; hastanede kırık pencereler sönük.
  - Kamp ateşi ve sol lamba alevi kareyle titriyor.
  - Zemin karoları görünüyor.
- `x2_us_aksam.png`: akşam; pencereler yarı parlak.
- `x2_gece_savas.png`: gece savaşı. Duvara vuran zombide `hit_spark`, kan sprite'ları, askerlerin namlu ışığı (küçük, 3 kare @24; durağan görüntüde zor seçiliyor).
- `x2_zemin_gunduz.png`: gündüz zemin; dikiş yok, aynalanmış dolgu.

Konsolda betik hatası yok. **Android cihazda denenmedi.**

## Bilinen eksikler
- Cihazda denenmedi: unshaded katmanın mobil GL'de CanvasModulate'ten kaçtığı yalnız masaüstü gl_compatibility'de ölçüldü.
- Kükreme için ayrı kare yok (V3 üretmedi): halka + `dust` karesi.
- `explosion` karesinin oyunda tetikleyicisi yok (API hazır: `Fx.explosion`).
- Parallax katmanlarındaki pencereler hâlâ CanvasModulate altında (V3 karar 6); görevde yoktu.
- Zemin kenar karoları (`edge_l`, `edge_r`) kullanılmadı: harita kenarları oyuncunun ulaşamadığı yerde.
- Üst sıradaki taş noktaları 16 px aralıkla düzenli görünüyor (V2 karolarının deseni).

## Onay bekleyen kararlar
1. **Kalite ve parçacık:** DÜŞÜK'te yalnız sprite, ORTA'da sprite + yarım parçacık, YÜKSEK'te sprite + tam parçacık. Sprite sınırı `PerfQuality.max_effects` (16/32/64).
2. **Karışım:** namlu, kıvılcım, parıltı ve patlama additive + unshaded (gece de parlar); kan, toz ve tükürük normal.
3. **Pencere ışığı parlaklığı:** karanlık 0,6'da tam (akşam ~0,3'te yarı), DÜŞÜK kalitede de açık. Hasarlıda V2'nin `damaged` karesi kullanılıyor (pencerelerin ~1/3'ü yanar); yıkılınca kapalı.
4. **Alevler unshaded:** kamp ateşi ve lamba alevi gece renginden etkilenmez. Lamba alevi direğin başında; lamba ışığı alevin ortasına (y -60) taşındı.
5. **Leyla'nın Notları metinleri:** taslak (yukarıdaki 10 dosya). Ece'nin ilk değinmesi: "Leyla artık aramızda değil. Ama notları bizimle; aradığımız cevaplar onlarda."
6. **Kilit metinleri:** "Gıda Üretim Alanı kilitli: Bölüm 2'yi bitir", "Araştırma Masası kilitli: Bölüm 3'ü bitir". Kilit inşa noktasında (`BuildSite.required_flag`), bina verisinde değil.
7. **Erken verilen zorla kararı:** ek saldırı karar anında sıradaki geceye alınıyor ve o gecenin `wave_started` sayısına giriyor (önceden sayıya girmiyordu).

## Ortak/başka bölüm dosyalarında yapılan değişiklikler
- **`scenes/world/test_map.tscn`:**
  - `Ground/Tiles` düğümü (zemin; izinli).
  - `BuildSites/Farm` ve `BuildSites/ResearchDesk`'e `required_flag` / `locked_reason` özellikleri (kilit için 4 satır). Kilit izni `scripts/buildings/` olarak verilmişti; noktalar haritada olduğu için bu iki özellik test_map'e yazıldı. **Koordinatör onayı gerekir.**
- **`scripts/ui/management_menu.gd` (X1'in):** `build_block_reason`'a 2 satır; yönetim ekranında "kilitli: <neden>" görünsün. X1 aynı dosyada çalışıyorsa birleştirmede küçük çakışma çıkabilir.
- **`tools/art/build_bina.sh`:** ışık katmanı tarifleri ve çıktı klasörü. Ayrıca yeni `tools/art/bina_isik.mjs`.
- `scripts/ai/zombies/wave_manager.gd`: yalnız `add_extra` ve ilgili alanlar.

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni gruplar:** `fx_sprites` (etkin efekt sprite'ları), `window_lights` (pencere ışıkları; `DayNightVisual` karanlığı verir), `flame_sprites`.
- **Yeni sınıflar:** `FxSprite`, `FlameSprite`, `WindowLight`, `GroundTiles`.
- **Yeni API:**
  - `Fx.effect()`, `Fx.sprite()`, `Fx.sparkle()`, `Fx.explosion()`, `Fx.has_sprite()`.
  - `NightLight.set_frame_scale()`.
  - `WaveManager.add_extra()`, `pending_extra_count()`, `extra_count`.
  - `BuildSite.required_flag`, `locked_reason`, `is_locked()`.
  - `StoryDirector.notes_dialogue()`, `lines_for()`, `restore_dialogues()`.
- **Yeni bayrak:** `leyla_notlari_anildi` (StoryDirector). MIMARI'deki ortak bayrak listesine eklenebilir.
- **Diyalog kutusu (X1):** Leyla öldüyse satırları StoryDirector, kutu okumadan önce değiştirir. Kutu `_ready`'de bağlanmaya devam etmeli (StoryDirector `_enter_tree`'de bağlanıyor). Konuşan adı "Leyla'nın Notları" için portre eşlemesi istenirse X1 ekleyebilir.
- Yeni sinyal yok; EventBus'a dokunulmadı.
