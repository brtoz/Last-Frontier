# V2. Varlık: Binalar ve Nesneler: Rapor

Dal: `bolum/varlik-bina`. Durum: tamam. `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ. **Cihazda denenmedi.**

## Ne yapıldı
8 bina, 17 nesne ve isteğe bağlı 6 zemin karosu Pixelbolt 0.26.0 ile üretildi. Görsel yapay zekâ servisi kullanılmadı (KARARLAR 43).

Dalda yalnızca şunlar var: `assets/buildings/`, `assets/environment/`, `art/`, `tools/art/`, `docs/` ve `tests/test_varlik_bina.gd`. Oyun koduna dokunulmadı.

### Nasıl üretiliyor
| Dosya | Görev |
|---|---|
| `tools/art/bina_tarif.mjs` | Tarif üreteci. Çizimleri palet anahtarlı piksel ızgarasında yapar ve Pixelbolt tarifine (`grid` işlemi) yazar. Rastgelelik tohumludur. |
| `tools/art/bina_binalar.mjs`, `bina_nesneler.mjs` | Bina ve nesne çizimleri (seviye, döngülü idle kareleri). |
| `tools/art/lib/piksel.mjs` | Çizim araçları (tahta, taş, oluklu sac, pencere, çatı), genel inşaat ve hasar aşamaları, yıkım için bodies kaynağı. |
| `tools/art/lib/godot_tres.mjs` | Pixelbolt'un SpriteFrames çıktısını sözleşmeye uyarlar: `res://` yolu, tam sayı FPS. |
| `tools/art/build_bina.sh` | Tarifleri işler: `assets/<kat>/<id>/<id>.png` ve `<id>_frames.tres`, önizlemeler, zemin karoları. |
| `art/pixelbolt/palette.json` | Ortak palet ve rampalar. |
| `art/pixelbolt/<kat>/<id>.json` | Tarifler (kaynak). |
| `art/pixelbolt/buildings/<id>.yikim.bodies.json` | Yıkım fizik kaynakları. |
| `art/pixelbolt/environment/ground/ground.autotile.json` | Zemin autotile kaynağı. |

**Yeniden üretim:**
- `tools/art/build_bina.sh --tarif`: tarifleri yeniden yazar ve işler (~1 dk).
- `tools/art/build_bina.sh`: yalnızca mevcut tarifleri işler.
- Kimlik verilebilir, ör. `tools/art/build_bina.sh --tarif storage wall`.

Üretim belirlenimci: yeniden çalıştırınca aynı baytlar çıkar (denendi, `git status` temiz kaldı).

**Kullanılan Pixelbolt araçları:**
- `render`: sayfa ve SpriteFrames.
- `bodies` (fizik): bütün binaların `destroyed` animasyonu. Hasarlı görüntü parçalara bölünüyor, parçalar yerçekimiyle çöküp yığılıyor; son karelerde kömürleşme uygulanıyor.
- `autotile`: zemin karoları.
- `gif`: önizleme.
- `scene` gerekmedi; toplu görünüm için oyun içi ekran görüntüsü alındı.

### Sözleşme
- Her varlık için `assets/<kat>/<id>/<id>.png` ve `<id>_frames.tres` (`SpriteFrames`, `res://` yolları doğru).
- Sayfada her animasyon ayrı satırda (MIMARI: "her satır bir animasyon"). Kısa satırlar boş hücrelerle tamamlandı.
- Karenin son satırı taban; çizimler yatayda ortada; bir varlığın bütün animasyonlarında kare boyutu aynı.
- Alfa yalnızca 0/255; en büyük dokular 576x288 (hastane) ve 192x672 (kule); sınır 1024.
- Binalarda dış kontur ve yeşil yok, ışık sol üstten, pencerelerde lamba sarısı. Toplanabilir ve belgede 1 px kontur.
- Godot içe aktarma: lossless, mipmap kapalı, Fix Alpha Border açık (`.import` dosyaları eklendi).

### Binalar (`assets/buildings/<id>/`)
Bütün binalarda ortak animasyonlar:
- `construction`: 4 kare @4, döngüsüz (iskele, %33, %66, bitmiş). S ilerlemeye göre kareyi seçiyor.
- `damaged`: 1 kare.
- `destroyed`: 6 kare @12, döngüsüz.

| Kimlik | Kare | idle | Seviyeler (idle_2 / idle_3) |
|---|---|---|---|
| `wall` | 16x48 | 1 kare | ahşap kazık → taş taban → metal kaplama ve dikenli tel |
| `watchtower` | 32x112 | 1 kare | açık korkuluk → tahta korkuluk ve kapalı kabin → metal kaplama, projektör, anten |
| `storage` | 64x56 | 1 kare | ahşap ambar → taş temel, çatı penceresi, sandıklar → oluklu metal çatı, baca, metal yamalar |
| `farm` | 80x48 | 2 kare @3 (ekin salınımı) | ekin ve korkuluk → sundurma, balkabakları → su kulesi, sulama borusu |
| `engineering_workshop` | 80x64 | 4 kare @6 (baca dumanı) | seviyesiz |
| `ammo_workshop` | 64x64 | 4 kare @6 (ocak ateşi ve duman) | tahta çatı → oluklu çatı, kum torbaları → metal kaplama, ikinci baca, kapı lambası |
| `hospital` | 96x72 | 1 kare | seviyesiz |
| `research_desk` | 48x48 | 1 kare | seviyesiz |

Seviyeli binalarda `idle_2` ve `idle_3`, `idle` ile aynı kare sayısında ve FPS'te.

### Nesneler (`assets/environment/<id>/`)
| Kimlik | Kare | Animasyon |
|---|---|---|
| `wood_pickup`, `metal_pickup`, `food_pickup`, `ammo_pickup`, `medicine_pickup`, `fuel_pickup` | 16x16 | `idle` 2 kare @3 |
| `supply_cache` | 32x32 | `idle` (kapalı, kilitte lamba vurgusu), `open` (kapak açık, içi boş) |
| `debris` | 48x40 | `idle` |
| `barricade` | 64x56 | `idle` |
| `broken_bridge` | 80x32 | `idle` (orta boşluk şeffaf) |
| `checkpoint_gate` | 64x64 | `idle` |
| `locked_door` | 48x72 | `idle` |
| `vehicle_wreck` | 64x28 | `idle` (tuğla takozlu, patlak lastikli, paslı) |
| `vehicle` | 64x28 | `idle` (onarılmış: tekerlekler, turuncu şerit, yanan far) |
| `vehicle_sign` | 16x32 | `idle` |
| `document` | 16x16 | `idle` 2 kare @3 |
| `story_point` | 16x32 | `idle` |

### Zemin karoları (isteğe bağlı)
- Dosyalar: `assets/environment/ground/ground_{top_a,top_b,top_c,fill,edge_l,edge_r}.png` (16x16), Pixelbolt `ground` autotile ön ayarından türetildi.
- Yatayda dikişsiz döşeniyor.
- **Oyuna bağlı değil:** bağlamak S'nin ya da koordinatörün işi.

### Önizlemeler (`art/onizleme/`, 8x, koyu gri)
- `buildings/<id>.png`: bütün kareler, her satır bir animasyon.
- `buildings/<id>_<animasyon>.gif`: çok kareli animasyonlar (construction, destroyed, döngülü idle'lar).
- `environment/<id>.png` ve toplanabilir/belge GIF'leri.
- `environment/ground_harita.png`: zemin karolarının test haritası.
- `oyun/bina.png`, `oyun/bina_gece.png`, `oyun/nesne.png`: oyun içi ekran görüntüleri (aşağıda).

`art/.gdignore` ile önizleme ve tarifler Godot içe aktarmasının dışında.

## Nasıl test edildi
`tests/test_varlik_bina.gd` (TEMİZ) her varlık için şunları denetliyor:
- `.tres` yükleniyor ve `SpriteFrames`.
- Gereken animasyonlar var; kare sayısı, FPS ve döngü beklenenle aynı; kare süreleri eşit.
- Her kare `AtlasTexture`, doku yolu doğru, kare boyutu doğru.
- Her karenin son satırında dolu piksel var (taban).
- Yarı saydam piksel yok.
- Doku ≤ 1024, ≤ 8 animasyon × 8 kare.
- Bina genişliği 16'nın katı; seviyesiz binada `idle_2` yok.
- Zemin karoları 16x16 ve alfa 0/255.

Testin hatayı yakaladığı da denendi: duvar yüksekliği yanlış yazılınca 17 hata verdi.

**Oyun içi deneme:** `bolum/gorsel` ayrı bir yerel klonda birleştirildi (**gönderilmedi**). Xvfb altında `test_map` açıldı, bütün binalar (çeşitli seviyeler, hastane hasarlı) ve nesneler zemine dizildi, ekran görüntüleri alındı.
- Gündüz: bütün varlıklar S'nin `VisualComponent`'iyle yükleniyor, tabanlar zemine oturuyor, yer tutucular gizleniyor. Seviye (`idle_2/idle_3`) ve `damaged` doğru seçiliyor; duman, ateş ve parıltı oynuyor.
- Gece: CanvasModulate ve S'nin bina ışıkları birlikte çalışıyor.

**Android cihazda denenmedi.**

## Sapmalar
1. **Boyutlar yer tutuculardan büyük:** binalar Art Bible 7 boyutlarında, mevcut `ColorRect` yer tutucuları ise daha küçük (ör. depo yer tutucusu ~50x42, sprite 64x56). Çarpışma ve inşa alanı ayarları gerekirse S ya da I/B bölümü bakmalı.
2. **Duvar 16x48:** Art Bible ve S'deki gibi. Yer tutucu ve çarpışma kutusu ise 56 yüksekliğinde.
3. **Sayfa düzeni:** Art Bible 6 her animasyonu ayrı PNG istiyor, MIMARI ise tek sayfa ("her satır bir animasyon"). MIMARI'ye uyuldu; Pixelbolt ayrıca animasyon başına şerit de üretebiliyor.

## Onay bekleyen kararlar
1. **Ölçüsü verilmeyen boyutlar:**
   - `farm` 80x48, `research_desk` 48x48, `engineering_workshop` 80x64, `ammo_workshop` 64x64, `storage` 64x56. Art Bible "Depo, atölyeler 64x56-80x64" dışında ölçü vermiyor.
   - Engeller yer tutucu boyutuna göre: `debris` 48x40, `barricade` 64x56, `broken_bridge` 80x32, `checkpoint_gate` 64x64, `locked_door` 48x72.
2. **Toplanabilir "süzülme" yerine parıltı:** 2 kare @3 korundu, ama ikinci karede nesne yukarı kalkmıyor; lamba sarısı 1 px vurgu ve küçük yıldız yanıp sönüyor. Gerekçe:
   - Kalkan kare taban kuralını (son satır dolu) bozar.
   - Art Bible 3.3'e göre yalnızca etkileşim vurgusu lamba sarısı titreyebilir.
   - Gerçek süzülme istenirse kodda 1 px `offset` ile yapılabilir.
3. **Belge de parıltılı (2 kare @3):** sözleşmede tek kare yazıyordu; S'nin `PropVisual`'ı `idle`'ı oynattığı için uyumlu.
4. **Döngülü idle'lar:** çiftlik ekin salınımı, mühendislik atölyesi duman, mühimmat atölyesi ateş ve duman. Lamba sarısı titremiyor (Art Bible 3.3); ateş turuncu.
5. **`construction` FPS 4 ve döngüsüz:** S'ye göre FPS önemsiz.
6. **Seviye farkları:** yukarıdaki tablodaki gibi (güçlendirme, kat, metal kaplama).
7. **Yıkım fizikle:** parçalar her binada aynı tohumla çöküyor. Son iki karede kömürleşme ve sönmüş pencereler; S enkazı son karede 3 sn tutuyor.
8. **Kontur ve vurgu:**
   - Engellerde ve araçta lamba sarısı vurgu yok; etkileşim istemi arayüzde.
   - Depo, tabela ve hikâye noktasında 1-2 px lamba vurgusu var.
9. **Renkler:** yakıt bidonu kırmızı değil pas turuncusu (kırmızı hasar/düşmana ayrılı). Kontrol noktası bariyeri kırmızı-beyaz (tehlike anlamında).
10. **Pixelbolt sürümü sabit:** `pixelbolt@0.26.0` sabitlendi (görev tanımında `@latest`), yeniden üretim aynı sonucu versin diye. `PIXELBOLT` ortam değişkeniyle değiştirilebilir.

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **S (görsel):**
  - Bütün bina ve nesne kare dosyaları S'nin beklediği yollarda; ek kod gerekmeden yükleniyor.
  - Pencere lambaları sprite'ın içinde. Gece CanvasModulate onları da koyulaştırıyor; Art Bible 3.2 "ışık kaynakları unshaded" diyor. İstenirse ayrı `<id>_light.png` ışık katmanı üretebilirim (bina-cevre.md'de isteğe bağlı olarak geçiyor).
- **Koordinatör:**
  - Zemin karoları hazır, bağlı değil.
  - Yer tutucu boyutlarıyla sprite boyutları farklı (Sapmalar 1-2).
  - `docs/pixelbolt/URETIM-KAYDI.md`'ye "V2" bölümü eklendi. Diğer V oturumları da dosya sonuna ekliyorsa birleştirmede basit bir çakışma çıkabilir.
- Yeni sinyal, grup ya da sahne yok.
