# V3. Varlık: Arka Planlar ve Efektler (RAPOR)

**Dal:** `bolum/varlik-arkaplan` · **GDD:** 13.4, 13.5 · **Durum:** bitti, `tools/check.sh` ve `tools/test.sh` TEMİZ. **Android cihazda denenmedi.**

## Özet
- 9 bölgenin parallax katmanları: 27 PNG (`assets/environment/<bölge>/layer_{1,2,3}.png`).
- 10 efekt: `assets/effects/<id>/<id>_frames.tres` (`SpriteFrames`) ve aynı klasörde `<id>.png`.
- 11 UI ikonu (isteğe bağlı iş): `assets/ui/icon_<ad>.png`.
- Hepsi Pixelbolt ile üretildi; tarifler repoda. Tek komutla yeniden üretilir: `tools/art/build_arkaplan.sh`. Aynı çıktıyı verdiği (git diff boş) denendi.
- Oyun koduna, çekirdeğe ve ortak dosyalara dokunulmadı. Dalda yalnızca `assets/`, `art/`, `tools/art/`, `docs/` ve `tests/test_varlik_arkaplan.gd` var.

## 1. Parallax katmanları
| Katman | Boyut | Hız (S) | İçerik |
|---|---|---|---|
| `layer_1` | 512x160 | 0,10 | Uzak siluet: tepeler, sönük şehir/orman, açık ve düşük kontrastlı |
| `layer_2` | 512x144 | 0,30 | Orta-uzak: binalar, elektrik hattı, kuleler |
| `layer_3` | 512x128 | 0,60 | Orta: en koyu katman, en ayrıntılı ön siluetler |

Kurallar:
- Şeffaf arka plan, alfa yalnızca 0/255.
- Alt satır tamamen dolu (zemin), üst satır şeffaf.
- 512 px'de dikişsiz: kenardan taşan her şekil öbür kenarda devam eder.
- Atmosferik perspektif (Art Bible 8): uzak katman gökyüzü mavisine yakın açık gri, yakın katman koyu.
- Binalarda yeşil yok. Pencerelerde lamba sarısı; terk edilmiş bölgelerde çok seyrek, yerleşimlerde (başlangıç, sığınak) daha sık.
- `layer_0` (gökyüzü dokusu) eklenmedi: gökyüzünü `DayNightVisual` boyuyor, düz renk günün her saatinde uyumlu.

| Bölge | Tema (uzak → yakın) |
|---|---|
| `orman` | Çam ve ölü ağaçlı tepeler → sık çam kütlesi ve ölü ağaçlar → kalın, yer yer kırık ölü gövdeler, devrik kütük, çalılar |
| `baslangic` | Uzak evler → ev sırası, çam, elektrik hattı → tahta perde, ışıklı barakalar, ölü ağaç |
| `kasaba` | Yıkık çatılar, su kulesi → apartman/ev sırası (çökmüş çatılar) → yıkık evler, terk edilmiş arabalar, moloz |
| `askeri` | Tepeler, uzak gözetleme kuleleri → kuleler, çadırlar, tel örgü → dikenli çit, kum torbalı bunkerler, beton bariyerler, tank tuzakları, direkte soluk sancak |
| `yeralti` | Kayalık tepeler → havalandırma bacaları ve boru hattı → kaya yamacına gömülü tesis girişi (tünel ağzı, levha), borular, tanklar, çit |
| `hastane` | Şehir siluetleri → büyük hastane binası (çatıda soluk kırmızı haç) → ambulans saçağı, devrik ambulanslar, çit, ölü ağaç |
| `sanayi` | Fabrika bacaları → testere dişi çatılı fabrikalar, bantlı bacalar, tank → silolar, merdivenler, boru hatları, vinç kafesleri |
| `sehir` | Kırık tepeli gökdelenler → bina sırası (delik pencereler) → yıkık bloklar, devrik otobüs, trafik lambası direkleri |
| `siginak` | Tepeler, telsiz antenleri → bunkerler, çit → büyük beton kubbe ve çelik kapı, kum torbası siperleri, ışıklı mazgallar, kule feneri |

Önizlemeler (`art/onizleme/environment/`):
- `<bölge>_layer_<n>_8x.png`: katman, 8x, koyu gri zemin.
- `<bölge>_bilesik.png`: gökyüzü ve 3 katman, 640x360 kesit, 2x. Gündüz, akşam ve gece alt alta; gece rengi CanvasModulate benzetimidir.

## 2. Efektler
Her efekt tek animasyon içerir:
- Animasyon adı `default`, kare süreleri 1.0.
- Doku yolu `res://assets/effects/<id>/<id>.png`; şerit tek satır.
- Kareler sağa bakar; sola için `flip_h`.

| id | Kare | FPS | Döngü | Kaynak | S tetikleyicisi (bugün `CPUParticles2D`) |
|---|---|---|---|---|---|
| `campfire` | 4 × 16x24 | 6 | evet | ön ayar `campfire` | `scenes/effects/campfire.tscn` alevi (`flame.gd` titremesinin yerine) |
| `lamp_flame` | 4 × 16x24 | 6 | evet | ön ayar `torch`; sopa silindi, alev zemine indirildi | `scenes/effects/lamp_post.tscn` alevi |
| `build_sparkle` | 4 × 48x48 | 10 | hayır | ön ayar `coin-sparkle` | Bina tamamlanınca (`EventBus.building_completed`). S bugün burada yalnız toz çıkarıyor; parıltı tozla birlikte eklenebilir. |
| `dust` | 6 × 48x48 | 12 | hayır | ön ayar `smoke-puff`, toprak tonları; zemine indirildi | Toz: inşaat başlangıcı ve her %25, tamamlanma, yıkım (enkazla birlikte) |
| `hit_spark` | 3 × 16x16 | 16 | hayır | elle yazılmış fx kaynağı | Kıvılcım: zombi binaya vurunca |
| `spit` | 4 × 16x16 | 12 | hayır | elle yazılmış fx kaynağı | Tükürük: Spitter ateş edince (ağızda), sağa püskürür |
| `muzzle_flash` | 3 × 16x16 | 24 | hayır | elle yazılmış fx kaynağı | Namlu ışığı: asker menzilli atışı. Namlu karenin sol kenarında, ışık sağa uzanır. |
| `explosion` | 8 × 48x48 | 16 | hayır | ön ayar `explosion` | Bugün tetikleyicisi yok (ileride patlayıcı, yakıt varili vb.) |
| `blood_zombie` | 4 × 16x16 | 14 | hayır | elle yazılmış fx kaynağı | Kan: zombi hasar alınca ve ölünce (koyu yara kırmızısı) |
| `blood_human` | 4 × 16x16 | 14 | hayır | elle yazılmış fx kaynağı | Kan: insan hasar alınca ve ölünce (açık kırmızı) |

- Zemine oturan efektlerin (`campfire`, `lamp_flame`, `dust`) karelerinin son satırı tabandır.
- Kıvılcım, kan, tükürük ve namlu ışığı noktaya göre ortalıdır; namlu ışığında nokta sol kenardır.
- Kükreme (Denek 0) için ayrı kare üretilmedi: S'nin halka + toz çizimi kalabilir, ya da `dust` kullanılabilir.

Önizlemeler: `art/onizleme/effects/<id>_8x.png` (şerit) ve `<id>.gif` (8x, koyu gri zemin, gerçek FPS).

## 3. UI ikonları (isteğe bağlı)
`assets/ui/icon_<ad>.png`, 16x16, 1 px koyu kontur, şeffaf. Önizleme: `art/onizleme/ui/icons_8x.png`.

| Ad | Çizim |
|---|---|
| `wood` | Kütük yığını |
| `metal` | Metal levhalar |
| `food` | Konserve kutusu |
| `ammo` | Üç mermi |
| `medicine` | İlk yardım çantası |
| `fuel` | Bidon |
| `health` | Kalp |
| `day` | Güneş |
| `night` | Hilal ve yıldızlar |
| `build` | Çekiç |
| `upgrade` | Yeşil yukarı ok |

Bağlamak Dalga B (X. Cila) işi.

## Yeniden üretim
| Komut | Ne yapar |
|---|---|
| `tools/art/build_arkaplan.sh` | Hepsi: katmanlar + efektler + ikonlar (~40 sn) |
| `tools/art/build_arkaplan.sh orman sehir` | Yalnızca o bölgelerin katmanları |
| `tools/art/build_efekt.sh [id ...]` | Efektler |
| `tools/art/build_ikon.sh` | İkonlar |

Dosyalar:
- **Kaynaklar (GDD 20.4):**
  - `art/pixelbolt/environment/<bölge>_layer_<n>.json`: Pixelbolt tarifi. `tools/art/gen_arkaplan.mjs` yazar; bölge başına sabit tohumla deterministik.
  - `art/pixelbolt/effects/<id>.json`: derlenmiş tarif. Elle yazılanların kaynağı ayrıca `<id>.fx.json`.
  - `art/pixelbolt/ui/icons.json`: elle çizilmiş grid tarifi.
- **Yardımcılar:**
  - `tools/art/fx_post.mjs`: torch sopasını siler, kareleri zemine indirir. Pixelbolt `.tres` çıktısını sözleşmeye uydurur: `res://` yolu, `default` adı, FPS, döngü.
  - `tools/art/onizleme.py`: önizlemeler; Pillow gerekir, yoksa atlanır.
- `art/.gdignore` eklendi: Godot önizleme PNG'lerini içe aktarmaz.
- Üretim kaydı: `docs/pixelbolt/URETIM-KAYDI.md` → "V3" bölümü.

## Nasıl test edildi
`tests/test_varlik_arkaplan.gd` (TEMİZ):
- **Parallax:** 27 dokunun her biri için şunlar denetleniyor:
  - yükleniyor ve boyutu doğru;
  - yarı saydam piksel yok;
  - alt satır tamamen dolu, üst satır tamamen dolu değil;
  - dikiş: ilk ve son sütunun siluet yüksekliği farkı ≤ 12 px, alfası uyuşmayan satırlar ≤ %25.
- **Efektler:** her biri için şunlar denetleniyor:
  - `.tres` yükleniyor, `SpriteFrames`;
  - tek animasyon, adı `default`;
  - kare sayısı, FPS ve döngü tablodaki gibi;
  - her kare `AtlasTexture`, doku yolu doğru, kare boyutu doğru, süresi 1.0;
  - yarı saydam piksel yok, boş kare yok;
  - zemine oturan efektlerde son satırda dolu piksel var;
  - doku ≤ 1024.
- **İkonlar:** 16x16, alfa 0/255, boş değil.

**Oyun içi:**
- Yerelde ayrı bir dal (`yerel/v3-deneme`, gönderilmedi) açıldı ve `origin/bolum/gorsel` birleştirildi.
- Xvfb altında `test_map` açıldı. Oyuncu her bölgenin ortasına taşındı ve 11:00, 18:30, 23:00'te ekran görüntüsü alındı.
- Sonuçlar `art/onizleme/oyun_ici/`:
  - `bolgeler_gunduz.png`: 9 bölge, gündüz.
  - `orman_gun_aksam_gece.png`: orman, gündüz/akşam/gece.
- Gözlenenler:
  - `RegionBackground` dokuları buluyor ve yer tutucu çizimin yerine çiziyor.
  - Katmanlar zemine oturuyor; parallax kayması ve tekrarda dikiş görünmüyor.
  - Gece CanvasModulate ile kararıyor.
  - Konsolda betik hatası yok.
  - Açılıştaki telsiz konuşma kutusu ekranın alt yarısını örtüyor; o durumda görüntü alındı.

## Bilinen eksikler
- **Android cihazda denenmedi.**
- Efekt kareleri ve ikonlar henüz oyuna bağlı değil: S `CPUParticles2D` kullanıyor, bağlama entegrasyon işi. Parallax doku olduğu için kendiliğinden çalışıyor.
- 4. parallax katmanı (S'de hız 0,80) ve ön plan (`fg_*`) üretilmedi; görevde yoktu.
- `campfire` ön ayarı 16x24'e sığdırılırken duman tepeden yaklaşık %16 kırpıldı; alev ve kütükler tam.
- Katmanlardaki ışıklı pencereler CanvasModulate'ten etkileniyor: gece sönük görünür. Art Bible'daki "gece sıcak ada" etkisi için ayrı bir parlama katmanı gerekir (aşağıdaki karar 6).
- Doku belleği: 9 bölgenin katmanları birlikte yaklaşık 8 MB (RGBA8, 27 × 512 × ~144). Art Bible'ın 48 MB bütçesinde; `RegionBackground` bütün bölgelerin dokusunu açılışta yüklüyor.

## Onay bekleyen kararlar
1. **`layer_0` yok:** gökyüzü dokusu eklenmedi; renk `DayNightVisual`'dan.
2. **Efekt animasyon adı `default`:** tek animasyon, kare süreleri 1.0, hız `speed` ile.
3. **Efekt kimlikleri:** `campfire, lamp_flame, build_sparkle, dust, hit_spark, spit, muzzle_flash, explosion, blood_zombie, blood_human`.
4. **Görevde boyutu verilmeyen efektler:**
   - namlu ışığı 16x16, 3 kare @24;
   - patlama 48x48, 8 kare @16;
   - kan 16x16, 4 kare @14, iki renk (zombi/insan ayrımı S'deki renk farkına göre).
5. **Tükürük** mermi döngüsü değil, ağızdan tek seferlik püskürme; soluk sarı-yeşil.
6. **Işıklı pencereler** parallax dokusunun içinde ve CanvasModulate altında. İstenirse pencereler ayrı bir dokuya (`layer_<n>_glow.png`) ayrılıp unshaded çizilebilir; bu S/entegrasyon kodu ister.
7. **Hastane haçı ve ambulans işareti** soluk kırmızı (`#8e4a4e`, `#9a3a40`). Art Bible kırmızıyı hasar ve düşmana ayırıyor; tehlike kırmızısıyla karışmasın diye doygunluk düşük tutuldu.
8. **Askerî bölge** zeytin-gri tonlarda (bunker, çit, sancak). Bunlar arka plan siluetidir; "binalarda yeşil yok" kuralı oyun alanındaki binalar için yorumlandı. İstenirse beton grisine çekilir (tek satır renk değişikliği).
9. **Dikiş testi eşikleri:** ilk/son sütun siluet farkı ≤ 12 px, alfa uyuşmazlığı ≤ %25. Bina kenarı tam dikişe denk gelirse test yakalıyor; üretici bunu önlemek için binaları dikişin üstüne bindiriyor.
10. **Parallax tarifleri** elle yazılmış 512 px grid yerine bir Node betiğiyle (`gen_arkaplan.mjs`) yazılan Pixelbolt işlem listeleri (polygon, rect, line, ellipse). Çizimi Pixelbolt yapıyor; JSON'lar repoda.
11. **Önizlemeler** Python/Pillow ile birleştiriliyor (yalnızca inceleme; oyun varlığı değil).

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **Entegrasyon (S kodu) için öneri:** Efektleri `SpriteFrames` ile oynatan küçük bir yol. Bu V3'ün işi değil, oyun koduna dokunulmadı.
  - Tek seferlik efektte `AnimatedSprite2D` → `play("default")` → `animation_finished` ile sil; döngülülerde (`campfire`, `lamp_flame`) sürekli oynat.
  - Konum tam sayıya yuvarlanmalı.
  - Sola dönükte `flip_h`: namlu ışığı ve tükürük. Namlu ışığında `centered = false` ve `offset.y = -8` önerilir, nokta sol kenarda.
  - Zemine oturanlarda (`campfire`, `lamp_flame`, `dust`) `offset.y = -kare_yüksekliği/2`.
  - Art Bible: efektlerde additive karışım ve ışık kaynakları unshaded.
- Yeni sinyal, grup ya da sahne yok.
- **Kare dosyası yolları** S raporundaki sözleşmeye uygun: `assets/environment/<bölge>/layer_<n>.png`, `assets/effects/<id>/<id>_frames.tres`.
- **V1/V2:** `docs/pixelbolt/URETIM-KAYDI.md`'nin sonuna "V3" bölümü eklendi. Üstteki ortak tabloya dokunulmadı; eski "Parallax katmanları … planlı" satırı koordinatör birleştirirken kaldırılabilir.
