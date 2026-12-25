# Son Sınır: Art Bible

Kaynak: GDD 13 (Grafik), 17.5-17.6 (Android, performans), 20.4 (Grafik üretim kuralları). Bu belge GDD 13.5'te sayılan standartları somut değerlere bağlar. Üretilen her varlık buna uymalıdır. Palet dosyaları: `assets/palette/`. Üretim tarifleri: `docs/pixelbolt/`.

Durum: **v1**. "Karar, onay bekliyor" işaretli maddeler koordinatör onayına bağlıdır.

## Sürüm 1.1.0 ölçek güncellemesi (önceliklidir)

Sürüm 1.1.0'da bütün dünya çizimleri 1,5 kat büyütüldü ve karakterler tıknaz orana geçti. Aşağıdaki bölümlerde geçen eski ölçüler bu tabloyla çelişirse bu tablo geçerlidir.

| Konu | Eski | Yeni |
|---|---|---|
| Oyuncu, birlik, Walker, Runner, Spitter karesi | 48x48 | 72x72 |
| Brute ve Denek 0 karesi | 64x64 | 96x96 |
| Bina kareleri | tablo 7 | her ölçü × 1,5 (ör. duvar 24x72, karargâh 144x108) |
| Bina genişliği kuralı | 16'nın katı | 8'in katı |
| Toplanabilir | 16x16 | 24x24 |
| Sandık, engel, araç | bölüm 7 | her ölçü × 1,5 |
| Efektler | 16x16, 16x24, 48x48 | 24x24, 24x36, 72x72 |
| Parallax katmanları | 512x160, 512x144, 512x128 | 768x240, 768x216, 768x192 |
| Zemin karoları, UI ikonları | 16x16 | değişmedi |

- **Kontur:** karakter ve birliklerde siyah (ink) kontur yok. Kontur, parçanın kendi malzemesinin koyu tonudur (ten, kumaş, saç, metal ayrı ayrı). Zombilerde kontur tenin ve kumaşın koyu tonudur. Toplanabilirlerde 1 px ink kontur sürüyor.
- **Oran:** insanlar tıknaz: baş yaklaşık 16 px, gövde geniş, bacak kısa. Kafalar, eller, botlar ve aletler elle çizilmiş ızgaradır; kol ve bacaklar kemik parçasıdır.
- **Doku:** binalarda tahta, taş, sac, pencere ve çatı dokuları gerçek pikselde üretilir; yüzey büyürken doku büyümez, incelir.
- **Yerleşim:** inşa noktaları 8 px arayla dizilidir, araç ve bölge tabelası için ayrı boşluk vardır; duvarlar −806 ve 866'dadır.
- **Kod tarafı:** oyun mantığındaki çarpışma ölçüleri değişmedi (oyuncu 16x32); yalnızca çizimler büyüdü. İnşaat ilerleme çubuğu binanın çiziminin üstüne kendisi yerleşir.

## 0. Ruh ve yaklaşım (referanslar)
GDD 13.1 gereği iki referans oyun yalnızca **ruh** olarak alınır. Varlıkları kopyalanmaz, birebir taklit edilmez.
- *Kingdom Two Crowns'tan*: yatay, tek şeritli okunaklı dünya; sade siluetler; az ama net etkileşim işaretleri.
- *Until We Die'dan*: daha yoğun detay, karanlık ve tehditkâr ton, gece baskısı.
- Son Sınır'ın kendi kimliği: soğuk gri-yeşil zombiler, sıcak turuncu ışıkla tutunan insan yerleşimi, "karanlığa karşı küçük ateş" duygusu. Palet, oranlar ve silüetler bu belgeye göre özgündür.

## 1. Pixel ölçeği ve çözünürlük
| Konu | Değer |
|---|---|
| Sanal çözünürlük | 640x360 (16:9), `project.godot` ile uyumlu |
| Piksel oranı | 1 sanat pikseli = 1 sanal piksel (kare piksel) |
| Ekrana ölçek | Yalnızca **tam sayı** (`stretch/scale_mode="integer"`); 1280x720 = 2x |
| Doku filtresi | Nearest (`default_texture_filter=0`), mipmap kapalı |
| Yasak | Sprite'ı döndürmek, kesirli ölçeklemek, yarım piksel konum. Konum tam sayıya yuvarlanır (kod önerisi, bkz. rapor). |
| Karışık piksel yoğunluğu | Yasak: tüm varlıklar aynı yoğunlukta çizilir (büyütülmüş düşük çözünürlük sprite yok). |
| Alfa | Yalnızca 0 veya 255. Yarı saydam piksel ve anti-aliasing yok. Yarı saydamlık gerekirse kodda `modulate.a` ile. |

## 2. Karakter boyutları
Ölçü: ayak tabanından kafa tepesine **gövde yüksekliği** (silah/şapka tüyü hariç). Kare = animasyon hücresi.

| Varlık | Gövde yük. | Gövde gen. | Kare (px) | Not |
|---|---|---|---|---|
| Oyuncu | **32** | 14-18 | 48x48 | Koddaki 16x32 yer tutucu ile aynı yükseklik; kod değişmez. |
| İşçi | 30 | 14-16 | 48x48 | Oyuncudan 2 px kısa. |
| Asker | 32 | 16-18 | 48x48 | Silah yana uzar, bu yüzden 48 genişlik. |
| Doktor | 30 | 14-16 | 48x48 | |
| Mühendis | 30 | 16-18 | 48x48 | Sırt aleti geniş. |
| Walker | 30 | 14-16 | 48x48 | Kambur, eğik duruş; dik olsa ~32. |
| Runner | 28 | 14-18 | 48x48 | Öne eğik, ince, uzun adımlı. |
| Brute (ileride) | 44 | 28-34 | 64x64 | Oyuncunun 1,4 katı. |
| Spitter (ileride) | 30 | 14-16 | 48x48 | Boynu şişkin siluet. |
| Special Infected | 36-48 | serbest | 64x64 | Her biri için ayrı karar. |

Gerekçe: 360 px yüksekliğin %9'u oyuncu. Parmakla örtülen mobil ekranda okunur kalır, aynı anda ekranda çok sayıda zombi gösterilebilir. Çarpışma kutusu 16x32 kalır; sprite çarpışma kutusundan geniş olabilir (kol, silah).

Silüet kuralı: içi siyaha boyansa bile karakter rolünden tanınmalı (oyuncu: atkı, asker: kask + uzun silah, işçi: alet, doktor: çanta, Walker: sarkık kollar, Runner: öne eğik, Brute: devasa).

## 3. Renk paleti
Ana palet **48 renk**: `assets/palette/palette.gpl` (GIMP/Aseprite/Krita), `palette.hex`, `palette.png` (48x1, Godot'ta doğrudan okunabilir), liste `palette.md`. Her varlık yalnızca bu renkleri kullanır.

### 3.1 Rampalar (koyu → açık)
Her malzeme 3-5 tonluk rampa kullanır; gölgeler soğuğa/mora, ışıklar sıcağa kayar.
| Rampa | Renkler | Kullanım |
|---|---|---|
| Mürekkep/nötr | ink `#0d0b14`, night_shadow `#1a1626`, dusk_shadow `#2b2438`, stone_dark `#433a52`, stone_mid `#6a5f72`, stone_light `#9a8f95`, bone `#cfc4b8`, paper `#f2ead8` | Kontur, taş, beton, UI |
| Toprak/ahşap | `#2a1f1a #4a3526 #6e4e34 #9a7448 #c9a46a` | Zemin, ahşap bina, odun |
| Bitki | `#1e2b22 #2f4a33 #4f7a44 #86a85a #b9cf7a` | Ağaç, çalı, çimen |
| Zombi eti | `#2c3a36 #4a5a52 #6f8574 #9db0a0` + yara `#7a1f2b #b8323c` | Yalnızca zombiler |
| İnsan teni | `#6b4430 #a56b48 #d49a6e #f0c9a0` | Yalnızca insanlar |
| Kumaş | mavi `#2f4f7a #4f86b8`, turuncu `#c4622d #e8923a` | Giysi, sancak |
| Metal | `#3b4650 #7f93a0` | Silah, kask, kule |
| Işık | lamp `#f5c542`, lamp_light `#ffe9a0`, fire `#e8742a` | Ateş, lamba, etkileşim vurgusu |
| Gökyüzü | gündüz `#6fa8c8 #a9d0dc`; akşam `#d9744a #8a4a6a`; gece `#0f1530 #1b2550 #2e3f7a`; ay `#c8d8f0` | Arka plan |
| Durum | iyi `#6fbf73`, uyarı `#e8b84a`, kötü `#d6453d` | UI çubukları |

### 3.2 Gündüz ve gece tonları
Tek sanat seti kullanılır; gün/gece farkı **renk filtresiyle** verilir (öneri: `CanvasModulate`), ayrı gece sprite'ı çizilmez. (karar, onay bekliyor)
| Evre | Modulate | Gökyüzü | Hava |
|---|---|---|---|
| Gün | `#ffffff` | gündüz mavileri | Sıcak, net, uzak katmanlar açık mavi |
| Akşam | `#ffc9a0` | turuncu → mor | Uzun gölgeler |
| Gece | `#5f73b5` | gece mavileri + ay | Soğuk, doygunluk düşük, tehdit baskın |
| Şafak | `#c8d2e8` | gece mavisi → turuncu | Kısa, yatışma hissi |

Işık kaynakları (lamba, ateş, pencere, kule feneri) modulate'ten etkilenmeyen (unshaded) katmanda çizilir; gece yerleşim "sıcak ada" olarak görünür. Gece zombi gözü: 1-2 px wound_red/lamp noktası.

### 3.3 Ayrım kuralları
- **Zombi**: soğuk, doygunluğu düşük gri-yeşil + kırmızı yara. Sıcak turuncu/mavi kumaş taşımaz.
- **İnsan**: sıcak ten + doygun kumaş. Oyuncu: turuncu atkı/ceket (ekrandaki en doygun turuncu). Asker: mavi + metal kask. İşçi: toprak tonu + lamp sarısı baret. Doktor: paper beyaz + kırmızı haç. Mühendis: turuncu + lamp gözlük.
- **Bina**: sıcak toprak/ahşap + stone nötrleri; yeşil kullanılmaz (zombiyle karışmasın). Pencere/kapıda lamp ışığı (gece yanar).
- **Etkileşim**: etkileşilebilir nesneler lamp (`#f5c542`) 1 px vurgu veya simge ile. Başka hiçbir şey lamp sarısı titremez.
- **Tehlike**: wound_red/ui_bad yalnızca hasar ve düşman için.
- **Kontrast**: karakterin ana tonu arka planın ana tonundan en az 2 rampa basamağı açık veya koyu.

### 3.4 İstisna
Yeni renk gerekirse önce palete eklenir (bu belge ve `assets/palette/` güncellenir). Pixelbolt çıktısı palet dışı renk üretirse palete eşlenir.

## 4. Kontur, ışık, gölgelendirme
- **Kontur**: Karakter, zombi, birlik ve toplanabilirlerde 1 px dış kontur; saf siyah yerine kendi rampasının en koyusu (varsayılan ink). Bina ve çevrede dış kontur yok; ayrım iç koyu çizgi ve değer farkıyla. UI'da 1 px ink.
- **Işık yönü**: Gündüz sol-üst (sağ ve alt yüzler gölge). Gece ana ışık yerel kaynaklardır (ateş/lamba); ay, kenarlarda sağ-üstten soğuk 1 px parıltı verir.
- **Gölgelendirme**: Malzeme başına 3 ton (gölge, ana, vurgu), hue-shift'li. Dithering yalnızca gökyüzü degradesi ve uzak sis için (2x2 düzenli); karakterde yok. En açık vurgu yüzeyin ≤%10'u.
- **Yer gölgesi**: Sprite'a çizilmez; ayağın altına oyunda ortak elips gölge konur (yer tutucu: yarı saydam ink, final: 16x4). Kareler şeffaf kalır.
- **Hasar**: Binalarda 3 aşama (%100 / %66 / %33) çatlak ve kopan parçalar.

## 5. Animasyonlar (kare sayısı ve FPS)
Hepsi sağa bakar; sola bakış `flip_h`. FPS = Godot `SpriteFrames` hızı.

**Oyuncu** (48x48)
| Anim | Kare | FPS | Tür |
|---|---|---|---|
| idle | 4 | 5 | döngü |
| walk | 6 | 10 | döngü |
| run | 6 | 14 | döngü |
| interact | 4 | 8 | tek |
| injured | 2 | 6 | tek |
| death | 6 | 10 | tek, son kare kalır |

**Zombiler** (Walker/Runner/Spitter 48x48, Brute 64x64; kare @FPS)
| Anim | Walker | Runner | Brute | Spitter | Tür |
|---|---|---|---|---|---|
| idle | 4 @5 | 4 @6 | 4 @4 | 4 @5 | döngü |
| walk | 6 @6 | 6 @8 | 6 @6 | 6 @7 | döngü |
| run | yok | 6 @14 | 6 @10 | yok | döngü |
| attack | 6 @10 | 6 @14 | 8 @10 | 6 @10 (tükürme) | tek |
| hit | 2 @10 | 2 @12 | 2 @8 | 2 @10 | tek |
| death | 6 @10 | 6 @12 | 8 @8 | 6 @10 | tek, son kare kalır |

Vuruş karesi (hasarın uygulandığı kare): Walker/Runner/Spitter 4. kare, Brute 5. kare. Hız farkı `speed_scale` yerine ayrı animasyonla verilir.

**Birlikler** (48x48; roller aynı iskelet, farklı ekipman)
| Anim | Kare | FPS | Tür |
|---|---|---|---|
| idle | 4 | 5 | döngü |
| walk | 6 | 10 | döngü |
| work | 6 | 8 | döngü (işçi: balta/çekiç; doktor: tedavi; mühendis: tamir) |
| attack | 6 | 12 | tek, vuruş karesi 4. (asker) |
| defend | 3 | 6 | döngü |
| injured | 2 | 6 | tek |
| death | 6 | 10 | tek, son kare kalır |

**Diğer**: bina inşası 4 aşama (iskele, %33, %66, bitmiş) + tamamlanma parıltısı 4 kare @10; yıkım 6 kare @12; pickup süzülmesi 2 kare @3; ateş/lamba 4 kare @6 döngü.

## 6. Sprite sheet düzeni
- **Tek şerit**: Her animasyon ayrı PNG; kareler soldan sağa **tek satırda**, boşluksuz, sabit kare boyutunda. Genişlik = kare × kare sayısı (oyuncu walk: 6×48 = 288x48).
- **Pivot / ayak**: Ayakların en alt dolu piksel satırı karenin **son satırı** (y = 47); gövde merkezi yatayda karenin ortası (x = 24). Godot: `centered = true`, `offset = Vector2(0, -kare_yüksekliği / 2)`; düğüm konumu ayak noktası (zemin y = 0). Çarpışma kutusu 16x32, `position.y = -16`.
- **Kenar boşluğu**: kol/silah uçları kare kenarına en az 2 px yaklaşmaz.
- **Adlandırma**: `assets/<kategori>/<ad>_<animasyon>.png`; küçük harf, ASCII, alt çizgi. Kategoriler: `characters` (oyuncu), `units`, `zombies`, `buildings`, `environment`, `effects`, `ui`.
  - `assets/characters/player_walk.png`, `assets/zombies/walker_attack.png`, `assets/units/soldier_defend.png`
  - Bina/nesne (tek görsel): `<ad>.png`; aşamalı: `<ad>_stage1..3.png`, `<ad>_built.png`, `<ad>_ruin.png` (örn. `assets/buildings/barracks_built.png`, `assets/environment/tree_a.png`)
  - Varyant: `<ad>_<varyant>_<animasyon>.png` (örn. `walker_b_walk.png`); varyant yalnızca palet kayması ve aksesuar farkı, iskelet aynı.
- **Kayıt**: kare sayısı/FPS/durum her varlık için `docs/pixelbolt/URETIM-KAYDI.md` tablosunda tutulur.
- **Godot içe aktarma**: Filter Nearest, Mipmaps kapalı, Compress Lossless, Fix Alpha Border açık.

## 7. Zemin, bina ve çevre ölçekleri
- **Izgara**: temel birim 16 px; zemin karoları 16x16.
- **Zemin**: üst yüzey y = 0. Görünen bant: 16 px üst şerit (çim/toprak çizgisi) + 3 sıra toprak karosu, aşağıda koyulaşan dolgu. Kamera önerisi: y = 0 çizgisi ekran yüksekliğinin ~%75'inde (y≈270), üstte ~270 px gökyüzü/yapı alanı. (karar, onay bekliyor)
- **Karolar**: `ground_top_a/b/c` (3 varyant), `ground_fill`, `ground_edge_l/r`; yatay kesintisiz döşenir.
- **Bina boyutları** (genişlik x yükseklik px; taban y = 0, genişlik 16'nın katı):
| Bina | Boyut | Not |
|---|---|---|
| Ana Karargâh | 128x96 | Merkez, en büyük yapı |
| Kışla | 96x72 | |
| Depo, atölyeler | 64x56 - 80x64 | |
| Hastane | 96x72 | |
| Gözetleme Kulesi | 32x112 | En yüksek yapı |
| Savunma Duvarı | 16x48 parça | Brute kırar |
| Jeneratör | 48x40 | |
| İnşa noktası işareti | 32x24 | Zemin çerçevesi + lamp vurgusu |
- Kapı yüksekliği 36 px (karakter 32 + boşluk).
- **Çevre**: ağaç 48-96 px (3 varyant); kaya/enkaz 16-32; terk edilmiş araç 64x28; çit/barikat 16x24; lamba direği 16x56; kaynak yığını 16x16.
- **Toplanabilir**: 16x16, 1 px kontur, 2 kare süzülme.
- **Oran**: insan = 1 birim (32 px); kapı 1,15; tek katlı yapı 2-3; kule 3,5; Brute 1,4.

## 8. Parallax katmanları
| # | Katman | Hız | İçerik | Doku |
|---|---|---|---|---|
| 0 | Gökyüzü | 0,0 (sabit) | Degrade, yıldız/ay/bulut | 640x360 |
| 1 | Uzak siluet | 0,10 | Sönük şehir/dağ, sis | 512x160, tekrar |
| 2 | Orta-uzak | 0,30 | Harabe, elektrik hattı, ölü orman | 512x144, tekrar |
| 3 | Orta | 0,60 | Ağaç sırası, yıkık duvar | 512x128, tekrar |
| 4 | Oyun alanı | 1,00 | Zemin, bina, karakter | Karo/sprite |
| 5 | Ön plan (isteğe bağlı) | 1,30 | Seyrek ot/çalı, ekranın ≤%10'u | Tekil sprite |
- Uzak katmanlar daha açık, düşük kontrastlı ve gökyüzüne yakın tonda (atmosferik perspektif); yakın katmanlar daha koyu ve kontrastlı. Hiçbir arka katman karakterden daha keskin/detaylı olmaz.
- Harita ±2000 px: katmanlar 512 px'de yatay tekrar eder, dikiş görünmez tasarlanır.

### Başlangıç bölgesinin ortamı (KARARLAR 118, onaylı yön)
Güz ormanının kenarında açıklık. Tek renk ailesi: sıcak toprak, pas, kehribar; taş ve sac da griye değil bu aileye yakındır (`tools/art/renk_ailesi.py`). Uzak katman pusa gömülür, yakın katman koyulaşır; en koyu ton yalnız ön plandadır. Gece soğuk mavi, sıcaklık yalnız pencere, ateş ve fenerdedir. Bütün çizimler 1x'tir. Ağaç ve direk binaların arkasında, çalı ve hurda önünde durur. Dal ya da yaprak karenin kenarında kesilmez (üretici denetler). Seçili kaynak 1 px sıcak kontur alır. Komşu bölgeye geçişi sık çalılık kapatır; katman kenarı saydamlaşmaz, noktalanarak biter (bulut yumuşak söner). Gece karakter ortamdan az kararır; pencere, ateş ve fener yere basamaklı kehribar ışık düşürür. Ön plan bel hizasını geçmez, 600-900 px arayla yükselir. Yön ve hedef işaretleri pas/kehribardır; parlak lamba sarısı üçgen kullanılmaz.

### Bölge ortamı: her bölge için kural (KARARLAR 119)
**Durum:** dokuz bölgenin hepsi bu kuralla çizildi (KARARLAR 118: onaylandı, bütün bölgeler). Yürüyüş sırası: yer altı, hastane, orman, başlangıç, kasaba, askeri, sanayi, şehir, sığınak.

**Tek dünya.** Aynı sonbahar, aynı gökyüzü, aynı ışık. Bölgeyi değiştiren şey ağaç, yapı ve kaynak nesnesinin türüdür; renk yalnız hafifçe kayar. Oyuncu yürürken başka bir oyuna girmiş gibi olmaz.

**Dosyalar** (yeni bölge ortak dosyaya dokunmaz; `<b>` bölgenin sahne adıdır):
1. `tools/art/ortam/<b>.py`: çizimler. `from ortam_cizim import ...`; sonunda `calistir('<b>', URET)`. Başka bölgenin çizimi `from baslangic import sus_cali` gibi alınabilir; yapı ve araç parçaları (sac, silindir, duvar, tel örgü, tekerlek, varil, kum torbası, zemin kaplaması) `yapi_cizim.py`'dedir. Çalıştır: `python3 tools/art/ortam/<b>.py [ad ...]`. Aynı kod aynı baytları verir (tohumlu).
2. `assets/environment/<b>/ortam/*.png`: betiğin çıktısı. Bulut ve ışık lekesi `assets/environment/ortak/ortam/`dadır, yeniden çizilmez.
3. `data/ambience/<b>/ortam.tres` (`RegionAmbience`) ve `data/ambience/<b>/kaynak/*.tres` (`HarvestSource`). `baslangic` klasörünü örnek al.
4. `scenes/world/regions/<b>.tscn`: `Background.ambience`; odun, metal ve yiyecek toplama noktalarına `source`. İlaç, mermi ve yakıt sandık/dolap olarak kalabilir ya da `source` alır. Nokta en çok 120 px oynar; kimlik, miktar ve kullanım değişmez.
   Karşılaşma noktasının ödülü de yerde yığın durmaz: `border_sources`'taki aynı türün nesnesini giyer (`EncounterPoint`); bölgenin öne çıkan bütün türlerini oraya yaz.
5. `tests/test_ortam_bolge.gd` yeni bölgeyi kendiliğinden denetler (değiştirilmez): `ptest.sh <ağaç> ortam_bolge`.

**Katmanlar** (uzaktan yakına bu sırayla; hepsi 1024 px geniş, yatayda dikişsiz, 1x, alfa 0/255):
| Katman | Boy (px) | Hız | `bottom` | `haze` | İçerik |
|---|---|---|---|---|---|
| bulut, bulut_alcak (ortak) | 110, 70 | 0,04 ve 0,09 | -150, -106 | 0,35 ve 0,50 | aynen kullan |
| uzak | 170 | 0,10 | 4 | 0,74 | yalnız siluet, iki ton |
| orta uzak | 170 | 0,28 | 4 | 0,58 | siluet ve iki üç ayrıntı |
| orta | 230 | 0,55 | 14 | 0,46 | bölgenin karakteri |
| yakın | 250 | 0,82 | 6 | 0,30 | seyrek, aralıklı; arkasındaki görünsün |
| zemin | 120 | 1 | `ground_rise` 3 | yok | çiğnenmiş yol, altı koyulaşır |
| zemin_ot | 16 | 1 | `ground_front_bottom` 5 | yok | ayak önünde seyrek ot, moloz |
| ön plan (`front`) | 128 | 1,25 | 80 | yok | `golge` tonları; bel hizasını geçmez, 600-900 px arayla yükselir |

Arka katman en çok yedidir, doku en çok 1024 px'tir. Kamera yüksekliği her bölgede `-114` (varsayılan; yazma). Oyun düzleminin arkasında kalan yerde kontrast karakterden az olur.

**Renk.** `ortam_cizim.AILE` bütün dünyanın ailesidir. Bölge bu aileden ağırlık seçer ve en çok iki kısa dizi (4-6 ton) ekler; ekledikleri de aileye yakın doygunlukta kalır. Mor gölge, saf gri ve saf siyah yoktur. Gökyüzü saatleri ortaktır (`data/ambience/ortak/saatler.tres`); bölge onu yalnız `sky_tint`, `haze_tint`, `light_tint` ile iter: her kanal 0,80-1,15 arası, önerilen fark en çok 0,08 (0,14 yeşil/mavi denemesi gözle hemen fark edildi). Kayma yönü yürüyüş sırasıyla artar:
- Orman: `ot` ve koyu çam; kızıl az. Hastane: soluk `tas`, kuru ot; ışık biraz soğuk. Yer altı: `metal`, `pas`; kendi `palette` dosyası ve `open_sky = false`: gün ışığı girmez, gece gündüz aynı loş sıcak ışıktadır (`DayNightVisual.INDOOR_COLOR`), aydınlık lambalardan gelir.
- Kasaba: `kizil` ve `amber` ağaç arasında tuğla ve sıva. Askeri: haki `kumas`, `ot`. Sanayi: `pas`, `metal`; pus daha sıcak. Şehir: `tas`; pus daha yoğun, ağaç az. Sığınak: çam ve `tas`; ışık en soğuk.
- Komşu iki bölge en az bir ağaç ya da çalı türünü paylaşır.

**Kaynak nesnesi.** Yan yana üç kare: dolu, yarı, boş (`uc_kare(w, h, çizen, tohum)`; kare kenarı boş kalır, betik denetler). Boş karede gövde durur (kütük, iskelet, kök), hiçbir hâlde kaybolmaz. Üç hâl arasındaki fark uzaktan görünür: dolu kare türün rengini taşır (odun açık kesit, metal parlak sac, yiyecek kırmızı/turuncu), boş kare söner. Tür başına en az iki farklı nesne. Uzun nesne (ağaç, direk) `behind` ile binaların arkasındadır ve `label_y` gövdeye yakındır (-44..-60). Kontur çizime konmaz: seçilince 1 px sıcak konturu `HarvestVisual` ekler. İstemde cümle yok, simge ve kalan sayı vardır.

**Süs.** Etkileşimsizdir, kaynağa benzemez (parlak kesit, parlak sac kullanma) ve ondan küçüktür. Kümeler hâlinde durur; 100 px'e ortalama en çok bir süs. Süs, kaynak ve sandık öne çıksın diye `props_tint` ile bir kademe geride durur. Her süs dokusu bir kez yüklenir, `at` ve `mirrored_at` ile çoğaltılır.

**Sandık.** `SupplyCache.look` bulunduğu yerin kılıfını seçer (`tools/art/ortam/sandik.py`): `tahta`, `kasa` (market), `ecza`, `celik` (karakol, güvenlik), `lab`, `asker`, `pas`. Sarı kilit hepsinde "aranabilir" demektir; aranınca açık ve boş kare görünür.

**Sınır.** Elle ayar gerekmez:
- Komşunun da ortamı varsa geçiş tam sınır çizgisindedir. Hiçbir nesne saydamlaşmaz, noktalanmaz, yarım kalmaz: yakın katman (hız 0,2 ve üstü) nesnelerin arasındaki alçak bir sütunda biter, komşunun aynı hızdaki katmanı orada başlar ve ikisi tek manzara gibi kayar; uzak katman (0,1) sınıra 460 px kala parça parça ufka iner. Yalnız gökyüzü, bulut ve sis yumuşak karışır, zemin noktalanarak değişir. Kapalı mekân kendi cephesinin arkasında düz kesilir. Araya tek bir sınır çizimi konur; sahne ağacında sonra gelen bölgenin `border`'ı kullanılır.
- Kesik yerleri, uzak parçalar ve dolu karolar dokudan ölçülür: **katman çizimi değişince `python3 tools/art/ortam/birlesim.py` çalıştır** (`cuts_start`, `cuts_end`, `cells`, `tiles` alanlarını yazar). Teli olan katmanda kesik direğin dibindedir (betikteki `TELLI`).
- Komşunun ortamı yoksa ortam 480 px taşar, sonuna `border` konur ve oradaki eski yığınlar `border_sources` ile giydirilir. Komşu ortam alınca bu kendiliğinden kalkar.
- Karşılaşma ödülü de bölgenin `border_sources` çizimiyle görünür; bölge, karşılaşmasındaki her ödül türü için bir çizim verir.
- Katmanın `glow` değeri (0-1) o katmandaki lamba tonlarını (`#f5c542`, `#ffe9a0`, `#d9973c`) pus ve gece boyasından korur; uzaktaki pencere ve kapı ışığı bununla yanar. Bu katmanda aynı tonlar yaprak için kullanılmaz.
- `border`: 420 px genişe kadar, 226 px'e kadar boy, iki yana alçalan, dibi kapalı tek parça (koru, çöken duvar, konteyner yığını). Kapı ve engel sahneleri onun önünde durur.

**Menü ve panolar.** Ana menü sahnesi (`assets/ui/menu_bg.png`, 1024x360, yatayda dikişsiz) ve ara sahne panoları (704x396) ayrı çizilmez: `tools/art/ortam/panolar.py [ad ...]` oyunun katmanlarını, binalarını ve karakterlerini birleştirir. Bölge ya da bina çizimi değişince yeniden çalıştır. Arayüz renkleri `UiStyle` sabitlerindedir; mor ve saf siyah yoktur.

**Eski çizimler.** `tools/art/renk_ailesi.py` bina, araç, sandık, kamp, belge, portre fonu, başlık ve duman tonlarını aileye çeker; ikinci çalıştırma bir şey değiştirmez. Pixelbolt betikleri (`tools/art/build_*.sh`) bu dosyaları yeniden üretirse ardından çalıştırılır.

**Karakter.** Geceleyin kenar ışığı ay yönündendir (sağ üst): lider sıcak, birlik mavi, zombi soluk yeşil (`RimLight`). Bölge ışığı bu üç rengi bastıracak kadar doygun olmaz.

## 9. Mobil performans sınırları (GDD 17.5-17.6)
- **Hedef**: 60 FPS (alternatif 30); render `gl_compatibility`.
- **Doku boyutu**: tek doku en çok **1024x1024**. Çoğu atlas 512x512 veya 1024x512. 2048 yalnızca zorunluysa.
- **Atlas**: ekranda birlikte çizilen küçük varlıklar kategori başına bir atlasta toplanır (`characters`, `zombies`, `units`, `buildings`, `environment`, `ui`). Üretimde şeritler ayrı PNG kalır; entegrasyonda atlas paketlenir (`AtlasTexture`/`SpriteFrames`).
- **Bellek bütçesi**: toplam doku belleği ≤ **48 MB** (RGBA8 hesabı; 1024x1024 = 4 MB). Parallax, karakter atlasları ve UI dahil. **Bu bütçe tutmuyor:** oyunun ölçülen değeri 1.5.0'da 80 MB, dokuz bölge ortamıyla 62-75 MB'tır. Uzak bölge ortam dokularını bırakır, yaklaşınca arka planda geri okur (`RegionBackground.sleep`, `wake`); bırakılmasa 109-111 MB olurdu. Kalanın çoğu karakter, bina ve arayüz atlaslarıdır. Yalnız ara sırada görünen büyük resim (pano) yolla tutulur ve gösterilirken yüklenir.
- **Sıkıştırma**: sanat varlıklarında VRAM sıkıştırması kapalı (lossless).
- **Çizim yükü**: ekranda aynı anda ≤ ~150 çizim; gece ışığı `CanvasModulate` + additive parıltı sprite'larıyla; gerçek zamanlı `Light2D` yalnızca az sayıda ve ayardan kapatılabilir.
- **Animasyon bütçesi**: karakter başına en çok 8 animasyon × 8 kare; zombi/birlik varyantları palet kaydırmayla türetilir.
- **Parçacık**: efekt başına ≤ 32, ekranda aynı anda ≤ 3 efekt; düşük donanım ayarında yarısı.
- **Ekran dışı**: kamera dışındaki zombi/birlik animasyonları durdurulur (kod önerisi).
- **Güvenli alan**: UI ve kritik görsel kenardan ≥ 24 px içeride (GDD 17.5).

## 10. Geçici ve final varlıklar (GDD 20.4)
| Durum | Nerede | Nasıl |
|---|---|---|
| **Yer tutucu** | Kodda `ColorRect`/`Polygon2D` (bugünkü hâl) veya `assets/<kat>/_placeholder/` | Boyut bu belgedeki gövde ölçüsüne eşit (oyuncu 16x32). Renkler paletten, rol rengiyle (oyuncu turuncu, asker mavi, zombi gri-yeşil, bina kahve). |
| **Taslak** | `assets/<kat>/_placeholder/` | Pixelbolt çıktısı, henüz elden geçmemiş. `URETIM-KAYDI.md` durumu `taslak`. |
| **Final** | `assets/<kat>/` doğrudan | Aşağıdaki kontrol listesini geçmiş; durumu `final`. |

Taslak → final kontrol listesi: palet içi; alfa yalnızca 0/255; kare boyutu ve sayısı doğru; ayak tabanı son satırda; siluet okunuyor; 3 ton gölge; dosya adı kurala uygun; `URETIM-KAYDI.md` satırı güncel.

Pixelbolt çıktısı doğrudan oyuna alınmaz; palete eşlenir, boyut/pivot düzeltilir, kareler hizalanır (GDD 13.4). Tarifler ve ayarlar `docs/pixelbolt/` içinde saklanır.

## 11. Hızlı kontrol listesi
1. Palet içi mi? 2. Boyut tabloya uyuyor mu? 3. Şeffaf arka plan, alfa 0/255 mi? 4. Ayaklar karenin son satırında mı? 5. Kontur kuralı doğru mu (karakterde var, binada yok)? 6. Işık sol-üstten mi? 7. Zombi/insan/bina renk ayrımı korunuyor mu? 8. Dosya adı `<ad>_<animasyon>.png`, kare sayısı tabloyla aynı mı?
