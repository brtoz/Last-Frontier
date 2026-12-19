# Z. Denge: Rapor

**Dal:** `bolum/denge` · `tools/check.sh` TEMİZ · `tools/test.sh` TOPLAM TEMİZ · **cihazda denenmedi**

Denge bota göre ve hafif yapıldı (KARARLAR 54). Ölçüm, ölümlerin büyük kısmının **dört birlik davranışı hatasından** geldiğini gösterdi; önce bunlar düzeltildi, sonra tek bir veri değişikliği (Denek 0) yetti. Dalga eğrisi, birlik değerleri ve KARARLAR 37/38'deki sayılar değişmedi; ilk 6 gün aynı.

## 1. Ölçüm (neden ölüyorlar?)
Araç: `tools/sim/sim_denge.gd` (yeni, `sim_story.gd` ile ikinci autoload). Oyunu değiştirmez; her gece için `GECE_OZET` satırı yazar: dalga, gece başı birlikler, her ölümün rolü / öldüren tür / yeri (içeride, duvarda, dışarıda) / yaralı mıydı, duvar canı (başta → sonda, en düşük), yaralanma, mermi/ilaç tükenmesi. `trace=N` ile N. gecede 2 sn'de bir ayrıntılı iz (duvar yakınındaki zombiler, askerlerin konumu, canı, hedefi). `seed=N` tohum. Kullanım dosyanın başında.

Temel durum (main, yardım + yayın, `final_day=12`, tohum 1-3): 6. geceye kadar kayıp yok; 7. gece (Denek 0 gecesi) her koşuda sağ duvar düşüyor, 6-12 birlik ölüyor, üs 10-12. günde düşüyor. 7. gece ölümleri (3 koşu toplamı 27):

| Ölen | Öldüren | Yer | Adet | Neden |
|---|---|---|---|---|
| Asker (yaralı) | Brute, Denek 0, Spitter | içeride, x≈284 | 17 | Hastane yatağı (x 282) sağ duvarın (x 350) hemen içinde. Yaralılar oraya çekiliyor; duvar düşünce gedikten giren Denek 0 / Brute yatakta bekleyenleri öldürüyor. |
| Doktor | Spitter, Brute | içeride | 3 | Aynı yer: yatağın yanında tedavi ediyorlar. |
| Mühendis, işçi (yaralı) | Brute, Spitter, Walker, Denek 0 | dışarıda, x 1260-1860 | 6 | Uzaktaki işten (ör. Şehir barikatı x 9475) gece başlayınca dönüyorlar, doğum noktasından (±1900) gelen dalganın içine düşüyorlar. Yaralanınca duvar dışı hız çarpanı kalkıyor, yavaşlayıp ölüyorlar. |
| Asker | Denek 0 | duvarda | 1 | Duvar düştükten sonra savunma hattı. |

İzden (`trace=7`) çıkan iki kök neden:
- **Spitter askerden uzun menzilli (150 > 140).** Spitter, duvarın arkasındaki askere 150 px'ten ateş edip orada duruyor; asker duvarın içinden çıkamadığı için ona hiç ulaşamıyor. İzde 6 asker 7 sn boyunca Spitter'ı hedefliyor, Spitter'ın canı hiç azalmıyor, askerlerin canı 43 → 13'e iniyor (yaralanıp yatağa gidiyorlar). Bu sırada Brute ve Denek 0 duvarı rahatça döğüyor.
- **Denek 0 her gece yeniden geliyor ve ölmüyor.** 1500 can, binaya ×3 (47 can/sn); 2 Brute ile birlikte duvar (1287) ~12 sn'de düşüyor, Denek 0 ise ancak ~420 can kaybetmiş oluyor. Ölmediği için `denek0_gecesi` bayrağı kalıyor ve her gece tam canla geri geliyor (O raporu karar 2). Üs gece gece eriyor.
- Ek: mermi ve ilaç bot koşularında hiç bitmedi; açlık yok (bot kaynakları dolduruyor). Doktor iyileştirmesi işliyor (gece başına 2-6 iyileşme), sorun yaralıların yeriydi.

## 2. Hata düzeltmeleri (denge değişikliğinden önce)
| # | Hata | Düzeltme | Dosya |
|---|---|---|---|
| H1 | Uzaktaki işçi/mühendis gece duvar dışında yakalanıyor | Birlik ya da elindeki işin hedefi duvar dışındaysa (`outside_radius`) ve kalan gündüz oradan eve dönüşe (duvar dışı hızla) + `dusk_return_margin` (6 sn) ancak yetiyorsa işi bırakıp döner. Duvar içindeki işler gün sonuna kadar sürer. İş panoda kalır, ilerlemesi kaybolmaz. | `unit.gd` (`_must_return_before_night`, `_too_late_outside`), `unit_stats.gd` |
| H2 | Yaralı birlik duvar dışında yavaş çekiliyor | Duvar dışı hız çarpanı `INJURED` (çekilme) ve `DEFENDING` (uzaktan savunma noktasına dönen asker) durumlarına da uygulanır. Savunma noktası duvarın içinde olduğundan duvardaki savaşa etkisi yok; KARARLAR 36'nın "dövüşte uygulanmaz" kuralı korunuyor. | `unit.gd` (`_move_to`) |
| H3 | Yaralılar tehlikedeki Hastane yatağına yığılıyor | Yatağın `care_danger_radius` (160 px) içinde canlı zombi varsa (duvara dayanmış ya da gedikten girmiş) yaralılar ve doktorlar yatak yerine yerleşim merkezine çekilir; tehlike geçince yatağa dönerler. Yarım saniyede bir hesaplanır. | `unit_manager.gd` (`care_x`, `_care_point_threatened`), `unit_setup.gd` |
| H4 | Spitter askerden uzun menzilli, askerler ona karşılık veremiyor | Veri: Spitter menzili 150 → 130 (asker 140). Spitter yine duvarın arkasındaki askeri vurur (O'nun tasarımı), ama artık asker de onu vurabiliyor. `hold_distance` 100 değişmedi. | `data/zombies/spitter.tres` |

## 3. Denge değişikliği
Yalnız Denek 0 (iki adımda ölçülerek): can 1500 → 1100 → **900**, binaya hasar çarpanı 3 → **2**. Böylece ilk geldiği gece askerler onu duvar düşmeden öldürebiliyor; öldürülünce bir daha gelmiyor (bayrak mantığı değişmedi).

## 4. Önce / sonra (bot, kayıt silinmiş, `final_day=12` yardım + yayın)
7-11. gece kayıpları; "–" üs düşmüş, gece yok.

| Durum | Tohum | 7 | 8 | 9 | 10 | 11 | 7-11 ort. | Sonuç |
|---|---|---|---|---|---|---|---|---|
| Önce (main) | 1 | 9 | 1 | 10 | 2 | – | 5,5 | üs düştü (11. gün) |
| | 2 | 12 | 4 | 6 | – | – | 7,3 | üs düştü (10. gün) |
| | 3 | 6 | 3 | 9 | 2 | 3 | 4,6 | üs düştü (12. gün) |
| Yalnız hata düzeltmeleri | 1 | 1 | 2 | 3 | 6 | 6 | 3,6 | finalde düştü |
| | 2 | 4 | 5 | 3 | 3 | 0 | 3,0 | finalde düştü |
| | 3 | 1 | 6 | 2 | 4 | 6 | 3,8 | finalde düştü |
| + Denek 0 can 1100, ×2 | 1 | 3 | 0 | 1 | 0 | 0 | 0,8 | **Yeni Şafak** |
| | 2 | 0 | 0 | 0 | 0 | 0 | 0 | **Yeni Şafak** |
| | 3 | 4 | 3 | 5 | 2 | 2 | 3,2 | üs düştü (13. gün; Denek 0 7. gece ölmedi) |
| **+ Denek 0 can 900 (son)** | 1 | 1 | 0 | 0 | 0 | 0 | 0,2 | **Yeni Şafak** |
| | 4 | 0 | 0 | 0 | 0 | 0 | 0 | **Yeni Şafak** |
| | 5 | 0 | 0 | 0 | 0 | 0 | 0 | **Yeni Şafak** |
| | 6 | 0 | 0 | 0 | 0 | 0 | 0 | **Yeni Şafak** |

1-6. geceler bütün koşularda 0 kayıp ve aynı dalga boyları (5, 9, 11, 13, 15, 21): ilk 6 gün değişmedi.

Hedefler:
- Yardım + yayın, `final_day=12`: **4/4 "Yeni Şafak"** (hedef ≥ 2/3). ✔
- 7-11. geceler ortalama kayıp: **0,05** (hedef ≤ 2). ✔
- Zorla + teslim (tohum 2): **"Kapalı Kapılar"** (10. gün), betik hatası yok. Önce de 7. günde Kapalı Kapılar, hatasız. ✔
- Yardım + yayın, varsayılan final günü (tohum 3): **"Yeni Şafak"** (8. gün), betik hatası yok. Önce bu koşu 7. gece üs düşerek bitiyordu. ✔
- Bütün koşularda (19 koşu) `SCRIPT ERROR` yok.

Not: bot kaynakları her saniye doldurur ve yarı nüfusu asker tutar; gerçek oyuncu daha az asker ve mermiyle oynar. Bot için 7-11. gecelerde kaybın neredeyse sıfıra inmesi, gerçek oyuncuda bu gecelerin hâlâ zor olacağı anlamına gelir. Bu yüzden daha fazla kolaylaştırma (dalga eğrisi, Brute) yapılmadı. Cihaz testinde oyuncu geç oyunu kolay bulursa ilk geri alınacak değer Denek 0 canı (900 → 1100).

## Onay bekleyen kararlar
| # | Değişiklik | Eski → yeni | Gerekçe |
|---|---|---|---|
| 1 | Spitter menzili (`data/zombies/spitter.tres` `attack_range`) | 150 → 130 | Asker menzilinin (140) altında kalsın; yoksa duvarın arkasındaki asker Spitter'a hiç ulaşamıyor (H4). |
| 2 | Denek 0 canı (`data/zombies/denek0.tres` `max_health`) | 1500 → 900 | İlk geldiği gece öldürülebilsin; ölmezse her gece tam canla gelip duvarı yıkıyordu. 1100 ara adımı 2/3 koşuda yetti, 900 4/4. |
| 3 | Denek 0 binaya hasar çarpanı (`building_damage_mult`) | 3 → 2 | Duvar (1287) ~12 sn yerine daha uzun dayansın; askerlere Denek 0'ı öldürme süresi kalsın. |
| 4 | Yeni: gece bastırmadan dönüş (`UnitStats.dusk_return_margin`) | yok → 6 sn | H1. Duvar dışındaki işçi/mühendis gece olmadan merkeze varacak kadar erken döner. Negatif değer kapatır. |
| 5 | Duvar dışı hız çarpanı (`outside_speed_mult`, KARARLAR 36) yaralı çekilmede ve uzaktan dönen askerde | yalnız MOVING/RETURNING → + INJURED, DEFENDING | H2. Duvar dışında kalan yaralı ve asker eve hızlı döner; duvardaki savaşa etkisi yok. |
| 6 | Yeni: tehlikedeki yataktan merkeze çekilme (`UnitSetup.care_danger_radius`) | yok → 160 px | H3. Yatağın yakınında zombi varken yaralılar ve doktorlar merkezde bekler. 0 kapatır. |

KARARLAR 37 (final 45, normal üst sınır 44, 8. günden sonra +1) ve 38 (final gecesi tutma) ile çelişen değişiklik yok; dalga verisi (`wave_config.tres`) değişmedi.

## Nasıl test edildi
- `tests/test_denge.gd` (yeni):
  1. Veri: Spitter menzili asker menzilinden kısa, `hold_distance` menzilin içinde; dalga Denek 0 verisini kullanır, doğan Denek 0'ın canı ve bina çarpanı veriden; `dusk_return_margin`, `care_danger_radius` yüklenen veriden.
  2. Dalga eğrisi: gün başına sayı tablosu (botun tipik bölümüyle) 1-6. günler Z'den önceki değerlerle birebir, 7-12. günler aralıkta; dalga 30 güne kadar küçülmez ve hep finalden (45) küçük. Tablo test çıktısına yazılır: `1:5 2:9 3:11 4:13 5:15 6:21 7:26 8:28 9:31 10:34 11:37 12:40`.
  3. H1: gün başında uzak işi alır; gün biterken (dönüş süresi + pay kalmadı) işi bırakır, merkeze döner, iş panoda kalır; duvar içindeki işi gün sonunda da alır.
  4. H2: duvar dışında yaralı `outside_speed_mult` hızla, duvar içinde normal hızla çekilir.
  5. H3: zombi yokken yaralı yatağa, zombi yatağa yakınken merkeze, tehlike geçince yine yatağa.
- `tools/test.sh` TOPLAM TEMİZ (diğer bölümlerin testleri dahil, `test_birlik2` Hastane testleri ve `test_zombi2` Spitter testleri geçiyor), `tools/check.sh` TEMİZ.
- Bot: 19 koşu (yukarıdaki tablo + temel zorla/teslim ve varsayılan final koşuları).
- **Cihazda denenmedi.**

## Bilinen eksikler
- Bot ekonomiyi sınamıyor (kaynaklar dolu); mermi/ilaç kıtlığında denge ölçülmedi.
- Bot, hayatta kalanları ışınlanarak gün içinde çok uzaktan kurtarıyor; yeni birlik uzakta doğup eve yürüyor. H1 bunu da kapsıyor (gün sonuna yakın kurtarılan birlik hemen döner).
- H3'te yaralılar merkeze çekilince doktor da merkeze gider; merkez oyuncunun gece beklediği yer, gedikten giren zombi oraya da ulaşabilir (ama önce askerlerin hattından geçmesi gerekir).

## Çekirdek değişiklik istekleri
Yok. Değişen kod `scripts/ai/units/` (D/J'nin birlik kodu, davranış hatası istisnası); çekirdek (`scripts/core/`, `scripts/components/`) dokunulmadı.

## Diğer bölümlerin bilmesi gerekenler
- Yeni veri alanları: `UnitStats.dusk_return_margin`, `UnitSetup.care_danger_radius` (varsayılanlar `.gd` içinde, `.tres` dosyaları varsayılanı kullanıyor).
- `UnitManager.care_x()` artık tehlikede merkez döndürebilir.
- Yeni araç: `tools/sim/sim_denge.gd` (ölçüm autoload'u). `override.cfg` depoya konmadı, silindi.
- Yeni sinyal, grup, sahne yok.
