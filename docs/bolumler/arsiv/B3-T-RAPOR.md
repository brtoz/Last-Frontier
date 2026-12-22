# B3. Performans ve Denge: Rapor

Dal: `bolum/denge2` · GDD 17.6, 4.3, 7.4 · **Cihazda denenmedi.** Ölçümler bulut kapsayıcısında alındı (4 çekirdek x86; çizimli koşu xvfb + yazılımsal OpenGL/llvmpipe). Sim koşuları ekransız, `time_scale` 8.

## 1. Bölgesel yükleme

### Bulgu (önce)
`RegionManager` uzak bölgeleri zaten kapatıyordu: bölge düğümü `PROCESS_MODE_DISABLED` ve gizli, çarpışmalar fizikten çıkıyor, parçacıklar duruyor, ışıklar sönüyor. Ölçüm sahnesinde oyuncu yerleşimdeyken 9 bölgenin 6'sı uykuda ve bu bölgelerde işleyen düğüm yok.

Kalan yük: sınır payı (1200 px) yüzünden etkin kalan komşu bölgelerin içeriği. Oyuncu x = 0'dayken Orman ve Kasaba etkin. Bu iki bölgedeki karşılaşma grupları (Orman 27, Kasaba 18 işleyen düğüm) ekranın çok dışında dolaşmaya devam ediyordu, toplanabilir `Area2D`'leri de fizikteydi.

### Yapılan
- `region.gd`: `update_content(focus_x, margin)` ve `set_content_asleep(n, asleep)` eklendi. Etkin bölgede `Encounters`, `Pickups`, `Caches` ve `Secrets` kapsayıcılarının oyuncudan `margin`'den uzak çocukları uyur.
  - Yalnız `process_mode` değişir. Önceki kip `region_content_asleep` meta değerinde saklanır ve uyanınca geri yüklenir.
  - Görünürlüğe dokunulmaz, çünkü toplanabilir, depo ve belge kendi görünürlüğünü yönetiyor.
  - Engeller (yol keser), araç, hikâye noktaları (`StoryMarkers`) ve kurtarılacaklar (`Survivors`) bilerek uyutulmuyor.
- `region_manager.gd`: `CONTENT_MARGIN = 900` px (ekran yarı genişliği ~400 + dolaşan grubun taşma payı ~280 üstü). `refresh()` her bölge için `update_content` çağırır. Araç yolculuğu ve bot ışınlanması `refresh()` çağırdığı için içerik aynı adımda uyanır.
- Kayıt: düğümler ağaçta ve `saveable` grubunda kalır, `get_save_data()` değişmez (testli).
- Gece savunması: birlik, zombi ve binalar bölgelerin içinde olmadığı için etkilenmez. Yerleşimi içeren bölge hep etkin.

### Ölçüm (`tools/bench/run_bench.sh 15`, 2'şer koşu; bench artık işleyen düğüm ve fizik nesnesi sayısını da yazar)

| Ölçüt | Önce (headless) | Sonra (headless) | Önce (xvfb, YÜKSEK) | Sonra (xvfb, YÜKSEK) |
|---|---|---|---|---|
| İşleyen düğüm | 373 – 380 | 327 – 336 | 382 – 387 | 327 – 340 |
| Etkin fizik nesnesi | 101 | 86 | 101 | 86 |
| Çarpışma çifti | 141 – 143 | 126 – 127 | 140 – 141 | 126 – 128 |
| Fizik karesi ort. (ms) | 6,0 – 7,2 | 5,1 – 5,8 | 5,8 – 5,9 | 5,1 – 5,4 |
| Fizik karesi p99 (ms) | 10,5 – 14,1 | 7,0 – 8,0 | 7,1 – 8,1 | 6,2 – 6,3 |
| İşlem (_process) ort. (ms) | 3,0 – 3,5 | 2,0 – 2,2 | (çizim dahil) | (çizim dahil) |
| Kare süresi ort. (ms) | (*) | (*) | 59,6 – 59,7 | 58,1 – 58,4 |
| Kare süresi p99 (ms) | (*) | (*) | 71,6 – 74,7 | 67,8 – 74,6 |
| Toplam düğüm | 4295 – 4308 | 4297 – 4298 | 4307 – 4308 | 4295 – 4298 |

(*) Ekransız kipte Godot kare başına ~6,9 ms bekliyor; kare süresi orada anlamsız.

**Not, çizim:** xvfb'de YÜKSEK kalitede kare ~60 ms (17 FPS), DÜŞÜK'te 8 ms (126 FPS). Aradaki fark 2D ışık ve gölgelerin yazılımsal OpenGL maliyeti (T raporundan bu yana gerçek sprite ve ışıklar geldi). Gerçek mobil GPU'da durum farklı olur, ama ORTA/YÜKSEK seviyelerinin cihazda mutlaka ölçülmesi gerekiyor (bkz. "Cihazda ölçülmesi gerekenler").

## 2. Denge (bot)

### Bot değişiklikleri (`tools/sim/`)
- **`sim_denge.gd`:**
  - Her gün doğumunda `GUN_OZET`: stok, moral ve kademesi, hava, nüfus/sınır, enfekte sayısı.
  - `DENGE_SONUC`'a eklenenler: toplam, gündüz ve enfekte ölümler, enfeksiyon/iyileşme, moral kademesi süre oranları, hava günleri, çantadan teslim, en düşük stoklar.
  - Süre dolunca da sonuç yazılır.
- **`sim_story.gd` ekonomi kipi (`economy=1`):**
  - Stok doldurulmaz.
  - Gündüz kaynak azsa (odun/metal 60'tan, yiyecek kişi başı 2'den, mühimmat 30'dan, ilaç 3'ten az) 3 adımın 2'sinde toplama yolculuğu yapılır. Bot açık bölgelerdeki en yakın toplanabilirden çantayı doldurur ya da depoyu arar, sonra yerleşime dönüp teslim eder.
  - Işınlanma yürüme süresi kadar bekletir (140 px/sn).
  - İnşa sırası: duvarlar → Odun Atölyesi → Kışla → Metal Atölyesi → Çiftlik → Mühendislik → Mühimmat → duvar yükseltmeleri → diğerleri. Parası yetmeyen sıradaki binada biriktirir.
  - Nüfus sınırı doluysa önce Karargâh yükseltilir.
  - Mühimmat Atölyesi kurulduktan sonra duvar dışı harcamalarda 8 metal yedek tutulur.
  - Araştırma Mühimmat Atölyesi'nden sonra başlar. Asker oranı %40.
  - Parası yetmeyen engelde takılma hatası düzeltildi.
- Ortak: oyuncu her karede iyileşir (ekonomi kipinde yolculuk beklemesi uzun).

### Veri değişiklikleri (önce → sonra)

| Dosya | Değer | Önce | Sonra | Gerekçe |
|---|---|---|---|---|
| `data/regions/kasaba.tres` | `resource_multiplier` | 1,0 | **1,5** | Erken oyunda metal yok denecek kadar az (Kasaba'da 6 metal noktası × 1 metal). 1,5 ile metal noktası 2 verir. |
| `data/regions/orman.tres` | `resource_multiplier` | 1,25 | **1,5** | Kasaba'dan az kalmasın (tehlike 2, Hastane ile aynı). 1,25'te metal yuvarlanıp 1'de kalıyordu. |
| `data/buildings/metal_workshop.tres` | `work_per_batch` | 30 | **20** | Metal Atölyesi günde ~6 → ~9 metal. Mühimmat partisi 1 metal istiyor. |
| `data/regions/baslangic.tres` | `resource_multiplier` | 1,0 | 1,0 | 1,5 denendi. `test_dunya` "uzak bölge daha bol" kuralını bozduğu için geri alındı. |
| `data/buildings/wall.tres` | `max_health` | 300 | 300 | 400 denendi. Ekonomi koşularında etkisi görülmedi, geri alındı. |

**Ekonomi kipinde etkisi** (aynı son bot, 2 tohum):

| Veri | Çöküş gecesi | Ulaşılan bölüm | Not |
|---|---|---|---|
| Eski (1,0 / 1,25 / 30) | 4. gece (iki tohum) | 1 | 4. gecede 10 ölüm |
| Yeni | 10. ve 11. gece | 6 ve 7 | 9. geceye kadar toplam 3–7 ölüm |

### Sonuçlar: standart yollar (stok bot tarafından doldurulur)
1.0.0 referansı: varsayılan yol 9. gün, 15 ölüm. Aşama 9-A entegrasyonu: 4 / 0 / 0 ölüm.

| Yol | Tohum | Önce (B3 verisinden önce) | Sonra |
|---|---|---|---|
| Varsayılan | 1 | Yeni Şafak, 9. gün, 0 ölüm | Yeni Şafak, 8. gün, 3 ölüm (3'ü enfekteydi) |
| Varsayılan | 2 | Yeni Şafak, 10. gün, 2 ölüm | Yeni Şafak, 8. gün, 1 ölüm |
| Zorla + teslim | 1 | Kapalı Kapılar, 8. gün, 0 | Kapalı Kapılar, 10. gün, 0 |
| Zorla + teslim | 2 | Kapalı Kapılar, 9. gün, 0 | **Üs düştü** (Denek 0 gecesi, 7–10. gece 21 ölüm) |
| Zorla + teslim | 3–7 | – | 4 koşuda 0 ölüm, 1 koşuda (tohum 4) 7. gecede 4 ölüm |
| Yardım, `final_day=12` | 1 | Yeni Şafak, 12. gün, 1 | Yeni Şafak, 12. gün, 0 |
| Yardım, `final_day=12` | 2 | Yeni Şafak, 12. gün, 0 | Yeni Şafak, 12. gün, 0 |

- Standart yollarda stok dolu olduğu için veri değişikliklerimin etkisi yok. Fark rastlantı ve Denek 0 gecesi.
- **Denek 0 gecesi (7. gece, zorla yolu)** varyansı yüksek. Sağ duvar (1287 can) çoğu koşuda yıkılıyor; bölgesel yükleme açık 11 koşunun 2'sinde askerler duvar dışında Denek 0'a ölüyor, bunlardan birinde üs düşüyor.
  - Bölgesel yüklemeyle ilgisi olmadığını ayrı çalışma ağacında doğruladım. Yükleme kapalı 6 koşuda 0 ölüm, açık 11 koşuda 2 kötü sonuç. Aynı tohumlarla (5–7) iki tarafta da 0 ölüm.
  - Denek 0 bölgede değil dalga yöneticisinin `Enemies` kapsayıcısında doğuyor.

### Sonuçlar: ekonomi kipi (son veri ve son bot, 2 tohum)
- **Kazanılamadı.** Tohum 1 10. gecede (30 zombi), tohum 2 11. gecede (33 zombi, 16 ölüm) çöktü. Hikâye 6. ve 7. bölümde kaldı.
- İlk 9 gece iyi gidiyor (toplam 3–7 ölüm, moral çoğunlukla yüksek), sonra dalga büyümesi ekonomiyi geçiyor.
- Neden zincirleri (iş günlüğü ve günlük özetlerden):
  1. **Metal darboğazı:** duvar yeniden kurma (10 odun + 2 metal), yükseltme, Kışla (10 metal), Karargâh 2 (15 metal) ve mühimmat partisi (1 metal) aynı kaynaktan besleniyor. Metal çoğu gün 0–10 arasında.
  2. **Duvarlar neredeyse her gece bir tarafta yıkılıyor:** seviye 1–2, 300–450 can; geniş duvarlarda (−640/700, KARARLAR 64) tek yandan yüklenme. Gündüz onarım ve yeniden kurma kaynağı yiyor.
  3. **Asker sayısı sınırlı:** nüfus 10–16 iken 5–7 asker; geç gecede 23–33 zombi.
  4. **Nüfus sınırı hikâyeyi yavaşlatıyor:** 2. bölümün ana hedefi "Kasaba'daki üçüncü kişiyi kurtar" Karargâh 1 sınırı (10) doluyken yapılamıyor. Bu kurtarılacaklar hikâye karakteri sayılmadığı için sınırı aşamıyor. Ekonomi kipinde bölüm 3–4 gün gecikti; Karargâh 2 (30 odun + 15 metal) toplanınca açıldı. Standart yollarda Karargâh hemen yükseltildiği için görülmüyor.
- **Mühimmat:** ilk sürümde mühimmat 4. günde bitiyordu. Botun metal yedeği tutmasıyla 7–8. güne kadar 30–75 arasında kaldı.

### Moral, enfeksiyon, hava, nüfus

| Ölçüt | Standart yollar | Ekonomi kipi |
|---|---|---|
| Moral kademesi | Sürenin %99–100'ü yüksek (bot herkesi hemen kurtarıyor, kayıpsız geceler +4) | Çöküşe kadar çoğunlukla yüksek, ilk ölümlerden sonra hızla düşük |
| Enfeksiyon | Zorla yolunda 0–4, varsayılan ve yardım yollarında 6–20; %80–100'ü iyileşiyor | Az (0–2), ilaç çoğu gün 3–19 |
| Enfeksiyondan ölüm | 0–3 | 0 |
| Kötü hava (8–12 günde) | Yağmur 0–5, sis 0–2 gün | Benzer |
| Nüfus | Hep 21–24/24 | 10/10'da takılıyor, 16'ya çıkınca 11–15 |

- Enfeksiyon fark ediliyor ama cezalandırıcı değil; ayar gerekmedi.
- Moral standart yollarda hep yüksek, bu yüzden fark edilmiyor. Bunun nedeni botun gerçekçi olmayan hızı (bütün kurtarmalar 1. gün). Ekonomi kipinde moral kademeleri dalgalanıyor. Moral olaylarını değiştirmedim (cihaz testine bırakıldı).
- Hava sıklığı hedefte (20 + 12 %), değişmedi.

## 3. Bilinen sorun: çıkışta segfault
45 bot koşusunun tamamlanan 32'si `EXIT=0` ile bitti. Diğerlerini ben durdurdum, tamamlanmadan önce takılan ya da çöken koşu olmadı. Çökme ve `SCRIPT ERROR` görülmedi. Koordinatörün Karargâh düzeltmesinden sonra sorun tekrarlamadı. Ekonomi kipinde çıkışta bazen "N resources still in use at exit" uyarısı çıkıyor; bu çökme değil.

## 4. Testler
- `tests/test_denge2.gd`:
  - Birim: uzak içerik uyur, yakın uyanık kalır; önceki işlem kipi (ALWAYS) geri gelir; görünürlük değişmez; kayıt verisi ve kayıt grubu korunur; hikâye noktası ve engel uyutulmaz; kapalı bölgede güncelleme yapılmaz.
  - Gerçek harita: Orman'daki uzak karşılaşma ve zombileri uyur; oyuncu yaklaşınca uyanır; uzak bölgeye ışınlanıp dönünce kaydedilecek düğüm sayısı aynı; oyuncu uzaktayken yerleşim bölgesi ile `Enemies`/`Units` etkin; hikâye noktaları uyanık.
  - Denge aralıkları: enfeksiyon, moral olayları, moral eşikleri, nüfus sınırları, hava olasılıkları.
- `tools/check.sh`: TEMİZ. `tools/test.sh`: TOPLAM TEMİZ (`override.cfg` yokken).

## Cihazda ölçülmesi gerekenler
1. Bench (`scenes/bench/bench.tscn` ana sahne olan debug APK, `adb logcat | grep BENCH`): üç kalite seviyesinde kare süresi. Yazılımsal çizimde YÜKSEK 60 ms çıktığı için ışık ve gölge maliyeti öncelikli.
2. Ekonomiyle gerçek oyun: insan oyuncu 8–10. gecelerde dayanabiliyor mu, metal yetiyor mu, nüfus sınırı 2. bölümü bekletiyor mu?
3. Bölgesel yükleme: Orman/Kasaba karşılaşmalarına yaklaşırken uyanma gecikmesi görünüyor mu (yenileme 0,25 sn'de bir, pay 900 px)?

## Çekirdek değişiklik istekleri
Yok. `region.gd` ve `region_manager.gd` bu görev için izinliydi; değişiklik 42 satır ekleme ve yukarıda anlatıldı.

## Diğer bölümlerin bilmesi gerekenler
- Etkin bölgede `Encounters`, `Pickups`, `Caches` ve `Secrets` çocukları oyuncudan 900 px uzakta işlemsiz kalır (`Region.META_ASLEEP` meta değeri). Bu kapsayıcılara konan ve uzaktayken de çalışması gereken bir şey varsa başka kapsayıcıya konmalı ya da listeden çıkarılmalı (`Region.SLEEP_CONTAINERS`).
- `PerfBench` sonucuna `nodes_processing`, `physics_active_objects` ve `physics_collision_pairs` eklendi.
- Bot: `economy=1` argümanı; günlükte `GUN_OZET`, `İNŞA`, `YÜKSELTME`, `ekonomi:` ve iş satırları.

## Onay bekleyen kararlar
1. Bölgesel yükleme payı 900 px ve uyutulan kapsayıcılar (`Encounters`, `Pickups`, `Caches`, `Secrets`).
2. Veri: Kasaba 1,0 → 1,5, Orman 1,25 → 1,5 toplanabilir çarpanı; Metal Atölyesi parti işi 30 → 20.
3. **Ekonomi kipinde oyun kazanılamıyor** (bot 10–11. gecede çöküyor). Önerilen seçenekler; hepsi başka bölümlerin testlerine ya da onaylı kararlara dokunduğu için uygulamadım:
   - a) Dalga eğrisi: 9. günden sonraki büyüme (`count_per_day`) azaltılsın. `test_denge.gd` 1–12. gün dalga tablosunu sabitliyor (Z), birlikte güncellenmeli.
   - b) Nüfus sınırı: Karargâh 1 sınırı 10 → 12, ya da ana görevin kurtarma hedefi olan kişiler sınırı aşabilsin (KARARLAR 63'ün genişletilmesi). `test_asama9_temel` ve `test_binalar2` 10/16/24 değerlerini sabitliyor.
   - c) İşçi iş önceliği: üretim (PRODUCE) onarımdan sonra gelsin ama CLEAR ve araştırmadan önce (`unit_stats.tres` `job_priority`). Davranış kararı (J).
   - d) Başlangıç metali (`Balance`, çekirdek) 0 → 10.
4. Denek 0 gecesinde (zorla yolu, 7. gece) 11 koşunun 2'sinde ağır kayıp ve bir koşuda üsün düşmesi. Denek 0 dengesi ya da askerlerin duvar yıkılınca geri çekilmesi gözden geçirilmeli.
5. Moral standart yollarda hep yüksek. Moral olay değerleri değiştirilmedi; cihaz testinden sonra bakılması önerilir.
