# V1. Varlık: Karakterler: Rapor

Dal: `bolum/varlik-karakter`. Durum: tamam. `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (`test_varlik_karakter.gd` dahil). **Cihazda denenmedi.**

## Ne yapıldı
Oyuncu, 4 birlik rolü ve 5 zombi türü için kare dosyaları Pixelbolt ile üretildi. S raporundaki sözleşmeye uyar: `assets/<kat>/<id>/<id>_frames.tres` (`SpriteFrames`), her animasyon ayrı tek şerit PNG (`<id>_<anim>.png`), aynı klasörde.

| Varlık | Kare dosyası | Kare | Gövde (yük. × gen.) | Animasyonlar (kare@FPS, * = döngüsüz) |
|---|---|---|---|---|
| Oyuncu | `characters/player/player_frames.tres` | 48x48 | 32 × 15 | idle 4@5, walk 6@10, run 6@14, interact* 4@8, injured* 2@6, death* 6@10 |
| İşçi | `units/worker/worker_frames.tres` | 48x48 | 30 × 13 | idle 4@5, walk 6@10, work 6@8, attack* 6@12, defend 3@6, injured* 2@6, death* 6@10 |
| Asker | `units/soldier/soldier_frames.tres` | 48x48 | 32 × 12 | aynı liste |
| Doktor | `units/doctor/doctor_frames.tres` | 48x48 | 30 × 10 | aynı liste |
| Mühendis | `units/engineer/engineer_frames.tres` | 48x48 | 30 × 16 | aynı liste |
| Walker | `zombies/walker/walker_frames.tres` | 48x48 | 30 × 12 | idle 4@5, walk 6@6, attack* 6@10, hit* 2@10, death* 6@10 |
| Runner | `zombies/runner/runner_frames.tres` | 48x48 | 28 × 15 | idle 4@6, walk 6@8, run 6@14, attack* 6@14, hit* 2@12, death* 6@12 |
| Brute | `zombies/brute/brute_frames.tres` | 64x64 | 44 × 21 | idle 4@4, walk 6@6, run 6@10, attack* 8@10, hit* 2@8, death* 8@8 |
| Spitter | `zombies/spitter/spitter_frames.tres` | 48x48 | 29 × 13 | idle 4@5, walk 6@7, attack* 6@10, hit* 2@10, death* 6@10 |
| Denek 0 | `zombies/denek0/denek0_frames.tres` | 64x64 | 45 × 18 | idle 4@5, walk 6@7, run 6@12, attack* 8@10, hit* 2@10, death* 8@8 |

Gövde ölçüsü `idle` ilk karesinden (en dış piksel; şapka ve kask dahil).

### Görünüşler
- **Oyuncu:** koyu ceket, ekrandaki en doygun turuncu atkı ve uçuşan atkı ucu, sırt çantası, koyu saç.
- **İşçi:** kahverengi giysi, lamba sarısı baret, balta. Work: balta sallama. Attack: baltayla vuruş.
- **Asker:** mavi-gri üniforma, metal kask, tüfek. Work: tüfek bakımı. Attack: nişan, 4. karede atış ve geri tepme. Defend: çömelip nişan alma.
- **Doktor:** kirli beyaz önlük, göğüste kırmızı haç, elde kahverengi çanta. Work: diz çöküp tedavi. Attack: elle itme.
- **Mühendis:** turuncu tulum (oyuncunun atkısından daha soluk), alında lamba sarısı gözlük, sırtta alet çantası, İngiliz anahtarı. Work: eğilip anahtarı çevirme.
- **Zombiler:** soğuk, soluk gri-yeşil ten, kırmızı yaralar, kırmızı göz noktası. Giysiler yalnızca taş ve toprak tonlarında, sıcak parlak kumaş yok.
  - **Walker:** kambur, kollar önde sarkık. Attack: iki kolla çökme.
  - **Runner:** ince, çıplak gövde, belirgin öne eğik, kaburga izleri. Attack: sıçrayıp pençe.
  - **Spitter:** boynunda şişkin yeşil-sarı kese (moss tonları, lamba sarısı değil). Attack: kese şişer, baş geri gider, 4. karede tükürür ve kese küçülür.
  - **Brute:** iri, kalın kollar, sırtta kemik/kabuk plakalar. Attack: çift yumruk indirme, vuruş 5. kare.
  - **Denek 0:** uzun ve dik. Soluk mavimsi ten, parlak kırmızı gözler. Dev mutant pençe kol ve dirsekte metal kelepçe. Sırtta açık omurga, açık doku, boyunda boru.
- **Vuruş kareleri (Art Bible 5):** Walker, Runner ve Spitter 4. kare; Brute 5. kare; Denek 0 5. kare (aşağıda karar 4); asker 4. kare.

### Kaynaklar ve yeniden üretim (GDD 20.4)
- **Kaynaklar:** `art/pixelbolt/<kat>/<id>.json`, Pixelbolt `pixelforge-poses` biçiminde.
  - Bu JSON'ları üreten tek doğruluk kaynağı `tools/art/karakter_kaynak.mjs`.
  - Ortak insan iskeleti Pixelbolt `hero` pozundan büyütüldü: uyluk ve baldır 6, gövde 6-7, kafa 9-10 satır.
  - Rol ve türler aynı iskeleti parametreyle değiştirir: duruş açıları, kemik uzunluk ve genişlikleri, kafa ızgarası, eldeki alet, renk rampaları.
- **Animasyon kaynağı:** idle, walk, run ve injured/hit Pixelbolt motion şablonlarından gelir. Zombi idle sallanması, work, attack, defend, interact ve death elle yazılmış pozlardır.
- **Tek komut:** `tools/art/build_karakter.sh [id ...]` (boşsa hepsi; 10 karakter yaklaşık 15 sn). Adımlar:
  1. `karakter_kaynak.mjs` kaynak JSON'ları yazar.
  2. `pixelbolt compile` ve `render` kareleri üretir.
  3. `tools/art/karakter_paketle.mjs` şeritleri, `.tres` dosyasını ve önizlemeleri yazar. Bağımlılığı yok, kendi PNG kodlayıcısını kullanır.
- **Sürüm:** Pixelbolt sürümü `0.26.0`'a sabitlendi, böylece çıktı belirlenimci. `PIXELBOLT=pixelbolt@latest tools/art/build_karakter.sh` ile değiştirilebilir.
- **Paketleyici her karede:**
  - Alfayı 0/255 yapar.
  - Kareyi en alttaki dolu satır son satır olacak biçimde kırpar (ayak hizası). Kaynak tuvali altta 12 satır boşlukludur, yere yatan pozlar kırpılmaz.
  - Kare sayısını Art Bible 5 ile karşılaştırır, farklıysa durur.
- **Kayıt:** `docs/pixelbolt/URETIM-KAYDI.md` → "V1: Karakterler".

### Önizlemeler
- `art/onizleme/<kat>/<id>.png`: 8x büyütme, koyu gri zemin, her satır bir animasyon (Art Bible 5'teki sırayla).
- `art/onizleme/<kat>/<id>_<anim>.gif`: 8x animasyon. Döngüsüz animasyonların sonunda son kare kısa süre bekler.
- `art/onizleme/oyun_ici_gunduz.png`, `oyun_ici_gece.png`: oyun içi görüntüler (aşağıda).
- `art/.gdignore` eklendi: `art/` altındaki kaynak ve önizlemeler Godot projesine aktarılmaz, APK'ya girmez.

## Nasıl test edildi
- **`tests/test_varlik_karakter.gd` (TEMİZ).** Her karakter için şunları denetler:
  - Beklenen `.tres` yükleniyor ve `SpriteFrames`.
  - Animasyon listesi tam.
  - Kare sayısı, FPS ve döngü Art Bible 5 ile aynı.
  - Her kare `AtlasTexture`, boyutu 48x48 ya da 64x64, şerit yolu doğru.
  - Şerit tek satır, doku en çok 1024 px. Animasyon sayısı en çok 8, animasyon başına kare en çok 8 (Art Bible 9).
  - Her karenin son satırında dolu piksel var (ayak/taban).
  - Yarı saydam piksel yok.
- `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ.
- **Oyun içi:** `bolum/gorsel` yerel ve gönderilmeyen bir dalda bu dalla birleştirildi. `test_map` Xvfb altında açılıp gündüz ve gece ekran görüntüsü alındı. Yerel dal sonra silindi.
  - S'nin `VisualComponent`'i haritadaki oyuncu ve hayatta kalanlarda bu kareleri sorunsuz yüklüyor; ayak hizası zemine oturuyor.
  - Görüntü için oyuncunun yanına dört birlik ve beş zombi türü ayrıca konuldu.
  - **Gündüz:** oyuncunun turuncu atkısı, işçinin sarı bareti, askerin kask ve tüfeği, doktorun beyaz önlüğü ve mühendisin turuncu tulumu bir bakışta ayrılıyor. Zombiler gri-yeşil tenle insanlardan net ayrışıyor.
  - **Gece** (`#5f73b5`): siluetler okunuyor. Kamp ateşi yanındakiler sıcak. Denek 0'ın soluk teni ve kırmızı gözleri gecede de belirgin.
  - **Zayıf nokta:** işçi ve asker ışıktan uzakta gece koyulaşıyor; yine de baret ve kask siluetiyle seçiliyor.

## Sapmalar
1. **Ayak hizası kırpmayla yapılıyor.** Paketleyici her kareyi en alttaki dolu satır son satır olacak biçimde hizalar. Bu yüzden:
   - Pixelbolt yürüme ve koşu şablonlarındaki 1-2 px gövde zıplaması (bob) ve koşudaki havada kalma karesi görünmez; ayak hep zeminde.
   - Gerekçe: sözleşme "karenin son satırı ayak" diyor ve test her karede bunu istiyor.
2. **Spitter gövdesi 29 px** (tablo 30). Kambur duruş ve kese yüzünden 1 px kısa kaldı; siluet etkilenmiyor.
3. **Ortak iskelet, Pixelbolt `hero` pozunun büyütülmüş bir eşi olarak** kaynakta yeniden yazıldı. `hero-sword` kullanılmadı: eldeki aletler aynı yöntemle (önkola bağlı ızgara) eklendi.
4. **Renkler serbest seçildi** (KARARLAR 43). 48 renklik palete eşleme yapılmadı, Art Bible renk kimlikleri korundu.

## Onay bekleyen kararlar
1. **Denek 0 animasyon tablosu:** Art Bible'da satırı yok. Şunlar seçildi:
   - idle 4@5, walk 6@7, run 6@12, attack 8@10, hit 2@10, death 8@8 (Brute'a yakın ritim, daha hızlı koşu).
   - Vuruş karesi 5. kare (Brute gibi).
   - Kükreme de S'nin eşlemesine göre attack'ı oynatır; attack'ın ilk 3 karesi başı geriye atan bir kükreme duruşu.
2. **Denek 0 boyu 45 px**, 64x64 kare (Art Bible "Special Infected 36-48").
3. **Birlik `attack` her rolde var:**
   - İşçi baltayla vurur.
   - Mühendis anahtarla vurur.
   - Doktor eliyle iter; çanta öbür elde kalır.
   - Asker ateş eder.
4. **Asker `work`:** tüfek bakımı/doldurma. Askerin iş durumu yoksa hiç oynamaz.
5. **Oyuncu `interact`:** öne uzanıp elle dokunma (kapı, sandık, toplama).
6. **Ölüm:** bütün karakterler öne, yüzüstü düşer (baş sağda, sola bakışta `flip_h` ile aynalanır). Ceset son karede yatar.
7. **Pixelbolt sürümü 0.26.0'a sabit** (belirlenimci yeniden üretim için). Görev tanımındaki `@latest` ortam değişkeniyle seçilebilir.

## Çekirdek değişiklik istekleri
Yok. Oyun koduna dokunulmadı.

## Diğer bölümlerin bilmesi gerekenler
- **S (görsel):** dosya yolları ve animasyon adları S raporundaki tabloyla birebir aynı.
  - `offset` boş bırakılabilir: karelerde ayak son satırda, gövde yatayda ortada (x ≈ 23-24, 64'lükte ≈ 31-32).
  - Birlik kare dosyalarının `idle` animasyonu hayatta kalanlar için de kullanılabilir.
- **Godot içe aktarma:** PNG'ler varsayılan ayarlarla aktarıldı ve `.import` dosyaları dala eklendi: Lossless, mipmap kapalı, Fix Alpha Border açık (Art Bible 6). Proje filtresi zaten Nearest.
- **V2 ve V3:** `tools/art/karakter_paketle.mjs` içindeki `readPng`/`writePng` ve `.tres` yazımı bağımsız, isterlerse örnek alınabilir. Kendi klasörlerine kopyalamaları gerekir.
- **Atlas:** Art Bible 9'daki kategori atlası (tek doku) henüz yapılmadı, her animasyon ayrı şerit. En büyük doku 512x64 (Brute ve Denek 0'da 8 karelik attack ve death). Toplam doku belleği yaklaşık 3,3 MB (RGBA8; 48 MB bütçesinin içinde).
