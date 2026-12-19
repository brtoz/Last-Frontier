# B2. Ara Sahneler ve Ses Kayıtları: Rapor

**Dal:** `bolum/ara-sahne` · **Durum:** görev tanımındaki 5 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TOPLAM TEMİZ · **cihazda denenmedi**

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `scripts/story/cutscene_panel.gd`, `cutscene_data.gd` | `CutscenePanel` (görsel, metin, süre, kaydırma başı/sonu, yakınlaşma) ve `CutsceneData` (id, başlık, panolar, tetik: `trigger_chapter` / `trigger_flag` / `trigger_ending`, müzik). |
| `scripts/story/cutscene_library.gd`, `data/story/cutscenes/library.tres` | `CutsceneLibrary`: sahne ve kayıt listesi (açık liste; dışa aktarımda klasör listesine güvenilmez), tekrar izleme kilidi (Settings dosyası), bulunan kayıtlar. |
| `scripts/story/cutscene_player.gd`, `scenes/story/cutscene_player.tscn` | Oynatıcı (CanvasLayer 100). Ken Burns kaydırma tam piksel adımlarla, alt bantta harf harf metin, dokunuş (önce metni tamamlar, sonra sonraki pano), süre dolunca kendiliğinden geçiş, "Geç" düğmesi, panolar arası kararma, müzik (`story`/`final`). Oyunu duraklatır, yalnız kendi duraklattığını açar. `EventBus.cutscene_started` / `cutscene_finished` yayar. |
| `scripts/story/cutscene_director.gd`, `scenes/story/cutscene_director.tscn` | Tetikler ve sıra: bölüm 0 → 1 (yeni oyun; kayıt yüklenirken değil), StoryState bayrakları, `story_ending_reached`. Her sahne bir kayıtta bir kez (`ara_sahne_<id>` bayrağı). İlk gösterimde tekrar izlemeye açılır. Oynarken gelen tetik sıraya girer. Kayıtları `found_on_flag` ile bulur. |
| `scripts/story/cutscene_gallery.gd`, `scenes/story/cutscene_gallery.tscn` | Tekrar izleme listesi (yalnız görülenler; tekrar izleme bayrak yazmaz). |
| `scripts/story/recording_data.gd`, `data/story/recordings/*.tres` | `RecordingData` ve 9 kayıt: konuşan, altyazı satırları `[{speaker, text}]`, ses tarifi, hedef süre, bölge ya da `found_on_flag`, sabit ses dosyası yolları. |
| `scripts/story/recording_player.gd`, `scenes/story/recording_player.tscn` | Kayıt oynatıcı (CanvasLayer 60, oyunu durdurmaz). Etkin dilin `.ogg`'si varsa çalar ve altyazıyı süreye bölüştürür. Yoksa sessiz kipte çalışır: okuma süresi, en az `target_seconds`. Açık diyalog ya da ara sahne varsa bekler. Dokununca kapanır. |
| `scripts/story/recording_pickup.gd`, `scenes/story/recording_pickup.tscn` | Haritadaki teyp (Interactable, istem "Al: <kayıt adı>"). Yer tutucu görseli Polygon2D. |
| `art/pixelbolt/cutscenes/` | `gen_panolar.mjs` (20 tarifin üreticisi), `build.sh` (`npx -y pixelbolt@0.26.0`), `onizleme.py`, 20 JSON tarif. |
| `assets/story/cutscenes/*.png` | 20 pano, 704x396 (640x360 + %10 kaydırma payı). |
| `art/onizleme/cutscenes/` | Her sahnenin panoları alt alta, ve `ekran_<tr|en>_*.png`: her sahneden bir pano, oyunda altyazılı kayıt. Üretici: `scenes/story/cutscene_screenshots.tscn` (xvfb). |
| `locale/en_content.po` | Dosya sonunda `# --- B2 ---`: 69 anahtar (pano metinleri, kayıt başlıkları/satırları/konuşanları, liste başlığı). Var olan anahtarlar ("İlk Büyük Saldırı", "Yer Altı Tesisi", "Yeni Şafak", "Kapalı Kapılar", "Selim", "Dr. Leyla Kaya" ...) yinelenmedi. SOZLUK'a uyuldu, `test_dil_icerik` temiz. |
| `tests/test_ara_sahne.gd` | Aşağıda. |
| `docs/bolumler/B2-SESLER.md` | Seslendirme listesi. |

## Beş ara sahne (her biri 4 pano)
| Sahne | Tetik | Panolar |
|---|---|---|
| Açılış (`acilis`) | Yeni oyunda bölüm 0 → 1 | Yanan şehir; yolda grup, Lider ve Ece; benzin istasyonu; gece telsizde yayın |
| İlk Büyük Saldırı (`buyuk_saldiri`) | `bolum3_tamam` (5. gecenin sabahı hedefini içerir) | Tepeden inen sürü; Brute duvarda; kulede ateş; şafakta ayakta kalan yerleşim |
| Yer Altı Tesisi (`yeralti`) | `lab_kayitlari_alindi` (Bölüm 8, laboratuvar StoryPoint'i) | Atlas koridoru; kırık cam tüp; SINIR-7 ekranı; içeriden açılmış Hücre 0 |
| Yeni Şafak (`yeni_safak`) | `story_ending_reached(yeni_safak)` | Yayın direği; son gece; gün doğumunda cevap veren telsizler; büyüyen yerleşim |
| Kapalı Kapılar (`kapali_kapilar`) | `story_ending_reached(kapali_kapilar)` | Erdem'in kamyonları ve kasa; kapanan hat kapısı; telin ardında bekleyenler; sessiz telsiz |

Finallerde sıra: (açık diyalog, ör. teslim konuşması) → ara sahne → sonsöz ekranı.

## Ses kayıtları (9)
| Kimlik | Konuşan | Nerede |
|---|---|---|
| `son_sinir_yayini` | Sığınak telsizcisi | `bolum1_tamam` (ilk telsiz yayınının tam kaydı) |
| `muhtar_teybi` | Muhtar | Kasaba, teyp |
| `atlas_calisani_teybi` | Atlas çalışanı (günlüğün yazarı) | Orman, teyp |
| `geri_cekilme_emri` | Yzb. Erdem, Nöbetçi | `askeri_kayitlari` (komutanlık kayıtları) |
| `leyla_ses_notu` | Dr. Leyla Kaya | Hastane, teyp |
| `selim_telsizi` | Selim | `selim_tanisildi` |
| `denek0_kaydi` | Atlas araştırmacısı | Yer Altı, teyp |
| `son_nobetci` | Genç asker | Şehir Merkezi, teyp |
| `siginak_kurucusu` | Yaşlı bilim insanı | Son Sığınak, teyp |

Bulunan kayıt StoryState'e `kayit_<id>` bayrağı olarak girer (kayıt/yükleme ile gelir). Görev ekranı → Belgeler listesinin sonunda "▶ <ad>" düğmesi olarak görünür. Dokununca altyazıyla çalar ve döküm okuyucuda görünür.

## Ortak dosyalarda en küçük eklemeler (istisnalar)
- `scenes/world/test_map.tscn`: `Systems/CutsceneDirector` örneği (1 ext_resource + 1 düğüm).
- `scripts/ui/ending_screen.gd` (sonsöz bekleme): ara sahne oynuyorsa `cutscene_finished` beklenir. Diyalog bitince de aynı yoldan geçer (`_on_dialogues_idle` artık `show_ending` yerine `_on_ending` çağırıyor). +10 satır.
- `scripts/ui/menu/main_menu.gd` (tekrar izleme): "Ara Sahneler" düğmesi (en az bir sahne görüldüyse görünür), liste ve geri tuşu (`&"closed_cutscenes"`), test erişimcileri. +16 satır.
- `scripts/ui/quest_page.gd` (belge arşivinde dinleme): bulunan kayıt düğmeleri ve `listen_recording(id)`. +25 satır.
- Bölge sahneleri (`kasaba, orman, hastane, yeralti, sehir, siginak`): yalnız `StoryMarkers/TapeSpot1` (Marker2D) ve altında teyp. ext_resource kimlikleri `b2_` önekli.
- StoryDirector'a dokunulmadı: tetikler CutsceneDirector'da, StoryDirector'ın bayraklarına ve sinyallerine bağlı.

## Nasıl test edildi
- `tests/test_ara_sahne.gd` (118 kontrol çağrısı, döngülerle birkaç yüz kontrol; bir beklenti bilerek bozulunca yakalandı):
  - **Veri:** 5 sahne, 3–5 pano, görsel ≥ 640x360 ve dosya adı, Pixelbolt tarifi var, kısa metin. Tetikler doğru, bayrakları görev/StoryPoint koyuyor. 8–10 kayıt, satırlar, ses tarifi, dosya adları. Her kayıt ya haritada ya bir anla bulunur. Teypler gerçek bölge sahnelerinde StoryMarkers altında bir işaretin üzerinde. Bütün metinler çevrili.
  - **Tetikler:** yeni oyunda açılış oynar, oyun duraklar, sinyaller yayılır, bayrak ve kilit yazılır. Dokunuş önce metni tamamlar sonra ilerler, kaydırma tam piksel, süre dolunca geçer. "Geç" bitirir ve oyunu açar. Bir kez gösterilir (bölüm yeniden değişse de). `bolum3_tamam` → büyük saldırı. Oynarken gelen tetik sıraya girer. Yüklemede ve ekransızda kendiliğinden oynamaz.
  - **Final:** iki finalde ara sahne oynar, sonsöz ekranı bekler (ekran önce eklense de), final müziği, sahne bitince sonsöz. Ara sahne yoksa sonsöz hemen gelir.
  - **Kayıtlar:** sessiz kipte altyazı, konuşan, en az hedef süre, satırlar ilerler, süre bitince/dokununca kapanır. Ara sahne sırasında sıraya girer. Teyp alınınca bayrak kayda girer, teyp gizlenir, kayıt çalar. `askeri_kayitlari` → geri çekilme telsizi. Arşivde düğme, okuyucuda döküm, arşivden dinleme.
  - **Tekrar izleme:** boş liste, kilit Settings kaydından sonra da kalıyor, sıra, tekrar izleme bayrak yazmıyor, geri tuşu. Ana menü düğmesi görünür/gizli.
  - **Kayıt:** JSON üzerinden gösterilen sahne ve bulunan kayıt geri geliyor.
- Hikâye testleri (`test_hikaye`, `test_dil_icerik`, `test_dil_arayuz`, `test_menu`, `test_arayuz3` dahil) temiz.
- xvfb ile gerçek çizim: `art/onizleme/cutscenes/ekran_*.png`. `test_map` doğrudan açılınca açılış sahnesi kendiliğinden başladı (yeni oyun yolu).
- **Cihazda denenmedi.** Ses dosyası olmadığı için yalnız sessiz kip denendi.

## Onay bekleyen kararlar
1. **Metinler:** ara sahne ve kayıt metinlerini ben yazdım (HIKAYE tonunda). Ek ayrıntılar: yayın 03.10'da (Q'nun belgesiyle uyumlu), sığınaktaki telsizci kadın; Atlas'tan kaçan altı bilim insanı; Selim'in kampı "fabrika kampı"; Denek 0 "deney 31"; Şehir Merkezi'nde "Nokta 4".
2. **"Bir kez gösterilir":** kayıt başına bir kez (StoryState bayrağı). Tekrar izleme kilidi kayıttan bağımsız (Settings dosyasında `[cutscenes]`), yeni oyunda da açık kalır. Yeni oyunda açılış yine oynar.
3. **İlk büyük saldırı tetiği** `bolum3_tamam` (bölüm 3 görevi 5. gecenin sabahıyla biter). Oyuncu askerleri geç tamamlarsa sahne de geç gelir.
4. **Ken Burns yalnız kaydırma:** piksel sanatı kesirli ölçekte bozulduğu için yakınlaşma varsayılanı 1. Alanlar veride duruyor.
5. **Pano süresi:** en az 7 sn ya da okuma süresi. Dokunmadan da ilerler.
6. **Tekrar izleme yeri:** yalnız ana menü (görev "ayarlardan ya da ana menüden" diyordu). Ayarlar ekranı B1'in.
7. **Kayıtların yeri:** 6 harita teybi + 3 an (ilk yayın, komutanlık kayıtları, Selim'le tanışma). Anla gelen kayıt diyaloglar bitince çalar.
8. **Altyazı paneli** ekranın üst-ortasında, HUD'ın altında. Oyunu durdurmaz.
9. "Geç" için var olan arayüz anahtarı kullanıldı. İngilizcesi `en_ui.po`'da "Pass"; "Skip" daha doğru olur (B1'in dosyası, aşağıda istek).

## Bilinen eksikler
- **Ses dosyaları yok** (koordinatör üretecek). Dosyalar `assets/story/recordings/<id>_<tr|en>.ogg` olarak eklenince kod değişmeden çalar. Ses `SFX` kanalından çalar, ayrı bir "Ses/konuşma" kanalı yok. Kayıt çalarken müzik kısılmaz.
- **Android geri tuşu** ara sahne sırasında App'e gider (duraklatma menüsü açılabilir). Oynatıcı yalnız `ui_cancel` ile geçer. App'te "ara sahne açıksa geç" kontrolü istenebilir (W'nin dosyası).
- Ara sahne bittiğinde altta `pauses_game` bir diyalog açık kaldıysa oyun duraklatmadan çıkabilir. Uç durum, akışta görülmedi.
- Teyp görseli Polygon2D yer tutucu (panolar Pixelbolt).
- Arşivde seçili kaydın dökümü dil değişince yenilenmez (liste yenilenir).
- Görüntüler kaydırma payıyla 704x396. 640x360'tan geniş (ör. 20:9) ekranda kaplamak için ölçek > 1 olur, pikseller hafif kesirli büyür.

## Çekirdek değişiklik istekleri
- Yok. (`Settings` bilinmeyen bölümleri zaten koruyor; `[cutscenes]` bölümü onunla uyumlu.)

## Diğer bölümlere istekler
- **B1:** `en_ui.po` → "Geç" çevirisini ara sahne bağlamı için "Skip" yapmak (başka yerde "Pass" gerekiyorsa ayrı anahtar). İsterse Ayarlar ekranına da "Ara Sahneler" düğmesi: `CutsceneGallery.menu_label()` ve `has_items()`.
- **W/koordinatör:** `App.handle_back` içinde açık ara sahne varsa `CutscenePlayer.skip()`.
- **Koordinatör:** MIMARI'ye: B2 grupları ve bayrakları (aşağıda), `test_map` → `Systems/CutsceneDirector`.

## Diğer bölümlerin bilmesi gerekenler
- **Sinyaller:** yeni sinyal yok. EventBus'taki `cutscene_started(id)` / `cutscene_finished(id)` kullanılıyor (tekrar izlemede de yayılır).
- **Gruplar:** `cutscene_director`, `cutscene_player`, `recording_player`.
- **Bayraklar:** `ara_sahne_<id>` (gösterildi), `kayit_<id>` (bulundu).
- **Sınıflar:** `CutscenePanel`, `CutsceneData`, `CutsceneLibrary`, `CutscenePlayer`, `CutsceneDirector`, `CutsceneGallery`, `RecordingData`, `RecordingPlayer`, `RecordingPickup`.
- **Ekransız (headless) çalışmada** ara sahneler kendiliğinden oynamaz (testler/simülasyon durmasın). Testte `CutsceneDirector.autoplay_headless = true`.
- **API:** `CutsceneDirector.find(tree).trigger(data)`, `CutsceneDirector.find_recording(node, rec)`, `CutsceneDirector.play_recording(tree, rec)`, `RecordingPlayer.ensure(tree)`, `CutsceneLibrary.get_default()`.
- **Pano yeniden üretimi:** `art/pixelbolt/cutscenes/build.sh`. Ekran görüntüleri: `xvfb-run -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 res://scenes/story/cutscene_screenshots.tscn -- --lang tr`.
