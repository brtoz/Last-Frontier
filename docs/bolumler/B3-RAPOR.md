# B3. Performans ve Denge: Rapor

B3 oturumu bölgesel yüklemeyi, bench ölçümünü, botun ekonomi kipini ve `test_denge2`'yi yaptı (`bolum/denge2`, iki commit). Haftalık kullanım sınırına takılınca bot ve bench koşularını, raporu ve son doğrulamayı koordinatör yaptı (entegrasyon dalı `entegrasyon/asama9-b`). Cihazda denenmedi.

## Yapılanlar
- **Bölgesel yükleme (GDD 17.6):** uzak bölgeler ve bölge içindeki uzak parçalar uyutulur: görünmezlik, `process_mode`, parçacık ve ışık. Araçla ışınlanınca hedef hemen yenilenir. Kaydedilecek düğümler ağaçta kalır. Değişen dosyalar `scripts/world/region.gd` (+35) ve `region_manager.gd` (+24); ikisi de koordinatörün dosyası, görev için izinliydi.
- **Bench:** `scripts/perf/bench.gd` ve `tools/bench/run_bench.sh` içinde `SCENARIO=night|explore`, `REGIONS=chunk|region|off` ve etkin düğüm ölçümü.
- **Bot:**
  - `economy=1` kipi: kaynak doldurulmaz. Bot çantayla toplar ve teslim eder, sırayla bina kurar, atölye ve jeneratör üretimi işler.
  - `tools/sim/run_sim.sh`: botu projenin geçici bir kopyasında çalıştırır, depoya `override.cfg` yazmaz. Bu sayede koşular paralel gider ve `test.sh` ile çakışmaz.
  - `sim_denge.gd`'ye enfeksiyon, moral kademe süresi, hava, nüfus ve kıtlık sayaçları eklendi (`DENGE_SONUC`, `GECE_OZET`, `GUN_OZET`).
- **Test:** `tests/test_denge2.gd`: uzak bölge uyuyor, yaklaşınca uyanıyor; kayıtlı düğümler korunuyor; gece ve hikâye noktası etkilenmiyor.

## Bench (ekransız, 20 sn)
| Senaryo | Etkin düğüm (ort.) | process (ms) | physics (ms) | Görünür öğe |
|---|---|---|---|---|
| Keşif, bölgesel yükleme kapalı | 3170 | 4.34 | 2.75 | 1696 |
| Keşif, parça düzeyinde (`chunk`) | 899 | 1.99 | 1.82 | 736 |
| Gece, `chunk` | 1356 | 3.02 | 4.93 | 1049 |

- Keşifte etkin düğüm sayısı %72, process süresi %54 azaldı.
- Ekransız kare süresi kare sınırında (145 fps) olduğu için kare süresinde fark görünmüyor. Cihazdaki etkiyi ölçmek için cihaz testi gerekli.

## Bot denemeleri (koordinatör, entegre dal)
Stoğun doldurulduğu yollar:

| Yol | Tohum | Sonuç | Gün | Ölüm | Enfekte / ölen | Hava (yağmur/sis günü) |
|---|---|---|---|---|---|---|
| Varsayılan | 1 | Yeni Şafak | 9 | 1 | 5 / 0 | 0 / 1 |
| Varsayılan | 2 | Yeni Şafak | 8 | 1 | 6 / 0 | 1 / 0 |
| Zorla + teslim | 1 | Kapalı Kapılar | 9 | 0 | 0 / 0 | 0 / 0 |
| Zorla + teslim | 2 | Kapalı Kapılar | 11 | 0 | 6 / 0 | 1 / 1 |
| Yardım, `final_day=12` | 1 | Yeni Şafak | 12 | 0 | 19 / 0 | 2 / 1 |
| Yardım, `final_day=12` | 2 | Yeni Şafak | 12 | 1 | 30 / 0 | 1 / 2 |

Bu yollarda:
- **Ölüm:** 0–1. 1.0.0'da varsayılan yolda 15'ti; geniş duvarlar (−640/700) gece kayıplarını artırmadı.
- **Enfeksiyon:** enfeksiyon kapan oluyor ama kimse ölmüyor, çünkü stokta ilaç hep var.
- **Moral:** neredeyse tüm oyun "yüksek" kademede (yaklaşık 2200–3200 sn yüksek, 12 sn normal). Kaynak bol olduğu için moral bu yollarda bir şey ölçmüyor.
- **Hava:** yağmur ve sis, oyunun gününe göre 1–3 gün. Beklenen sıklıkta.
- **Nüfus sınırı:** sınır 24'teyken toplam 312 kez kurtarma atlandı, ama hikâye gecikmedi.
- `SCRIPT ERROR` hiç yok. Çıkışta segfault yok.

Ekonomi kipi (`economy=1`):

| Deneme | Tohum | Sonuç |
|---|---|---|
| Asıl kurma sırası | 1 | Bölüm 4. 6. gece (dalga 18) 11 birlik öldü, 7. gece kalanlar. Gün 31'e kadar nüfus 0. |
| Asıl kurma sırası | 2 | Bölüm 4, 17. günde nüfus 0. |
| Mühimmat Atölyesi Depo'dan hemen sonra | 1, 2 | Bölüm 4, 6. gecede tüm birlikler öldü. |

**Bulgu:** ekonomi kipinde bot kazanamıyor.
- Mühimmat 4.–6. günde bitiyor. Gece başına zombi başına yaklaşık 4 atış gidiyor; 5. gece 15 zombi için 64 mermi harcandı.
- Başlangıç bölgesinde mühimmat yok. Mühimmat Atölyesi metal başına 5 mermi veriyor, ama metal stoğu 0–5'te kalıyor.
- Bir duvar daha 1. gece 300'den 0'a iniyor.
- Bot kusursuz oynamıyor (kaynak bölgelerine geç gidiyor). Ama gerçek oyuncu da aynı sayılarla oynayacak ve ekonomi 1.0.0'dan beri hiç ölçülmedi: Z oturumunun denemeleri de stoğu dolduruyordu.

## Onay bekleyen kararlar
1. **Ekonomi denge ayarı.** B3 oturumunun yerelde denediği ama göndermediği öneriler:
   - Mühimmat Atölyesi metal başına 5 → 8 mermi.
   - Mühimmat Atölyesi ve Mühendislik Atölyesi'nin metal bedeli 6 → 4.
   - Yüksek moral eşiği 75 → 85, çünkü moral hep yüksek kalıyor.

   Diğer seçenekler: başlangıç mühimmatı 80 → 120, başlangıçta biraz metal, başlangıç bölgesine mühimmat ya da metal sandığı. Hiçbiri doğrulanmadı; seçilen değişiklik ekonomi kipiyle yeniden denenmeli.
2. **Bölgesel yükleme varsayılanı** parça düzeyi (`chunk`). Cihazda sorun çıkarsa `region` ya da `off` seçilebilir.

## Bilinen eksikler
- Cihazda denenmedi. Bench ekransız ölçüldü.
- Ekonomi kipinde kazanılabilirlik doğrulanamadı (yukarıda).
- B3'ün yereldeki veri ve bot sırası değişiklikleri dala gönderilmedi. Karar 1 onaylanırsa koordinatör yeniden uygular.

## Çekirdek değişiklik istekleri
Yok.

## Ek: 1.1.0 öncesi denge ölçümleri (koordinatör)

Yerleşim genişletildikten ve görseller yenilendikten sonra yapılan bot koşularının özeti. Hepsinde betik hatası yok.

### Final gecesi
- Final dalgası 45 zombi, dört grup, iki yönden. Dalga sabaha kadar temizlenemezse ertesi gece yinelenir.
- Stok dolu koşularda (eski ve yeni yerleşim, beşer tohum) her finalde en az bir duvar 50–95 saniyede yıkıldı; iki yerleşimde de beş koşunun birinde yerleşim tamamen yok oldu. Yerleşimin genişlemesi sonucu değiştirmedi.
- **Uygulanan ayar:** `final_brute_ratio` 0,2 → 0,12 (9 yerine 5 Brute). Beş tohumda finale ulaşan dört koşunun üçünde duvar ayakta kaldı, final gecesi kaybı en çok 2.
- Örnek küçük (ayar başına beş koşu) ve aynı tohum koşudan koşuya farklı sonuç veriyor.

### Açık kalanlar
- **Sıradan geceler:** geç dönemde sıradan bir dalga da iki duvarı birden yıkıp yerleşimi bitirebiliyor (bir koşuda 9. gece, 31 zombi, 19 kayıp). Brute'un bina hasarı (14 × 4, 2,2 sn'de bir) duvar canına (en çok 1287) göre yüksek.
- **Ekonomi kipi:** bot kendi kaynağıyla finale varamıyor. Karargâh yükseltilmeden nüfus 10'da kalıyor; yükseltilince 16'ya çıkıyor ama mermi 7–10. günlerde bitiyor ve metal sıfıra yakın kalıyor. Denenen ayarlar (mühimmat atölyesi 8 mermi, atölye metal bedeli 4, yüksek moral eşiği 85, başlangıçta hurda yığını, Kasaba ve Orman çarpanı 1,5, Metal Atölyesi parti işi 20) tek başına yetmedi.
- **Bot notu:** bot oyuncunun canını sürekli doldurduğu için birlikler bitse de oyun "kaybedildi" demiyor; bu oyunun değil botun davranışı.

### Sıradan gecelerdeki çöküş (uygulanan ayar)
- **Bulgu:** stok dolu koşularda (final 14. günde, 4 tohum) kayıpların 79'da 74'ü yerleşimin içinde ve 56'sı asker; öldürenler Runner (39) ve Brute (32). Bir duvar yıkılınca içeri giren zombiler askerleri yakın mesafede öldürüyor, sonraki geceler tutulamıyor. Dört koşunun ikisi kaybedildi.
- **Yalnız Brute bina çarpanı 4 → 2,5:** duvar yıkılan gece sayısı azaldı (13 gecede 5–8 yerine 1–5) ama yine dört koşunun ikisi kaybedildi.
- **Uygulanan:** Brute `building_damage_mult` 4 → 2,5 ve duvar `max_health` 300 → 400 (seviye ve araştırma çarpanlarıyla en çok ~2060). Altı tohumun altısı finale ulaştı; sıradan gecelerde kayıp 0–3, duvar yıkılan gece 1–3, toplam kayıp 2–14.
- Örnek küçük (altı koşu) ve bot stok dolu oynuyor; gerçek oyuncuda sonuç farklı olabilir.

## Aşama 4 son denge (KARARLAR 116, 2026-12-25)
Üç Aşama 4 dalı birleştirildikten sonra ölçüldü. Onaylı sayılara (dalga boyları, final, Brute oranı) ve 10./15. gecenin tür karışımına dokunulmadı. Örnekler küçük, aynı tohum aynı sonucu vermiyor; sayılar dağılım olarak okunmalı.

### Değişen tek denge ayarı
- Büyük ikmal ancak stok bedelin iki katına yetiyorsa gelir (`data/economy/supply.tres`, `big_stock_mult` 2,0). Depo'su tek seviye olan yerleşim (tavan 140 odun, 75 metal) gece öncesi stoğunun yarısından çoğunu %5'lik desteğe vermez; ona olağan ikmal gelmeye devam eder.
- Bonus büyüklükleri, ikmal aralığı, destek (%5), eşlik payı ve Runner'ın tırmanma süresi değişmedi: ölçütler bunlarsız tuttu.

### Ekonomi botu (baştan finale)
| | Koşu | Kazanan | Ölen birlik | Depo dolu payı, 12-18. gün (odun / metal / yiyecek) | Tümüyle dolu gün |
|---|---|---|---|---|---|
| Aşama 3 | 12 | 12 | 0-1 | 0,89 / 0,90 / 0,84 | 12 koşuda 1 |
| Aşama 4, bolluk kuralından önce | 12 | 12 | 0-2 | 0,54 / 0,32 / 0,66 | yok |
| Aşama 4, bolluk kuralıyla (10. gün kayıtlarından) | 6 | 6 | 0-1 | 0,56 / 0,38 / 0,67 | yok |

- Betik hatası yok; Karargâh hiçbir koşuda hasar almadı.
- Gece başına bina can kaybı (Aşama 3 → Aşama 4, 12'şer koşu): 10. gece 410 → 444; 17. gece 1359 → 1389; 20. gece 3163 → 2979. 15. gece karşılaştırılamaz: Aşama 3 koşularının bir bölümünde 56, Aşama 4 koşularının hepsinde 45 zombi geldi (Denek 0'ın ertesi gecesi).

### Eşli geceler (Aşama 3'ün sabah kayıtları; Aşama 3 kodu ve Aşama 4 kodu)
| Gece | Çift | Bina can kaybı (eski → yeni) | Oran | p | Yıkımlı gece | Yaralanan asker |
|---|---|---|---|---|---|---|
| 17. gece (48 zombi) | 12 | 1100 → 1466 | 1,33 | 0,35 | 1 → 2 | 1,5 → 3,3 (p=0,004) |
| 20. gece, büyük dalga (56) | 10 | 2711 → 2597 | 0,96 | 0,79 | 5 → 5 | 4,6 → 3,9 |
| Final (60) | 10 | 3396 → 3357 | 0,99 | 0,89 | 7 → 5 | 3,8 → 4,1 |

- Yeni düzen (ikmal, bonus, eşlik, keşif ödülü) geceleri kolaylaştırmadı. 17. gecede yaralanan asker arttı; eşlik kapalıyken (+1,9) ve ikmal ile bonus kapalıyken (+1,2) de sürdü, yalnız karar 113'ün kodunda +1,3 (p=0,18). Nedeni bulunamadı.
- Final, 20. gecenin büyük dalgasından ağır: aynı kayıtlarda kayıp +760 (10 çiftin 7'sinde; p=0,21).
- Bu geceler Aşama 3 kayıtlarından başladı: bonuslar ve ikmal o sabah açıldı, uzun oyundaki birikimli etkiyi (daha çok kişi, ucuz silah) göstermez. Onu baştan koşular gösteriyor.

### Acemi sürücü (gerçek dokunuş, yalnız görev satırına uyar)
| | Koşu | Karargâh 15-17. gece | Selim'e ikmal | Lider düşmesi | İlk gece | İlk üç gün gösterge |
|---|---|---|---|---|---|---|
| Aşama 3 | 8 | 8 | 7 | 36 | 25 sn | 7 |
| Aşama 4, bolluk kuralından önce | 8 | 8 | 6 | 35 | 25 sn | 7 |
| Aşama 4, bolluk kuralıyla (10. gün kayıtlarından) | 8 | 8 | 6 | 28 (8 gece) | - | - |

- Karargâh ilk beş gün hasarsız; 3. geceye kadar işsiz aralık 0 sn.
- Acemi olağan ikmali koşu başına 6-7 kez ödedi, üç bonusu da seçti. Bolluk kuralından sonra büyük ikmal hiç gelmedi.
- İki koşu (aynı tohumlar, iki ölçümde de) 11-13. gecelerde dış duvarlarını yitirip toparlanamadı: 5-7 birlik öldü, hikâye 6. bölümde kaldı. Aşama 3'te böyle bir koşu vardı.
- 17. gece (48 zombi, sıradan) 8 koşunun 8'inde 90 sn sürdü ve bina yıktı; acemi için 15. gecenin büyük dalgası kadar ağır.

### Üç senaryo
| Senaryo | Koşu | Sonuç |
|---|---|---|
| Hiçbir şey yapmayan oyuncu, duvarlı | 2 | 5. ve 7. gece kaybetti |
| Hiçbir şey yapmayan oyuncu, duvarsız | 1 | 5. gece kaybetti |
| Lider uzakta, duvarsız | 1 | 3. gece kaybetti |
| Yalnız lider (asker ve ödeme yok) | 2 | ikisi de 5. gece kaybetti |
| Lider ve asker | 2 | 11 gece, Karargâh hasarsız, lider birer kez düştü (10. gece) |

### Karışım önerisi (ölçüm sırasında uygulanmadı; 0,18 tavanı karar 121 ile alındı)
Ayrı kopyada, aynı sabah kayıtlarından tek gecelik koşular. Lider o gün hazırlık yapmadığı için mutlak değerler gerçek oyundan ağır; kollar arasındaki fark okunmalı.

| Gece | Kol | Acemi: bina can kaybı | Lideri düşen koşu | Temizlenen gece | Süre | Bot: bina can kaybı |
|---|---|---|---|---|---|---|
| 10. (39) | şimdiki | 2246 | 8'de 1 | 0 | 90 sn | 357 |
| 10. | Brute tavanı 0,18 | 2400 | 2 | 0 | 90 sn | ölçülmedi |
| 10. | Brute tavanı 0,12 | 1353 (8 çiftin 8'inde azaldı) | 2 | 3 | 74 sn | 345 |
| 10. | Spitter tavanı 0,12 | 2121 | 2 | 1 | 89 sn | 414 |
| 15. (56) | şimdiki | 3457 | 8'de 6 | 1 | 76 sn | 700 (45 zombi) |
| 15. | Brute tavanı 0,18 | 2375 | 2 | 4 | 63 sn | ölçülmedi |
| 15. | Brute tavanı 0,12 | 1580 (8'de 8) | 2 | 6 | 44 sn | 434 |
| 15. | Spitter tavanı 0,12 | 2698 (8'de 7) | 4 | 3 | 67 sn | 746 |

- 15. gecenin büyük dalgasında acemiye 14 Brute geliyor; finalde 7. Brute tavanı 0,18 (10 Brute) lider düşmesini belirgin azaltıyor ve geceyi boşaltmıyor; 0,12 geceyi 44 sn'ye indiriyor.
- 10. gece için değişiklik gerekmiyor: acemide lider 8 koşunun 1'inde düşüyor, bot için tehdit değil.
- Tavan bütün gecelere uygulanır; 16-19. geceler bu ayarla ölçülmedi.

### Bağımsız doğrulama ve karar 117
- Denek 0 gecesi (14.) ve ertesi gece Aşama 4 kodunda hafifledi: baştan koşularda bina hasarı 2785 → 1582 (oran 0,57, p=0,012) ve 967 → 690 (0,71, p=0,14); eşli ölçümde 0,82 [0,58-1,13] ve 0,83 [0,64-1,06], yani kesin değil. 20. gece ve final değişmedi. Yukarıdaki "belirgin kolaylaşma yok" cümlesi bu iki gece için geçerli değildir; nedeni ayrılmadı.
- "17. gecede yaralanan asker arttı" bulgusu bağımsız ölçümde yinelenmedi (24 çift: 2,38'e karşı 2,42); büyük olasılıkla rastlantı.
- Büyük ikmal kapalıyken (destek=0) 12-18. gün depo doluluğu Aşama 3 düzeyinde (0,91 / 0,90 / 0,86): ölçüt 6 yalnız büyük ikmali her gün ödeyen oyuncu için sağlanıyor; +%5 asker hasarının etkisi eşli gecelerde ölçülemedi.
- Karar 117 ölçümleri (doğrulamanın kayıtları, acemi sürücü, kol başına tek koşu): Y8, S5, Y1'de yolda sabahlayan lider eve çağrıldı ve Karargâh ayakta kaldı (önce üçünde yıkılmıştı); Y4'te lider beş gün evde tutuldu, Karargâh 15. gece yine yıkıldı (önce 14. gece); 16. gün kaydında final 17. geceye, liderin evde olduğu geceye kaydı ve kazanıldı. 117'den sonra baştan sona: ekonomi botu 3 koşunun 3'ünde kazandı (final 20-21. gece, 60 zombi, betik hatası yok); acemi sürücü 3 koşuda (17 gece) Karargâh'ı hiç hasar almadan korudu, ilk gece 25 sn, ilk üç gün 7 gösterge, 3. geceye kadar işsiz aralık 0 sn, altı gecelemenin hiçbirinde lider dışarıda düşmedi, Selim'e ikmal 3/3. Sekizer ve on ikişer koşuluk ölçüm yinelenmedi.

### Ölçülmeyenler
- Bolluk kuralıyla baştan sona koşu (yalnız 10. günden sonrası yinelendi).
- 15. gecede eşli gece (yeterli Aşama 3 kaydı yoktu).
- Keşifte korumanın (karar 114) Şehir ve Sığınak yollarına etkisi; acemi asker toplamadığı için bu koşular görmez.
- Android cihaz.
