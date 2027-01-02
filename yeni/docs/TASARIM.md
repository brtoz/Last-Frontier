# Son Sınır, yeni oyun: beş bölgenin tasarımı

Kullanıcının seçimleri: `docs/KARARLAR.md`, karar 122, 123, 126 ve 128-137. Beş bölgenin planı: `BOLGELER.md`. İlk 17 bölüm ilk üç günü anlatır, 18. bölüm oradan bölgenin sonuna kadarını, 19. bölüm 2. bölgeyi (Hastane), 20. bölüm 3. bölgeyi (Kontrol noktası), 21. bölüm 4. bölgeyi (Sanayi), 22. bölüm 5. bölgeyi (Yer altı) ve iki sonu. Kuralların sayıları `yeni/data/ayar.tres`, bölgeye özgü olanlar (harita, bedel, iş süresi, geceler, sözler) `yeni/data/bolge1.tres` içindedir; açıklamaları yanlarındaki `.gd` dosyasında. Bu belgeyle çelişirse veri dosyası geçerlidir. 10. ve 11. bölümdeki tablolar oyundan önce yapılan küçük bir Python benzetiminin sonucudur, oyunun kendi ölçümü 16. bölümdedir. Uzunluk: rehberi izleyen oyuncuda ilk üç gün yaklaşık 13, bölgenin tamamı 23 dakika.
Birim: 640x360 görüntüde piksel. x=0 karargâhın ortası, + doğu (yuva yanı), - batı (araç yanı).

## 0. Bir bakışta
Lider ıssız yolda yürür, ateş başındaki iki köylüyü bulur, hurdayla bir karargâh kurar. Her gün tek soru vardır: "Elimdeki üç beş hurdayı kişiye mi, alete mi, duvara mı vereyim?" Her gece bu seçim sınanır.

İlk üç günün bütün parçaları:
- **Yapı türü 5:** karargâh, çekiç tezgâhı, silah tezgâhı, duvar, nöbet kulesi.
- **İnsan rolü 3:** aleti olmayan, çekiçli, silahlı. (Ayrıca kampta oturan başıboş.)
- **Zombi türü 2:** yürüyen, koşan (yalnız 3. gece).
- **Dış yer 6:** iki kamp, iki enkaz, araç, yuva.

## 1. Süreler ve tempo
| | Gün (son 30 sn alacakaranlık) | Gece en çok | Gecenin ölçülen süresi (rehberli) |
|---|---|---|---|
| 1 | 225 sn | 75 sn | 57 sn |
| 2 | 180 sn | 95 sn | 73 sn |
| 3 | 165 sn | 105 sn | 90 sn |

- **Erken tan:** son zombi ölünce 8 sn sonra gün doğar (gece en az 45 sn sürer). Böylece boş beklenen gece kalmaz.
- Gündüzler kısalır, çünkü 1. gün öğrenme, sonraki günler karar günüdür. 210 sn'lik 2. ve 3. günde iyi oyuncunun 1-2 dakikası boş geçiyordu.
- Lider yürüyüş 100 px/sn, koşu 165 px/sn (soluk 4 sn, dolması 7 sn). Köylü 70, yakınında zombi varken 110.

## 2. Harita
Toplam genişlik: -2650 ile +2950. Bir ekran 640 px, yani 6,4 sn yürüyüş. Önemli yerler arasında en az 700 px var; arada yalnız orman bulunur.

| x | Ne var | Merkezden yürüyüş | Açıklama |
|---|---|---|---|
| -2300 | **Bozuk araç** ve yanında sandık 2 (6 hurda) | 23 sn | Burnu açık, ön tekeri inik eski minibüs. Kapısında yarısı kazınmış Atlas amblemi (yazı değil, çizim). Onarımı: bölüm 18. |
| -1550 | **Kamp 2**, 1 başıboş | 15,5 sn | Tek çadır, sönük ateş |
| -800 | **Enkaz 1**, 3 katman. Oyun burada başlar | 8 sn | Pas renkli araba; her sökmede bir parçası eksilir |
| -700, -610, -520, -420, -310 | Yolda tek tek 5 hurda | | Oyuncuyu ateşe götüren iz |
| -470 ile +470 | **Yerleşim** (bölüm 3) | 4,7 sn | |
| +1100 | **Kamp 1**, 2 başıboş, sandık 1 (5 hurda, x=1140) | 11 sn | İkisi tek sahne sayılır |
| +1900 | **Enkaz 2**, 4 katman | 19 sn | Yuvaya yakın: zengin ama riskli |
| +2700 | **Zombi yuvası** | 27 sn | Çökmüş kanal ağzı. Gündüz 2 zombi önünde durur, 200 px'ten uzaklaşmaz. Baskınla yok edilir: bölüm 18. |

Kurallar:
- Yerleşim dışında bir ekranda bir ilgi noktası olur. Aralara yalnız ağaç, eğrelti, sis gelir; tabela, fıçı, kutu konmaz.
- **Günlük üç parça:** her sabah ormana tek tek 3 hurda düşer. Yerler: -1250, -1050, -600, -480, 500, 620, 760, 1450 (içinden rastgele üçü).
- Harita ucu duvar değildir: orman sıklaşır, sis kapanır, lider yavaşlayıp durur.

## 3. Yerleşim ve yapı zinciri
Bir yer ancak sırası gelince görünür: yerde iki kazık ve ip. Ödeme yuvaları yalnız lider 48 px yaklaşınca belirir. Yakında iki yer varsa en yakını seçilir, iki yuva hiç birlikte görünmez.

| Yapı | x | Yuva | Ne zaman açılır | Kim, kaç sn | Ne sağlar, nasıl görünür |
|---|---|---|---|---|---|
| **Karargâh 0** | 0 | | Baştan var | | Dikmeler, yarım çatı makası, üç sıra tomruk; önünde ateş (x=-100), iki çadır |
| **Karargâh 1** | 0 | 3 | Baştan | 2 köylü elle, 10 sn | Kütük kulübe, bacası tüter. İki tezgâh yeri açılır. Sabah geliri 3 |
| **Çekiç tezgâhı** | +140 | 2 | Karargâh 1 | elle, 4 sn | Çekiç satar. Doğu duvarının yerini açar |
| **Silah tezgâhı** | -170 | 3 | Karargâh 1 | elle, 4 sn | Silah satar. Batı duvarının yerini açar |
| **İç duvar** | ±280 | 3 | Kendi yanındaki tezgâh ve bir çekiçli | çekiçli, 8 sn | Halatla bağlı kazık duvar, dayanım 30. Karargâh 2 varken 6 hurdayla taş temelli olur (çekiçli, 12 sn), dayanım 60 |
| **Karargâh 2** | 0 | 7 | İki tezgâh ve en az bir duvar | çekiçli, 20 sn | Aynı tomruk evin büyümüşü: taş alt kat, dik çatı, taş baca, Ece'nin anteni; çadırlar kalkar, kapıda iki fener yanar. Sabah geliri 5. Kule ve ağaç işini açar |
| **Nöbet kulesi** | ±215 | 5 | Karargâh 2 | çekiçli, 12 sn | Bir silahlı kendiliğinden çıkar: menzil 190 yerine 260, vurulamaz |
| **Ağaç kesimi** | ±350, ±410 | 1 | Karargâh 2 | çekiçli, 5 sn | Alan açılır, orman gerçekten geri çekilir |
| **Dış duvar** | ±470 | 6 | O yandaki iki ağaç kesilince | çekiçli, 14 sn | Taş ayaklı, demir kuşaklı yüksek kazık duvar, dayanım 60 |

- Karargâh ve iki tezgâhı eli boş köylüler de kurar. Böylece "çekiç almak için çekiçli gerekir" kilidi oluşmaz.
- Çekiçli yokken çekiç isteyen yerler (duvar, sökme, ağaç) hiç yuva göstermez. Oyuncu işe yaramayacak yere para gömemez.
- Enkazın bir katmanı 8 sn'de sökülür. Bir enkazda aynı anda bir katman ödenebilir.
- İki çekiçli aynı işte çalışırsa süre yarıya iner.
- Hasarlı duvarı çekiçliler sabah parasız onarır. Yıkılan duvarın yeri yeniden açılır, bedel yine tamdır.
- Karargâh dayanımı 60, Karargâh 2 ile 90. Her sabah yalnız 25 toparlar: kötü geçen gecenin izi kalır.
- Kesilebilecek ağacın önünde de kazık ve ip durur; süs ağacından böyle ayrılır.

**Diğer bedeller:** başıboş 1, çekiç 2, silah 3, enkaz katmanı 1 (karşılığı 4 hurda).

**Çizimler:** eski oyundan gelenler ve yeni üretilenler `yeni/tools/art/cizim.py` içinde listelidir; köylü ve Ece `karakter.sh` ile üretilir. Kök `assets/` değişmez.

## 4. İnsanlar
```
başıboş (kampta oturur) --1 hurda--> aletsiz --tezgâhtaki çekiç--> çekiçli
        ^                              |------tezgâhtaki silah--> silahlı
        |---- aletliye zombi vurur: alet yere düşer, kişi kampa kaçar
```
- **Aletsiz:** yerleşime yürür, ateş başında durur. Tezgâhta ya da yerde alet varsa gidip kendisi alır. Zombi ona dokunmaz, yalnız kovalar.
- **Çekiçli:** en yakın ödenmiş işe gider, önce doğu duvarı. Enkaza, alacakaranlıktan önce varıp iş bitirecek kadar vakit varsa gider. Söktüğünü cebinde taşır.
- **Silahlı:** gündüz duvarın 50 px önünde nöbet tutar. Kendi yanında ±1000 içinde gezen zombi varsa üstüne yürür, 190 px'ten vurur, hurdasını cebine koyar. Cebinde 4 olunca duvarın içine döner. Gece en dıştaki sağlam duvarın arkasına geçer. İlk silahlı doğuya, ikincisi batıya, böyle sırayla.
- **Cepten verme:** lider 45 px yaklaşınca kişi cebindekini atar. Düğme gerekmez.
- **Alet düşünce** kaybolmaz. Ertesi gün bir aletsiz yerden alır. Kayıp yalnız 1 hurda ve yürüyüştür.
- **Gece:** aletsizler ve çekiçliler alacakaranlığın son 20 sn'sinde karargâha girer.
- **Yeni gelenler:** nüfus 7'nin altındaysa ya da iki kamp da boşsa sabah bir kampa bir başıboş gelir (sırayla doğu, batı; kampta en çok 2, nüfus en çok 10). 3. günden sonra yerleşimde 5'ten az kişi varsa kamptakilerden biri sabah doğu duvarının dışına (x=580) gelip oturur; yine 1 hurda ister. Yerleşimde hiç kimse kalmadıysa sabah bir kişi parasız kendiliğinden gelir.

Zombi vuruşundan önce 0,5 sn hazırlanır. Yanından geçen kişi vurulmaz, duran vurulur.

## 5. Lider, silah, çanta
- **Çanta:** 20 hurda. Üst sol köşede çizili bez çanta; parça parça dolar. Taşan ayak ucuna düşer.
- **Silah:** yalnız dururken ateş eder. 18 mermi, 1 sn'de bir atış, isabet %80, menzil 170. Karargâha 90 px yakınken 8 sn'de dolar; 220 px içinde zombi varken dolma 80 sn'ye uzar. Böylece kapıda durup sınırsız ateş edilemez.
- **Mermi işareti:** 5 ve altında liderin belindeki şarjör ışığı söner; bitince lider boş tetik sesi çıkarır ve silahı omzuna asar.
- **Vurulunca:** 5 hurda saçılır (azsa hepsi), 1,5 sn dokunulmaz. Saçılan hurda ertesi akşama kadar yerde kalır.
- **Çanta boşken vurulursa** düşer, 4 sn sonra karargâhta kalkar.

## 6. Kontrol ve ödeme düğmesi
**Seçim: sağ altta tek yuvarlak düğme.** Görünen çap 64 px, dokunma alanı 84 px (6,5 inç telefonda yaklaşık 12 ve 16 mm). Üstünde yalnız hurda simgesi var.

| Seçenek | Neden seçildi / seçilmedi |
|---|---|
| **Köşe düğmesi (seçildi)** | Basılı tutmanın ne yaptığı açık. Başparmağın doğal yerinde. Yanlışlıkla ödeme olmaz. |
| Aşağı kaydırma | Basılı duran yürüyüş parmağı kayınca yanlış ödeme olur. Oyunun bunu yazıyla öğretmesi gerekir. |
| Yere dokunma | Yürüyüş alanıyla çakışır. |

- Önünde ödenecek yer varken düğme alanı yürüyüşe sayılmaz. Parmağın işi basıldığı an belirlenir, yürüyen parmak ödemeye dönmez. Düğmeye basılıyken lider durur (ödeme yürüyüşten önce gelir).
- Önünde ödenecek yer yokken düğme soluktur; orası da ekranın sağ yarısı gibi sağa yürütür.
- Lider, yuva sayısını dolduramıyorsa da deneyebilir; hurdalar düşer, geri alınır. Kayıp olmaz.
- **Ödeme hızı:** ilk hurda 0,35 sn, sonrakiler 0,18 sn arayla. 3 yuva 0,7 sn, 7 yuva 1,4 sn.
- **Dokunuş karşılıksız kalmaz:** düğmeye basılınca ilk hurda hemen elden kalkar; 0,35 sn dolmadan bırakılırsa geri iner ve çanta eksilmez. Böylece basılı tutmak gerektiği görülür, yanlışlıkla ödeme olmaz.
- **Yarım ödeme yuvada kalmaz:** bırakıp yürüyenin ya da vurulanın havadaki hurdası da yere düşer.
- **Yürüme:** ekranın sol ya da sağ yarısına basılı tut. **Koşu:** aynı yana 0,3 sn içinde iki kez dokunup tut.
- **Duraklat:** sağ üstte 28 px, dokunma alanı 48 px.
- **Klavye:** A/D ya da ok tuşları, Shift koşu, S ya da boşluk öde, Esc duraklat.

## 7. İlk 5 dakika (rehberi izleyen oyuncu)
Dakikalar benzetimdeki örnek koşudan yuvarlandı. Oyuncu koşmuyor, haritayı bilmiyor, her karardan önce 0,5-1,8 sn düşünüyor.

| Süre | Ne olur | Çanta |
|---|---|---|
| 0:00 | Kararan orman yolu, enkaz arabanın yanı. Ece fenerle 90 px önde durur, döner: *"Ateş yakmışlar. Gel."* Yürümeye başlar. | 0 |
| 0:01-0:06 | Yolda beş parça hurda; üstünden geçince çantaya zıplar. | 5 |
| 0:09 | Ateş, iki köylü, yarım iskele. Ece iskelenin önünde fenerini kaldırır. Üç yuva belirir, düğme nefes alır gibi parlar. *"Üç parça yeter. Basılı tut."* | 5 |
| 0:13 | **İlk ödeme.** Köylüler kalkıp çalışır. | 2 |
| 0:24 | Kulübe biter, bacası tüter. İki yanda kazıklar belirir. | 2 |
| 0:27 | Çekiç tezgâhı ödenir. Ece doğuya yürümeye başlar. | 0 |
| 0:40 | Kamp 1. Sandık kendiliğinden açılır. Ece ateşin başında durur: *"Aç bunlar. Biri bile gelse yeter."* | 5 |
| 0:52-1:03 | Oyuncu ya hemen birini işe alır ya da dönüp çekiç alır. **İlk çekiçli yaklaşık 0:55, ilk kişi yaklaşık 1:03.** | 2-3 |
| 1:23 | Enkaz 1: yuva bu kez belirir (artık çekiçli var). Çekiçli gidip söker. | 1 |
| 1:44 | 2. kişi. 5 parça hurda çekiçlinin cebinde. | 0 |
| 1:50 | Doğuda ilk gezen zombi (yavaş, tek). Lider durunca ateş eder: dururken ateş kuralı burada öğrenilir. | |
| 2:21-2:34 | Enkaza ikinci sökme, sonra **doğu duvarı** ödenir. Ece bu sırada duvar yerinin yanında bekler. | 1 |
| 3:05 | **Duvar biter.** | 7 |
| 3:15 | Alacakaranlık. Kargalar kalkar, müzik incelir. Ece ateşe döner: *"Hava kararıyor. Ateşten ayrılma."* | 6 |
| 3:28 | Silah tezgâhı ödenir (sabah kurulur). | 3 |
| 3:45 | Gece. 25 sn sessizlik, sonra doğudan tek hışırtı. | 3 |
| 4:15-4:35 | İki zombi, yaklaşık 20 sn arayla duvara vurur. Lider durup ateş eder. | |
| 4:43 | **Gün doğar.** Karargâhın önünde 3, duvarın dibinde 2, ormanda 3 hurda. | |
| 5:00 | İlk silahlı ya da Karargâh 2: ilk gerçek seçim. | 5-8 |

## 8. Ece'nin ilk cümleleri (6)
| # | Ne zaman | Cümle |
|---|---|---|
| 1 | Açılış | "Ateş yakmışlar. Gel." |
| 2 | İskelenin önünde, ilk kez | "Üç parça yeter. Basılı tut." |
| 3 | Kamp 1'e ilk varış | "Aç bunlar. Biri bile gelse yeter." |
| 4 | 1. günün alacakaranlığı | "Hava kararıyor. Ateşten ayrılma." |
| 5 | Bozuk araca ilk varış | "Bu yürürse buradan çıkarız." |
| 6 | 4. günün sabahı, oyun durmadan | "Duydun mu? Yolun sonunda biri var." |

- Ece ekranda değilse söz liderin üstünde, telsiz işaretiyle çıkar.
- Balon Ece'nin üstünde 3 sn durur, oyun sürer. Koşul oluşmazsa cümle hiç söylenmez. İş zaten yapıldıysa atlanır (2 ve 3 için).
- **Yol gösterme:** Ece 90 px önde yürür. Lider 220 px'ten fazla geride kalırsa durur, döner, fenerini kaldırır. Lider başka yere giderse peşine düşmez, son hedefte bekler; 20 sn sonra ateşe döner. Durduğu yer ödenecek yerin 26 px ötesidir: arkasından gelen lider yuvaların tam önünde kalır. Enkazda, sökülen hurda lidere geçene dek bekler.
- **Sıra:** iskele, kamp 1, enkaz 1, doğu duvarı yeri, ateş. 2. günden sonra ateş başında oturur; parası yeten işe günde bir kez sözsüz yürür (kampta bekleyen, silah tezgâhı, direk, araç), gece karargâhın kapısında fener tutar. Vurulmaz, dövüşmez, alet almaz.

## 9. Geceler
Zombiler ±1200'den, ağaçların arasından çıkar (lider oradaysa ondan en az 500 px uzaktan). Duvara varış 24 sn, koşan 12 sn sürer.

| Gece | Doğu | Batı | Toplam | Fark |
|---|---|---|---|---|
| 1 | 2 | 0 | **2** | Ne duvar ne silahlı varsa yalnız 1 |
| 2 | 5 | 3 | **8** | İlk kez iki yan |
| 3 | 7 (2'si koşan) | 6 (2'si koşan) | **13** | Koşan ilk kez gelir; dalga 66 sn'ye yayılır |

Çıkış saniyeleri (D doğu, B batı, k koşan):
- 1: D4, D24
- 2: D3, D10, B16, D24, B30, D36, D42, B46
- 3: D3, B11, D16, Dk20, B24, B30, Bk35, D38, Dk45, B48, D53, B58, Bk66

| | Dayanım (isabet) | Hız | Vuruş |
|---|---|---|---|
| Yürüyen | 4 | 38 | 1,2 sn'de 1 hasar |
| Koşan | 2 | 75 | 1,2 sn'de 1 hasar |
| Gündüz gezeni | 2 | 30 | lidere ve aletliye |

- **Silahlı:** 1,2 sn'de bir atış, isabet %65, menzil 190.
- **Gündüz gezenleri:** 1. gün 110. sn doğu, 165. sn batı. 2. gün 20, 60, 100, 140. sn ve 3. gün 15, 45, 85, 120. sn, sırayla doğu ve batı. ±900'den çıkar, ±620'ye gelir, orada dolanır; kendiliğinden duvara saldırmaz.
- **Ganimet:** gündüz gezeni 2, gece zombisi 1 hurda.
- Güneş doğunca kalan zombiler geldikleri yöne kaçıp siste kaybolur.

## 10. Hurda defteri
Her satır 300 koşunun ortalaması. "Elde", gece başında çantada ve ceplerde olan. Gelir ve gider, o günün gecesini de kapsar.

**İyi oyuncu** (haritayı bilir, koşar, hiç duraksamaz)
| Gün | Gelir | Nereden | Gider | Nereye | Elde | Silahlı / çekiçli / kişi |
|---|---|---|---|---|---|---|
| 1 | 32,6 | yol 5, sandık 11, sökme 13,3, av 3,3 | 31,3 | karargâh 1: 3, tezgâhlar 5, kişi 3, çekiç 4, silah 3, enkaz 4,7, duvar 4, karargâh 2: 4,6 | 1,3 | 1 / 2 / 5 |
| 2 | 29,7 | sabah 3, yerde 3, gece 2, sökme 13,9, av 7,8 | 27,9 | silah 9, kule 7,4, karargâh 2: 2,4, ağaç 3,5, duvar 2,9, diğer 2,7 | 3,2 | 4 / 2 / 6 |
| 3 | 28,7 | sabah 5, yerde 3, gece 6, sökme 6,7, av 8 | 19,0 | dış duvar 11,1, silah 3, kule 2,6, diğer 2,3 | 12,9 | 5 / 2 / 7 |

**Rehberi izleyen ilk oyuncu** (haritayı bilmez, koşmaz, düşünür)
| Gün | Gelir | Gider | Elde | Silahlı / çekiçli / kişi |
|---|---|---|---|---|
| 1 | 21,2 | 20,0 | 3,9 | 0 / 1 / 4,8 |
| 2 | 28,3 | 27,5 | 9,6 | 1,9 / 2 / 6 |
| 3 | 27,6 | 20,5 | 9,2 | 5 / 2 / 7 |

**Acemi** (gördüğü ve parası yettiği rastgele şeye harcar, bazen amaçsız gezer, geç döner)
| Gün | Gelir | Gider | Elde | Silahlı / çekiçli / kişi | Duvarı olan koşu |
|---|---|---|---|---|---|
| 1 | 16,7 | 15,4 | 1,8 | 0,6 / 1,1 / 4,2 | %6 |
| 2 | 23,0 | 20,1 | 6,9 | 1,7 / 2,8 / 5,4 | %86 |
| 3 | 26,7 | 18,7 | 13,8 | 2,4 / 3,6 / 6,2 | %98 |

Haritadaki tüm işlerin toplamı (yapı 47, 7 kişilik nüfus ve aletleri 24, enkaz 7) 78 hurda. Üç günde kusursuz oyuncu 78 harcayıp hepsini ancak yetiştiriyor; rehberi izleyen 68, acemi 54 harcıyor. Yani ilk oynayan her şeyi alamaz, seçmek zorunda kalır.

## 11. Sınamanın sonucu
| Oyuncu | Kaybeden | İlk ödeme | İlk kişi | İlk duvar | En kötü karargâh (60 üstünden, gece 1 / 2 / 3) |
|---|---|---|---|---|---|
| Rehberi izleyen | 0 / 300 | 14 sn | 1:04 | 3:07 | 60 / 53 / 60 |
| İyi | 0 / 300 | 7 sn | 0:16 | 2:44 | 60 / 60 / 60 |
| Acemi | 3 / 300 (hepsi 3. gece) | 35 sn | 0:59 | 5:41 | 55 / 43 / 6 |
| Hiçbir şey yapmayan | 190 / 300 (178'i 2. gece) | | | | 28 / 5 / 4 |
| En kötü sabah (aşağıda) | 0 / 300 | | | | |

İlk ödeme, kişi ve duvar süreleri orta değerdir. Son sütun ayakta kalan koşulardaki en düşük değerdir.

**Benzetimin bulup düzelttirdiği tıkanmalar**
1. **Ölüm döngüsü:** gündüz gezeni kamptan gelen aletsizi yakalıyordu. Oyuncu aynı kişiyi defalarca yeniden alıyordu (koşu başına 14 kayıp). Çözüm: aletsize dokunulmaz, kaçan hızlanır, vuruş 0,5 sn hazırlık ister, düşen alet yerde kalır.
2. **Para var, insan yok:** kimse kalmamışken son 3 hurda silah tezgâhına gidince 163 sn yapacak iş kalmıyordu. Çözüm: günlük üç parça ve kimse yoksa parasız gelen kişi.
3. **Boş gündüz:** 210 sn'lik günlerde iyi oyuncu 3. gün 112 sn boş kalıyordu. Kısa gün, enkaza eklenen iki katman ve günlük üç parçayla 65 sn'ye indi.
4. **Boş gece:** son zombi ölünce kalan bekleme, erken tan ile kalktı.
5. **Karargâh 2 tuzağı:** duvarsız oyuncu 7 hurdasını buna gömebiliyordu. Artık en az bir duvar ister.

**En kötü sabah denemesi:** 2. gün, çanta boş, tek kişi, yalnız karargâh 1 ve çekiç tezgâhı var, sandık ve enkaz tükenmiş. 300 koşunun hepsi 3. sabahı gördü.

**Kalan zayıf noktalar**
- İyi oyuncu 3. gün yaklaşık 65 sn (en uzun tek aralık 35 sn) harcayacak yer bulamıyor. Bu sürede araca ya da yuvaya bakabilir. İlk oyuncuda bu süre 1 sn.
- En kötü sabahtan başlayan oyuncu 2. gün 131 sn hurda bekliyor. Benzetimdeki oyuncu gezen zombi peşine düşmüyor; gerçek oyuncu dört gezenden 8 hurda çıkarabilir.
- 3. gece iyi oyuncu için kolay (duvar hasarı ortalama 6, karargâh hiç hasar almıyor). Gerçek oyuncu benzetim kadar iyi yerde durmayacağından sayı artırılmadı. Zor gelmezse ilk ayar yeri 3. gece sayısıdır; acemide pay az (en kötü koşuda 6/60).
- Aceminin yalnız %6'sı ilk geceden önce duvar yapıyor, yine de hepsi ilk geceyi atlatıyor. Benzetimdeki acemi Ece'yi izlemiyor.
- Benzetim basittir: sabah onarımı anında sayılır, çizim ve parmak hatası yoktur, yuvanın önündeki iki zombi ve Ece hesaba katılmadı. Sayılar başlangıç değeridir, son sözü telefondaki deneme söyler.

## 12. Işık ve ses
| An | Gökyüzü ve ışık | Ses (eldeki dosya) |
|---|---|---|
| Gündüz | Soluk altın, alçak güneş, ince sis | `amb_forest`, seyrek `music_day` |
| Alacakaranlık (30 sn) | Turuncudan mora; ilk 10 sn'de fenerler tek tek yanar | Kuş sürüsü geçer, kuşlar susar, rüzgâr kalır, müzik söner |
| Gece başı | Lacivert, ay; ışık yalnız ateş, pencere, fener | `sfx_nightfall`, sonra 3 sn sessizlik, `amb_night`, `music_night` |
| Zombi geliyor | Ağaç arasında iki soluk göz, 300 px kala siluet | O yandan gelen hışırtı ve inilti (sağ/sol ayrı duyulur) |
| Duvara vuruş | Toz, tahta titrer; dayanım yarının altında çatlak kare | `sfx_melee_hit` |
| Gün doğumu | Ufuktan 6 sn'de yayılan ışık | `sfx_dawn`, kuşlar döner |
| Hurda alma / ödeme | Parça yay çizerek uçar | `sfx_gather_metal`; yuva doldukça tonu yükselir |
| Eksik ödeme | Hurdalar düşüp seker | Aynı ses, alçalan ton |
| İş bitişi | Kısa toz, yapı bir kez esner | `sfx_hammer_a/b`, sonunda `sfx_build_done` |
| Adım | | `sfx_step`, `sfx_step_b` |

Kamera lideri yumuşak izler, gidilen yöne 70 px (koşarken 96) bakar; dönüşte yaklaşık 0,6 sn'de yer değiştirir. Lidere göre tam piksel durur, çizim titremez. Ödeme sırasında durur.

## 13. Kaybetme, kapanış, kayıt
- **Kaybetme (karar 128 ve 137):** karargâh yıkılınca oyuncu o bölgeye **varış anından** yeniden başlar: aynı kişiler ve roller, aynı çanta, aynı yoldaşlar ve öğrenilenler. 1. bölgede bu, oyunun başıdır. İki yerde daha yakından başlar:
  - **1. bölgede 4. günün sabahından sonra** kaybeden, **4. günün sabahından** (`Bolge.donus_gunu`). İlk üç gecede kaybeden baştan.
  - **Yayın sonunun son gecesini** kaybeden, **seçimden hemen önceden**; öteki sonu da seçebilir. Son görmemiş oyuncu 5. bölgenin öteki gecelerinde kaybederse varıştan başlar; bir sonu gören her kayıptan sonra seçime döner.
  Fenerler söner, ekran kararır, "Işık söndü." yazar; tek seçenek **Yeniden**, tek dokunuştur.
- **Varış durumu** bölge açılırken belirlenir ve bölge boyunca değişmez (`varis`). **Dönüş anı** (`donus`) 4. sabahın ya da seçimin tam kaydıdır. 4. sabah bir kez alınır, sonra hiç değişmez. Seçim ödeme tamamlanınca alınır, bedel çantada sayılır ve akşama en az 40 saniye bırakılır; saat günde yalnız bir kez geri alınır. Saat o gün geri alınmadıysa aynı gün yeniden ödeyen hep son ödemesine döner, hazırlığı durur; geri alındıysa akşamın ucunda bir daha ödeyen eldeki ana döner. Dönüş anından sonra biriken hiçbir şey ona girmez, yani kaybederek kaynak çoğaltılamaz.
- **Bozulmaya karşı:** ikisi de ana kaydın içindedir ve yanındaki ayrı dosyaya (`kayit.json.varis`) ana kayıtla birlikte yazılır: dönüş anı varsa o, yoksa varış. Ana kayıt okunamazsa oyun oradan açılır. Dönüş kaydı kendini de taşır; oradan açılıp yeniden kaybeden aynı ana döner.
- **Kayıp ekranında kapatılırsa:** karargâh yıkıldığı an ana kayda başlanacak an yazılır; Devam oradan açar.
- **Eski kayıtlar (2.0.0-2.2.0)** varış durumu taşımaz. 1. bölgedeyse varış oyunun başıdır. 2. bölgedeyse kayıttaki "gelen" sayısı kadar kişi (önce silahlılar), 10 hurda (`varis_canta`) ve yalnız önceki bölgelerden gelenler sayılır; Leyla ve revir yeniden bulunur. Bölge başında yazılmış giriş kaydı zaten tamdır.
- **4. sabahı kayıtlı olmayan 1. bölge kaydı (2.0.0-2.5.0, 4. gün ve sonrası):** o sabah geri kurulamaz. Gündüz açılan kayıtta **açıldığı an** dönüş anı olur (kayıtların çoğu zaten sabah yazılır); gece açılanda sonraki ilk sabah. O sabaha varmadan kaybeden baştan başlar: kaybedilmiş bir gecenin ortası dönüş anı yapılmaz.
- **2.5.0'ın 5. bölge kaydı** seçimi üçüncü dosyada tutuyordu (`kayit.json.secim`); açılırken oradan alınır, artık yazılmaz. Bir son görmüş oyuncunun ana kaydı bozuksa oyun varıştan açılır, ama o dosya yine sayılır: kaybeden seçime döner. O dosya yoksa kaybeden varıştan başlar.
- **Kapanış:** 3. günün sabahında oyun durmaz. Bölge araçla biter: bölüm 18. Son bölgenin araçsız iki sonu: bölüm 22.
- **Kayıt:** her sabah ve uygulama arka plana alınınca. Tek kayıt dosyası. Lider düşmüşken kaydedilirse karargâhta kalkar. Ses seçimi ayrı dosyadadır.
- **Açılış ekranı:** gece ormanı, tek fener. **Devam** (kayıt varsa) ve **Yeni**. Kayıt varken Yeni ilk dokunuşta "Emin misin?" olur; onaylanınca varış ve dönüş anı dahil her şey silinir.

## 14. Yapım kuralları
- Yazılar yalnız: bölge başına en çok 10 cümle, açılış, duraklat, kaybetme, kapanış. Başka hiçbir yerde yazı, sayı, ok yok.
- Sayılar iki veri dosyasında durur (kurallar ve bölge), kod içine dağılmaz.
- Bir kişinin tek hedefi olur. Gece olunca enkazdaki çekiçli işi yarım bırakıp döner; ödenen sökme hakkı durur, ertesi gün sürer.
- Aynı anda en çok bir ödeme yeri etkindir: lidere en yakın olan.

## 15. Kararlar ve bekleyenler
- Karargâh yıkılınca bölge varıştan yeniden başlar; 1. bölgede 4. günden sonra 4. sabahtan, son gecede seçimden: bölüm 13.
- Vurulan kişi ölmez: aletini düşürür, kampa kaçar, 1 hurdayla geri alınır. Revir varsa ve yatağı boşsa revire gider: bölüm 19.

## 16. İlk üç günün ölçümü
Bu tablo 3 günlük denemenin (2.0.0) ölçümüdür; bölgenin tamamı 18. bölümdedir.

Ölçen: `tests/surucu`. Sürücü dünyaya bakar ama yalnız dokunarak oynar (bir yürüme parmağı, bir öde parmağı). Sayılar oyunun kendisindendir: acemi 60 koşu (tohum 101-130, 201-230), ötekiler 12'şer (101-112). 10. ve 11. bölümün tabloları bundan öncesinindir.

| Sürücü | Ne yapar | Üç günü bitiren |
|---|---|---|
| iyi | haritayı bilir, koşar, sırayla harcar | 12/12 |
| izci | haritayı bilmez, 1. gün Ece'nin arkasında durur, yuva çıkınca öder | 12/12 |
| acemi | Ece'ye bakmaz, rastgele harcar, bazen durur, geç döner | 53/60 |
| k1 | yalnız karargâhı kurar, kapıda durur | 0/12 |
| merkez | hiç harcamaz, kapıda durup ateş eder | 3/12 |
| hic | hiçbir şeye dokunmaz | 0/12 |

| | iyi | izci | acemi (ortanca / en geç) |
|---|---|---|---|
| İlk ödeme | 6 sn | 9 sn | 51 / 121 sn |
| İlk kişi | 16 sn | 33 sn | 141 / 660 sn (49/60 koşuda) |
| İlk duvar | 171 sn | 109 sn | 306 / 649 sn (56/60 koşuda) |
| Gece başında çanta, 1. / 2. / 3. gece (ortanca) | 1 / 0 / 2 | 2 / 7 / 4 | 1 / 9 / 10 |
| Gündüz harcayacak yer bulamadığı süre, 1. / 2. / 3. gün | 21 / 33 / 53 sn | 8 / 0 / 4 sn | 7 / 0 / 0 sn |

- Birinci geceyi herkes atlatır. Harcamayan oyuncu üçüncü gece kaybeder: hurda harcamanın karşılığı vardır.
- Aceminin kayıpları üçüncü gecedir. Ortak yanları: herkesi çekiçli yapmış, hiç silahlı almamıştır.
- İyi oyuncu üç gecede de karargâhına hasar aldırmaz. Telefonda da kolay gelirse ilk ayar yeri `bolge1.tres` içindeki `dalgalar`.
- Sürücü ekranı görmez, dünyanın verisini okur. "Oyuncu ne yapacağını anlıyor mu?" sorusunu telefondaki deneme cevaplar.

Komutlar:
- `yeni/tools/check.sh`: içe aktarma, açılış, birim testleri (dört parça) ve üç sürücü yan yana, dört bölgenin sonuna kadar (4 çekirdekte yaklaşık 2 dakika; aynı makinede ölçülen eski denetimden 10-15 sn uzun). İyi sürücü 1. bölgeden 2.'ye, acemi 2.'den 3.'ye, izci 3.'den 4.'ye kesintisiz geçer; 2. ve 4. bölge tek başına da oynanır.
- `godot --headless --fixed-fps 60 --path yeni res://tests/surucu/surucu.tscn -- tip=acemi tohum=7 iz=1`: tek koşu, her kararı yazar. `bolge=2 giris=silah,cekic canta=10` doğrudan 2. bölgeden başlatır (`bolge=4` 4.'den, Leyla, Kemal, revir ve projektörle), `son=1` 1. bölgenin sonunda durdurur. `foto=<klasör> her=8` pencereli koşuda ekran görüntüsü alır.

- `yeni/tools/export_apk.sh [çıktı.apk]`: telefonda denemek için debug imzalı APK. Paket adı `com.sonsinir.yeni`, eski oyunun yanına kurulur. `TEST=1` ile çantası hep dolu test paketi (`com.sonsinir.yeni.test`) çıkar; vurulan lider hurda saçar ama çantası boşalmadığı için düşmez.

## 17. Görünüş dili
Çizimleri üreten: `tools/art/cizim.py` ve `tools/art/yerlesim.py`. Bakmak için: `godot --path yeni res://tests/foto/foto.tscn -- cikti=<klasör> [sahne=gece,yuva] [olc=1]` (46 an ve ara kareler; `olc=1` kare süresini de yazar).

- **Boşluk:** ön ağaçlar ikili üçlü kümelerdir, kümeler arası 380-640 px. Arkadaki orman sırası 2048 px'te bir ağaçlık, bir açıklıktır; açıklık yerleşimin, aracın ve yuvanın arkasına düşer. Elektrik hattı, direk, tel, çit ve ön plandaki tümsek yoktur. Ön plan otları zemin çizgisini aşmaz.
- **Tek ahşap dili:** kulübe, büyük ev, tezgâh ve duvar aynı yuvarlak tomruk ve sivri kazıktır.
- **Işık:** lamba sarısı yalnız yanan yerde ve gece görünür; gündüz camlar koyudur. Büyük ışıklar (ateş, kapı feneri, Ece'nin feneri) zemini de aydınlatır, küçükler yalnız kişileri.
- **Hava:** yer sisi sabah kalın, öğlen incedir. Yuvaya yaklaştıkça pus soğur, kuş sesi yerini rüzgâra bırakır.
- **Hurda:** dişli, somun, bükük boru. Yerde ara ara parlar, sekerken ses çıkarır. Çanta ağzı açık bir torbadır, hurda ağzından yığılır.
- **Yaşam:** düşen yaprak, eşinen ve ürküp kalkan kuşlar, akşam geçen sürü, ateşin kıvılcımı. Hiçbiri kurala karışmaz.
- **Üst üste binme:** yan yana duranların yalnız çizimi 20 px (zombiler 18 px) aralanır; kurallar gerçek yeri kullanır. Duran lider ve arabayı iten yerinde kalır, ötekiler onlara yer açar; kişinin ödeme yuvası da çizimiyle kayar. Yan yana yürüyenler ayrı adımda başlar.
- **Söz ve yuva:** konuşma balonu açık ödeme yuvalarının üstüne çıkar, onları örtmez.
- **Ses:** gündüz müziği bir kez çalar, 38 sn susar. Zombi yola çıkınca o yandan çalı hışırtısı gelir.
- **Kare süresi:** yazılım çizicide (llvmpipe, 2 iş parçacığı) eski 1.6.1 24-41 ms, yeni oyun 26-42 ms; ortalamalar aynı (yaklaşık 31 ms). En ağır an gece çatışmasıdır. Duvar fenerleri bu yüzden nokta ışık değil, yalnız hâledir. Bölgenin sonuna kadarki sürüm aynı koşulda 2.0.0 denemesiyle yan yana ölçüldü: ortak 24 anda ortalama 31,1 ms (eski 32,4), baskın anları 38-39 ms, patlamanın en ağır karesi 42 ms; en ağır an hâlâ gece çatışması (41 ms). Telefonda ölçülmedi.

## 18. 3. günden gidişe
**Yol doğuya gidiyor, zombi yuvası yolun üstünde.** Araç batıda bozuk duruyor. Yuva patlayınca hem doğu susar hem yol açılır; araç onarılınca yerleşimin içinden geçip o delikten çıkar. Yeni düğme yoktur: her şey öde düğmesi ve yürümekle olur.

### Ödeme yerleri
| Yer | x | Yuva | Ne zaman görünür | Sonuç |
|---|---|---|---|---|
| **Direk, 1. ödeme: fıçı** | +84 | 8 | Karargâh 2 ve bir çekiçli | Çekiçli 12 sn çalışır; direğin dibinde el arabasında yakıt fıçısı durur |
| **Direk, 2. ödeme: bayrak** | +84 | 4 | Fıçı hazır, en az 3 silahlı ve 1 çekiçli, akşama en az 90 sn | Baskın başlar. Günde bir kez |
| **Fitil** | arabanın yanı | 1 | Araba ağızda, yuva boşaldı, dibinde zombi yok | 5 sn sonra patlar |
| **Araç 1 / 2 / 3** | -2300 | 5 / 8 / 7 | Karargâh 2 ve bir çekiçli, sırayla | Teker, motor, cam: tek çekiçli 16 / 24 / 12 sn |
| **Yolcu** | kişinin başı | 1 | Araç kapıda, yuva yok, gündüz, boş koltuk var | Kişi aletiyle araca yürür ve biner |
| **Kontak** | aracın burnu | 2 | En az bir kişi bindi (ya da yerleşimde kimse yok) | Lider biner, araç gider |

Yuva 48 px'ten ödenir; iki yer bundan ayrılır. Fitilinki 320 px'ten görünür, 120 px'ten ödenir. Kontağınki, boş koltuk varken yalnız sürücü kapısının dibinde (20 px) çıkar.

En çok 3 çekiçli olur; sonra çekiç satılmaz. Nüfus doluyken herkes silahlıysa ve hiç çekiçli yoksa sabah yine bir kişi gelir: iş yapacak biri hep bulunur.

**Direğin dili (yazısız):** yanındaki askıda üç tüfek yeri vardır, silahlı oldukça dolar; üçü dolmadan bayrağın yuvası çıkmaz. Fıçı arabasındaki fener bugün çıkılabilecekse yanar. Akşama 90 sn'den az kaldıysa ya da bugünkü baskın harcandıysa fener söner, bez direkte yarıda durur. Silahlı eksikken Ece sözsüz silah tezgâhına yürür.

### Baskın
1. **Toplanma (en çok 10 sn, herkes yerini alınca biter).** Bayrak çekilir, düdük çalar. Kulesi olan yanın birinci silahlısı kalır; geriye 3'ten az kişi kalıyorsa herkes gider. En yakın çekiçli arabayı iter.
2. **Yürüyüş, 60 px/sn.** Lider 250 px geride kalırsa takım bekler; 25 sn gelmezse döner ve bayrağın hurdası direğin dibine geri konur. Arabanın yanında liderin mermisi dolar.
3. **Yuva uyanır (440 px kala).** Lider arabaya 80 px yaklaşmadan uyanmaz: takım durur, iten dönüp el eder. Sonra içeride gözler yanar, uzun bir inilti duyulur. Batıdan 2 zombi savunmasız yerleşime yürür; çekiçliler ve aletsizler karargâha girer.
4. **Ağızdaki çatışma.** 1,3 sn arayla 8 zombi çıkar (5. günden sonra iki günde bir +1, her üçüncüsü koşan; takımda üçten fazla her silahlı için de +2), artı iki bekçi. Öncü arabanın önünde, ötekiler arkasında 24 px arayla durur; zombi 100 px yaklaşınca öncü de arkaya çekilir; kimse sırasını bozmaz, yürürken de önüne ateş eder. 220 px içinde zombi varken araba durur, yuva boşalmadan 230 px'ten fazla yaklaşmaz. **Fitil ancak yuva boşalınca ödenir**: yuvası uzaktan görünür, iten lidere el eder. Lider yakmazsa 20 sn sonra (hiç hurdası yoksa 12) takım kendisi yakar.
5. **Patlama.** 260 px içindeki her zombi ölür, 160 px içindeki insan vurulmuş sayılır. Kısa bir beyaz, yaklaşık 2 sn sessizlik, sonra ardındaki yol görünür. 8 hurda saçılır.

- **Başarısızlık:** takım yarıdan aza düşerse, lider düşerse ya da araba yoldayken gece basarsa kalanlar eve koşar. Vurulan her zamanki gibi aletini düşürüp kampa kaçar. Fıçı ertesi sabah yine direğin dibindedir, yalnız bayrak yeniden ödenir. Yuvanın ağzında ölenler o gecenin doğu dalgasından düşer. Yuvanın önünde kalan aletleri sabah araba direğin dibine getirir; bekçinin başında durduğu alet, tezgâhtaki satışı kapatmaz.
- **İten vurulursa** en yakın çekiçli, yoksa bir silahlı iter.

- **Uzaktan haber:** karargâha ya da duvara vurulurken lider 700 px'ten uzaktaysa o yandan demire vurma sesi gelir (en çok 6 sn'de bir).

### Yuvadan sonra ve geceler
Doğudan bir daha zombi gelmez, bekçi doğmaz, bütün silahlılar batıya geçer. Batı her gece 3 fazladır; araç kapıda bekliyorsa motor sesi geceye 4 zombi ekler, gündüz de 18 sn'de bir tek yürüyen çeker.

| Gece | Doğu | Batı | Yuva yokken (yalnız batı) |
|---|---|---|---|
| 4 | 7 | 6 | 9 |
| 5 | 8 | 7 | 10 |
| 6 | 9 | 8 | 11 |
| 7 | 10 | 9 | 12 |
| 8 | 16 | 15 | 18 |
| 9 | 22 | 21 | 24 |
| 10 | 28 | 27 | 30 |

Koşan payı 4. gece %30, her gece +4 puan, en çok %50. Sahnede aynı anda en çok 30 zombi olur, fazlası sırada bekler.

### Araç ve gidiş
- **Bekleme az:** sıradaki parçanın parası liderin çantasındaysa ve lider arabaya 400 px yakınsa çekiçliler eve dönmez, başında bekler. Bir parça takılınca lider uzakta olsa da 40 sn beklerler (`arac_bekleme`): iyi sürücünün son parçadan ilk yolcuya beklediği süre 154 sn'den 28 sn'ye indi. Akşam yarım iş kaldıysa geceyi arabada geçirirler (camda loş ışık), sabah oradan başlarlar. Kimse yetişemeyecekse yuva çıkmaz.
- Son parça takılınca çekiçliler araca biner, araç 90 px/sn ile batı kapısına (x=-620) gelir, çekiçliler iner. Yuva duruyorsa orada bekler ve kimse binmez; Ece direğe çağırır.
- Ece ön koltuğa oturur. **Dört koltuk** liderin seçtiği kişilerindir; dolmadan da gidilebilir. Bineni camda görürsünüz. Akşam olursa binenler araçta kalır, sabah sürer.
- **Kontak** olağan bir ödemeye benzemez: ilk hurda düşünce motor hırlar, farlar yanar, kalanlar araca döner; ikincisi 1,3 sn sonra düşer. Düğme bırakılırsa motor susar, hurda geri gelir.
- Kontak ödenince araç yerleşimin içinden doğuya gider, kalanlar el sallar, yol ayrımsız sürer ve ekran kararır. **Geri dönülmez.**
- **Kapanış:** oyun 5. bölgenin iki sonundan biriyle biter (bölüm 22); öncekilerin sonu doğrudan sonraki bölgeye bağlanır. Bu mola sahnesi yalnız verisi olmayan bir bölgeye geçilirse görünür. Yol kenarında akşam; araç, ateş, lider, Ece ve binenler. "Devamı gelecek." Tek seçenek **Baştan**.

### Ece'nin öteki cümleleri (4)
| # | Ne zaman | Cümle |
|---|---|---|
| 7 | Direk ilk göründüğünde | "Hepsi o delikten geliyor. Yol da altında." |
| 8 | Patlamadan 3 sn sonra | "Yol açıldı." |
| 9 | Araca oturunca | "Dört kişilik yer var." |
| 10 | Araç yerleşimden çıkarken | "Ateşi söndürmezler, değil mi?" |

### Görünüş ve ses
Çizimler `tools/art/olaylar.py`, sesler `tools/art/ses.sh` içinde üretilir; hepsi 17. bölümdeki dilledir.

| An | Görünen | Duyulan |
|---|---|---|
| Bayrak | Turuncu bez ipte yükselir; başarısız dönüşte iner, yuva yok olunca tepede kalır | Düdük, bez çırpması |
| Yürüyüş | 24 px arayla sıra, bir atlayarak üç fener; arabada asılı fener, dönen teker | Teker gıcırtısı |
| Yuvaya yaklaşma | Pus koyuldukça fenerler gündüz de yanar | Kuş susar, rüzgâr |
| Yuva uyanır | Gökyüzü ağırlaşır, kemerden toprak dökülür. Altı çift göz yanar; zombi çıktıkça söner, **hepsi sönünce yuva boşalmıştır**. Çıkan karanlıktan ışığa gelir | Uzun uğultu, müzik susar |
| Fitil | Önce iten lidere el sallar. İp uçtan tapaya doğru yanarak kısalır. Lider 700 px içindeyse kamera yuvaya döner: patlama kaçarken de görünür | Cızırtı, her saniye biraz tiz |
| Patlama | Beyaz an, ateş topu, iki yana süren toz, savrulan hurda, 0,6 sn sönen sarsıntı, kuşlar kalkar | Patlama, sonra 1,8 sn sessizlik |
| Sonrası | Duman yükselir; yerde is ve kor, kopmuş kömür gövdeler, 34-60 sn yanan üç küçük alev. Hava 5 sn'de açılır, bir kuş sürüsü geçer | Müzik döner |
| Onarım | İşin parçası arabanın arkasında durur: teker ve kriko, motor ve takım çantası, iki cam. Çekiç kıvılcım çıkarır, kasa titrer. Motor bitince egzoz bir kez öksürür, cam bitince farlar kırpışıp yanar | Takılma sesi, sonunda kalkış |
| Binme | Kişi basamağa çıkar, kasa yaylanır, başı camda yükselir. Ece ile lider ön kabindedir | Kapı |
| Gidiş | Farlar kırpışıp açılır, motor 1,1 sn ısınır, egzoz ve teker tozu | Kapı, motor, iki kısa korna |

**Uygulama simgesi:** ormanda fenerini kaldırmış, turuncu atkılı lider (eski oyunun simgesi çit önünde ateştir). Arka, ön ve tek renk katmanları vardır; `olaylar.simge`.

### Kayıt
- Kayıtta `surum` ve `bolge` alanı vardır (bugün sürüm 3, bölüm 19). 2.0.0 denemesinin kaydı (sürüm 1), "Burada kal" sonrası da dahil, açılır ve oyun oradan sürer.
- Kontak ödenince kayıt **2. bölgeye giriş durumu** olur: `{surum = 2, bolge = 2, giris = {yolcular = [roller], canta, gun, gecen}}`. Eski yerleşim saklanmaz. Her bölge için `data/bolge<no>.tres` ve orada adı geçen çizimler (`ortam` klasörü, ağaçlar, süsler, enkaz, yuva, geçit) gerekir; araç ve yapılar şimdilik ortak çizimdir. Devam bu durumla sıradaki bölgeyi başlatır; dosyası yoksa kapanış sahnesini açar. Enkaz sayısı serbesttir; `test_baska_bolge_acilir` değişik verili bir bölge açar. Yeni kural (revir gibi) yine kod ister.
- Baskın yarıda kapatılırsa takım direğin yanında, bayrağın hurdası yerde, hak geri verilmiş olarak açılır. Yanan fitil patlamış sayılır: 8 hurda yerdedir, bekçi kalmaz, herkes batıyı tutar, "Yol açıldı." söylenir.

### Ölçüm
Aşağıdaki tablo ve maddeler denetimden önceki sürümündür (yayımlanmadı); 2.1.0 denemesinin sayıları bu bölümün sonundadır.

Ölçen `tests/surucu`: iyi ve izci 12'şer koşu (tohum 1-12), acemi 60 (1-60, 14. günde kesilir). Acemi artık 2. günden sonra Ece'nin çağrılarının yarısına uyar.

| Sürücü | Giden | Kaybeden | Gün | Dakika |
|---|---|---|---|---|
| iyi | 12/12 | 0 | 6 | 23 |
| izci | 12/12 | 0 | 6 | 23 |
| acemi | 45/60 | 15 (4'ü 3. gecede ya da öncesinde) | en sık 7-9 | 28 / 33 / 41 (ilk %10 / ortanca / %90) |

- Görünüş turundan sonra yeniden koşuldu (sıra aralığı 20 yerine 24 px): iyi 5/5, izci 5/5, acemi 47/60. Denge aynı kaldı.
- **Baskın:** 5 silahlıyla iyi ve izci 24'te 24 tutturur, kimse düşmez. Acemi 52 baskının 47'sini tutturur, baskın başına 0,4 kişi düşer.
- Fitil ilk hâlinde yuva boşalmadan ödenebiliyordu; araba durmadan ağza varıyor, 53 baskında kimse düşmüyordu. Ayar yeri: `yuva_dalga` ve `yuva_ara`. 12 zombi ve 1,0 sn'de aceminin baskını 18'de 5'e iniyor.
- Aceminin kayıplarında çoğu kez çanta doluydu ama kampta bekleyen 3-4 kişi alınmamıştı; kapının dışına gelen kişi bunun için eklendi (24 koşuda 9 kayıp, 30 koşuda 4'e indi; ardından baskın zorlaştı).
- İyi oyuncu 2. ve 3. gün yaklaşık 40 sn harcayacak yer bulamıyor.
- Sürücü ekranı görmez; anlaşılırlığı ve telefondaki kare süresini gerçek deneme söyler.

**2.1.0 denemesi (denetim düzeltmelerinden sonra, aynı 60 acemi tohumu iki sürümde de koşuldu):**

| Sürücü | Giden, önce | Giden, şimdi | Baskın, şimdi | Son parça ödendi, ilk yolcu bindi |
|---|---|---|---|---|
| iyi | 3/3 | 6/6 | 6/6 | 206 sn yerine 153 sn (85 sn'si gece) |
| izci | 3/3 | 6/6 | 6/6 | 202 sn yerine 60 sn |
| acemi | 47/60 | 39/60 | 45/48 | 317 sn yerine 224 sn (ortanca) |

- **Acemi biraz daha çok kaybediyor.** İlk dört gecenin kaybı aynı (8 ve 9 koşu). Fark, araç kapıda beklerken 8-11. gecelerde: kontak artık kapının dibinde ve 1,3 sn basılı tutarak ödeniyor; bu arada vurulan acemi ödemeyi yarıda bırakıp yeniden dolaşmaya çıkıyor (aynı kayıttan 328 tekrarda etkisi yaklaşık +3 puan kayıp), oyalanan acemi büyüyen gecelere kalıyor. 60 koşuda bu fark rastlantı da olabilir. Telefonda zor gelirse ilk ayar yeri `bolge1.tres` içindeki `motor_ek` (kapıda bekleyen aracın geceye eklediği 4 zombi).
- **Baskında liderin yeri** (4. gün, 40'ar deneme, yuvanın boşaldığı):

| Silahlı | Lider arabanın yanında (40 px) | 75 px geride | Yuva uyanınca 200 px'e çekilirse |
|---|---|---|---|
| 3 | 39 | 38 | 10 (60 kişi kaybı) |
| 4 | 40 | 40 | 19 (68 kişi kaybı) |
| 5 | 40 | 40 | ölçülmedi |

Eski sürümde üç silahlı, lider geride kalınca 12'de 1 başarıyordu ve lider gelmeden yuva uyanıyordu; beş silahlı lider gerideyken de 12'de 12 kazanıyordu.

**4. sabahtan yeniden deneme** (karar 137; `yeniden=8`, 4. gün ve sonrasında kaybeden 32 acemi): 32'si de sonunda yola çıktı. 24'ü ilk yeniden denemede, 4'ü ikincide, 2'si üçüncüde, 2'si dördüncüde. En çok kaybettiren dört sabah (silahlısı olmayan, duvarı bitmemiş, karargâhı 26/90'a inmiş olanlar) on ikişer kez daha denendi: 48'de 30, her biri en az 6 kez bitti. Yani 4. sabahın kendisi kurtarılamaz değildir. Tohumların çoğu önceki ölçümlerde kaybettiği bilinenlerden seçildi; bu yüzden bu sayılar ilk denemenin kayıp oranını göstermez.

## 19. 2. bölge: Hastane
Sayılar ve yerler `data/bolge2.tres`, revirin yatağı ve Tüküren'in ölçüleri `data/ayar.tres` içindedir. Yeni düğme, sayı ya da ok yoktur.

### Bir bakışta
- **Yuva batıda** (x=-2150), araç ve doğu yolu öteki yanda. 1. bölgenin aynası değil: araç **yerleşimin kapısındadır** (x=620), onarmak için uzağa gidilmez.
- Gelen kişi **Leyla**, yenilik **revir**, tehlike **Tüküren**, sonda yuvadan çıkarılan **akü**.
- İnce yağmur, soluk gökyüzü, arkada hastane. Yuva patlayınca yağmur diner, gökyüzü açılır.

### Varış
Araç yolun doğusundan yağmurda gelir, motoru tekler, kapıda buhar çıkarıp durur. Gün işlemez; ilk dokunuş kısaltır. Ece: "Buraya kadarmış." Lider iner, gelenler tek tek arkasından. Ateşin başında bekleyen vardır: yapı yapacak en az iki el ve toplam en az üç kişi olacak kadar. Dört silahlı gelirse iki kişi, tek kişi gelirse iki kişi, kimse gelmezse üç kişi bekler. Varışta kapatılan oyun varışı yeniden oynar.

Çekiçli yokken son iki aletsize tüfek satılmaz, yerdeki tüfeği de almazlar (`el_ayir`); yoksa bölge kilitlenirdi.

### Leyla
1. Ece ilk gün hastaneye yürür: "Hastanede ışık var." Kapı (x=-1480) 2 hurdayla açılır. Batı kampı ve sandık (x=-960, -1010) kapıyla aynı ekrana girmez: kapı anında tek ödeme yeri vardır.
2. Leyla eve yürür, lider yanındaysa konuşur: "Ateş etmeyin. Doktorum.", boş karyolaların önünde durup "Hasta değillerdi. Atlas'ın denekleriydi."
3. Eve varınca **revir yeri** açılır (x=330). Hiç gidilmezse 3. günün sabahı kendisi gelir.
4. Vurulmaz, nüfusa sayılmaz, koltuk tutmaz. Araç hazır olunca kendisi biner, 3. bölgeye de gelir. Sonraki bölgelerde lider yanında oyalanırken kendi ağzından, günde en çok bir kısa söz söyler.

### Revir
6 hurda, iki yatak. Vurulanın cebindeki hurda düşer, **aleti elinde kalır**, revire yürür, yatar; sabah bedava kalkar. O gece savaşmaz. Yatak doluysa ya da revir yoksa eski kural geçerlidir: alet düşer, kişi kampa kaçar. Revirdekine zombi dokunmaz. Yatana araçta yer satılmaz, sabah kalkınca satılır. Yer verildikten sonra vurulan da revire gider; kontağı kapatmaz, lider isterse o kalkmadan yola çıkar (kontak o zaman yalnız sürücü kapısının dibindedir).

### Tüküren
Duvarın 110 px dışında durur, 190 px içindeki aletli kişiye ya da lidere tükürür; duvara, yapıya, kuledekine ve içeridekine dokunmaz. **1,6 sn hazırlanır:** boğazı şişer, yeşil parlar. Bu sırada vurulursa atışı bozulur, 1 sn sonra baştan başlar. Tükürük hedefin atış anındaki yerine düşer (0,7 sn), çekilen kurtulur. Silahlılar ve lider hazırlanana öncelik verir. 2. gece tektir, 3. gece üç, sonra iki gecede bir artar, en çok beş. Yuvadan son çıkan da odur.

### Geceler, baskın, araç
- Listeli üç gece 2, 8 ve 15 zombidir. 4. gece yuva yanı 10, araç yanı 7; her gece yan başına üçer artar, 7. geceden sonra sertleşir.
- **Yuva yıkılınca** oradan gelecek olanların bir payı araç yanından dolanır (`yuvasiz_pay`): 4. gece %67, sonra her gece +12 puan, en çok %88. Yuvayı yıkmak her gece rahatlatır (Tüküren de gelmez) ama oyalanana geceler yine büyür.
- **Kalabalık gelenin geceleri büyür** (`gelen_ek`): 2. geceden başlayarak, araçla gelen her kişi için her gece yuva yanına 0,7, araç yanına 0,5 zombi daha eklenir ve bu birikir. 

| Zombi sayısı, gece | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| Kimsesiz gelen, yuva var | 2 | 8 | 15 | 17 | 23 | 29 | 35 |
| Kimsesiz gelen, yuva yok | | | | 13 | 20 | 27 | 32 |
| Dört kişiyle gelen, yuva var | 2 | 12 | 24 | 31 | 42 | 53 | 63 |
| Dört kişiyle gelen, yuva yok | | | | 25 | 36 | 49 | 58 |
| *Dört kişiyle, 2.2.0'da, yuva var* | *2* | *12* | *24* | *41* | *48* | *55* | *61* |

- Gündüz gezen zombi doğuda aracın yanına kadar gelmez, 800 px'te durur (`gezen_durak`).
- Baskın 1. bölgenin kuralıyla işler. Patlamadan sonra **akü** yıkıntının dibindedir: bir köylü parasız alıp el arabasıyla getirir, akşama yetişmezse evde bırakır, sabah sürer.
- Araç üç parça ve aküyle çalışır; motor sesi zombi çekmez. Yer, yuva patladığı an verilebilir, araç hazır olunca binilir. Akşam binenler inip nöbet tutar, sabah yeniden biner.

### Sözler (10)
| Ne zaman | Kim | Cümle |
|---|---|---|
| Araç durunca | Ece | "Buraya kadarmış." |
| Hastaneye yürürken | Ece | "Hastanede ışık var." |
| Kapı açılınca | Leyla | "Ateş etmeyin. Doktorum." |
| Karyolaların önünde | Leyla | "Hasta değillerdi. Atlas'ın denekleriydi." |
| Evde | Leyla | "İki yatak kurun, gerisi bende." |
| İlk Tüküren hazırlanırken | Ece | "Boğazı şişiyor, vurun!" |
| Direk görününce | Leyla | "Rampadan çıkıyorlar. Akü de orada." |
| Patlamadan sonra | Ece | "Sustu. Aküyü alın." |
| Giderken | Leyla | "Işığı açık bırakın. Gelen olur." |
| Yolda | Ece | "Telsizde biri ışıktan söz ediyor." |

### Kayıt
Sürüm 3: yoldaşlar, öğrenilen yapılar, yaralılar ve akü eklendi. Sürüm 1 ve 2 açılır; 2.1.0'ın 1. bölge sonu kaydı "Devam" ile 2. bölgeyi varışından başlatır. Gidişte 3. bölgeye giriş yazılır: `{yolcular, canta, gun, gecen, gelenler = ["leyla"], ogrenilen = ["RE"]}`.

### Görünüş ve ses
Dil 17. bölümdekidir; fark malzeme ve havadadır. 1. bölgenin çizimleri değişmez, bölgeye özel olanlar `Bolge` alanlarıyla seçilir (`ortam`, `ev`, `yer_sus`, `arac_cizim`, `yuva_cizim`).

- **Yer:** soluk sıva, arduvaz çatı, demir parmaklık, yapraksız ağaç, ıslak beton. Sıcak renk yalnız insanda, ateşte, hurdada ve ışıktadır. Arkadaki hastanede tek pencere yanar; Leyla çıkınca söner.
- **Hava:** gök ve pus griye çekilir, güneş ve yıldız görünmez. Yağmur ince ve seyrektir, yere düşeni küçük sıçrama yapar. Yuva patlayınca bulut 7 saniyede dağılır; mola da açık havadadır. Yağmurun loşluğu gündüz lamba yakmaz (kare süresi böylece 1. bölgeyle aynı kalır).
- **Leyla:** beyaz önlük, gözlük, topuz. Karyolaların önünde elinde Atlas amblemli hasta bilekliği tutar. Revirde yatan varsa başında diz çöker.
- **Revir:** önce direkler ve boş karyola, sonra bez gerilir. Yatan soluk alır, aleti ayakucundadır; sabah önce yatakta doğrulur, sonra kalkar. Giderken lambası yanık kalır.
- **Tüküren:** kambur, soluk hastane önlüklü, sarı-yeşil çevre ışıklı. Kesesi hazırlanırken büyür ve parlar, son yarım saniyede çakar. Tükürük parlak ve kuyrukludur, düştüğü yerde iz bırakır.
- **Yuva:** yıkık acil servis rampası. Patlayınca ortasından yarılır, betonda Atlas amblemi kalır.
- **Araç:** kapıda buhar tüter, motor onarılınca kesilir. Camlar takılınca koltuklar görünür, akü beklenirken de. Teker ve kaput ambulansın beyazıdır.
- **Sesler:** `hirilti` (tükürmeden önceki 1,6 sn), `sicra`, `demir_kapi`, `bozulma`, `yatak`. Yapılırken yalnız süre ve ses düzeyi ölçüldü, kulakla dinlenmedi.

Üreten: `tools/art/hastane.py`, `karakter.sh leyla spitter`, `ses.sh`.

### Ölçüm
Ölçen `tests/surucu`. Hedef (karar 128): acemi ilk denemede yaklaşık %75 bitirsin, kayıp tek geceye yığılmasın.

| Sürücü ve giriş | Giden | Gün | Dakika |
|---|---|---|---|
| iyi, 1. bölgeden kesintisiz (tohum 1-6) | 6/6 | 4-5 | 15-20, ortanca 15,6 |
| izci, 1. bölgeden kesintisiz (tohum 1-6) | 6/6 | 4-5 | 15-20, ortanca 20 |
| **acemi, 1. bölgenin gerçek çıkışlarıyla** | **106/136 (%78)** | 4-7 | 16-30, ortanca 21,5 |
| *acemi, 2.2.0'ın sayılarıyla (karşılaştırma)* | *35/60 (%58)* | *5-6* | *19-26, ortanca 21* |
| *acemi, 1. bölge (değişmedi; tohum 1-60 ve 401-477)* | *117/137 (%85)* | *6-12* | *ortanca 32* |

- **Doğrulama:** aceminin 1. bölgeyi bitirdiği 68 ayrı durum, ikişer yeni tohumla. Ne bu çıkışlar ne bu tohumlar sayılar seçilirken kullanıldı; ayar başka 49 çıkışla yapıldı. 136 koşuda oranın hata payı yaklaşık ±7 puandır.
- **Kayıplar geceye göre:** 2. gece 1, 3. gece 2, 4. gece 10, 5. gece 14, 6. gece 3. Önceki sayılarla 25 kaybın 23'ü 4. gecedeydi. O geceyi görenlere göre oran artarak gider: 4. gecede yaklaşık %8, 5.'de %14 ve sonrası.
- **Gelene göre:** tek kişi 13/16, iki 11/20, üç 10/16, dört 72/84. İki ve üç kişiyle gelen daha çok zorlanır; örnek küçük, telefonda bakılacak ilk yer.
- Yuvayı yıkmamış olan 5. geceyi çoğu kez kaldıramaz: bölge baskını 4. güne kadar yapmaya iter.
- **Denenip bırakılan:** 11/7, gecede +4 ve yuvasız +17 ile acemi %65'e indi ve kayıplar yine 4. gecede toplandı. Yuvasız ek sabit sayı olunca kimsesiz gelene yuvayı yıkmak ceza oluyordu; bu yüzden paya çevrildi.
- **İyi oyuncunun süresi 15,6 dakikada bırakıldı.** Fıçı 14, araç parçaları 10, 12 ve 10 hurda olunca ortanca 19,1 dakikaya çıktı ama bunu işle değil beklemeyle yaptı: iki koşuda baskın bir gün gecikti ve 3. günde harcayacak yer bulamadığı 70 sn'lik boşluk oluştu. Acemi de ilk 31 koşuda %68'e indi.
- Sürücü ekranı görmez, kaybedince de öğrenmez; varıştan ikinci deneme ölçülmedi. Anlaşılırlığı telefondaki deneme söyler.

## 20. 3. bölge: Kontrol noktası
Yerler, bedeller, geceler ve sözler `data/bolge3.tres`, İri ile projektörün ölçüleri `data/ayar.tres` içindedir. Yeni düğme, sayı ya da ok yoktur.

### Bir bakışta
- **Yuva doğuda** (x=1700, yer altı kapısı), araç batıda **hangarda** (x=-2150). Geceler iki yandan gelir ve her gece bir yan daha ağırdır.
- Gelen kişi **Kemal**, yenilik **projektör**, tehlike **İri**, sonda Kemal'in onardığı **kamyon**.
- Çamlar, paslı hangar, gözetleme kuleleri, terk edilmiş askeri kontrol noktası. Yağmur yoktur, hava kuru ve soğuktur: göğün ortası ve uzak pus çelik yeşiline çekilir, ufuk soluk altın kalır.

### Varış
Minibüs batıdan gelir, çivili şeritte önce ön, sonra arka lastiği patlar ve x=-960'ta kalır; orada **ilk enkaz** olur, sökülür. Gün işlemez, ilk dokunuş kısaltır. Leyla, Ece, lider ve gelenler iner; ateşin başında bekleyenin kuralı 2. bölgedekidir (kimse gelmezse üç kişi).

### Kemal
1. Ece ilk gün hangara yürür: "Hangarda biri çekiç sallıyor." Aralıktan sarı ışık sızar. Işık arada kaynak gibi çakar, iki çekiç vuruşu duyulur. Kapı 2 hurdayla açılır; kamyon ve arkadaki hurdalık o zaman görünür, o zaman ödenir.
2. Lider yanındaysa konuşur: karargâh 2. kademedeyse "Bu kamyon yürür. Bana parça lazım.", değilse (kamyona henüz ödenmez) "Bu kamyon yürür. Önce evi büyütelim."; kontrol kulübesinin önünde durup "Bizi değil, orayı bekliyorlardı."
3. Eve varınca **projektör yeri** açılır (x=-112). Hiç gidilmezse 3. günün sabahı kendisi gelir.
4. Vurulmaz, nüfusa sayılmaz, koltuk tutmaz; araca kendisi biner ve sonraki bölgelere de gelir. Evi projektörün yanıdır.

### Projektör
- 8 hurda, bir kez. **Her gece kendiliğinden yanar**, tamir ve yakıt istemez, kırılmaz.
- **Yalnız bir yana bakar.** Lider kolun dibinde (24 px) durunca düğmede hurda yerine kol resmi çıkar; 0,6 sn basılı tutunca 1,5 sn'de öbür yana döner. Bedava. Dönerken hiçbir yan aydınlık değildir; kol liderin önünde kalır, basılı tutulan düğme yürütmez, dönüş bitince yeniden çevirir. Yönü kayda girer, geceden geceye kalır.
- Işık baktığı yanda **karargâhın kapısından ormanın ağzına kadar** her yeri tutar (ayağın 770 px ötesi). Duvarı yıkıp kapıya dayanan İri de ışıktadır: içeri girdikten sonra çevirmek hâlâ işe yarar. İçindeki zombi yarı hızda yürür, İri %40 hızda.
- **Hangi yana?** Akşam, geceye 26 sn kala ağır yandan üç ağır adım duyulur, kuşlar o yandan kalkar, Kemal oraya bakıp parmağıyla gösterir. Üçü de `Bolge.agir_yan`dan okunur: ilk İri'nin yanı, İri yoksa kalabalık olan yan. Gece içinde ikinci İri öbür yandan gelebilir; o zaman yeniden çevrilir. **Karanlıktan gelen İri** karargâha 820 px kalınca, ekranda olmasa da, ağır adımı o yandan duyulur, Kemal o yana dönüp ışık çevrilene dek gösterir; ilkinde seslenir. Duvara varmasına on saniyeden çok vardır: kolun başında bekleyen yetişir.
- Yuva yıkılınca kendisi araç yanına döner ve kolu kapanır (tehlike artık tek yandandır). Giderken yola çevrilir ve arkada yanık kalır.
- Kurulmadan da bölge biter ama zorlaşır: projektörsüz acemi %75 yerine %28 bitirir.

### İri
Duvarlara yürür, insan kovalamaz. Bir vuruşu dört zombininki kadardır (2 sn'de bir, ışıkta 3,2 sn'de bir; iki yumruğu 0,33 sn havada kalır, indiği an duvar sarsılır); duvarı kırınca 4 sn soluklanır. **Karanlıkta mermi seker** (kıvılcım ve çınlama): 32 isabet ister. **Işıkta eliyle gözünü kapatır**, savunmasızdır: 8 isabet. Gündüz de savunmasızdır. İlk kez 3. gece görünür; ışık öbür yana bakıyorsa Kemal seslenir: "Işığı ona çevir!" Projektör kurulmamışsa "Işık lazım!" der, öteki söz kurulduktan sonraya kalır.

### Geceler
| Zombi sayısı, gece | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Kimsesiz ya da silahsız gelen, yuva var | 4 | 8 | 16 | 17 | 25 | 33 | 36 | 38 |
| Aynısı, yuva yok | | | | 9 | 14 | 17 | 19 | 20 |
| İki silahlıyla gelen, yuva var | 4 | 10 | 20 | 25 | 35 | 47 | 52 | 56 |
| Aynısı, yuva yok | | | | 13 | 19 | 24 | 27 | 29 |
| Dört silahlıyla gelen, yuva var | 4 | 12 | 26 | 33 | 47 | 61 | 68 | 76 |
| *İçinde İri* | *0* | *0* | *1* | *1* | *2* | *2* | *2* | *2* |

- 1. ve 2. gece İri yoktur: önce projektör kurulur. 3. ve 4. gece bir, 5. ve 6. gece iki İri gelir; sonra üç gecede bir artar, en çok üç.
- Tüküren 4. geceden başlar ve en çok ikidir: bölgenin sorusu İri'dir.
- **Silahlı gelenin geceleri büyür** (`gelen_ek`, `gelen_silahli`): 2. geceden sonra her gece, araçla gelen her silahlı için iki yana ayrı ayrı biraz zombi eklenir. Çekiçliyle ya da kimsesiz gelene eklenmez.
- Yuva yıkılınca gelenler yalnız araç yanındandır ve gece yaklaşık yarıya iner.

### Baskın ve araç
- Yer altı kapısı **iki fıçı** ister: birincisi 2. karargâhtan sonra, ikincisi 4. günden başlayarak ödenir (10'ar hurda). İkisi de arabadadır.
- Yuva uyanınca Kemal eski ışıkların kolunu indirir: "Yumun gözünüzü!" Dört direk birden yanar, ağzın önündeki 330 px aydınlanır, çıkanlar yavaşlar. Yuvadan 15 zombi çıkar (3. günden sonra iki günde bir artar, kalabalık takıma daha çok); son çıkan bir İri'dir. Kemal hâlâ hangardaysa ışık yanmaz, baskın yine yapılabilir.
- Kamyonun üç parçası (8, 9, 8 hurda) hangarda **art arda ödenebilir**; çekiçli gerekmez, Kemal gündüzleri gidip takar, akşam işaretine eve döner, sabah kaldığı yerden sürer. Bitince kamyonu kapıya kendisi getirir; yolda kaydedip dönünce de direksiyondadır.
- Yolcuya yer yuva patladığı an verilebilir. Gidiş 18. bölümdekidir; yol yıkılan kapının üstünden geçer.

### Sözler (bir oyuncu en çok 10 duyar)
| Ne zaman | Kim | Cümle |
|---|---|---|
| Hangara yürürken | Ece | "Hangarda biri çekiç sallıyor." |
| Kapı açılınca | Kemal | "Bu kamyon yürür. Bana parça lazım." |
| *aynı an, karargâh 2. kademede değilse* | Kemal | "Bu kamyon yürür. Önce evi büyütelim." |
| Kontrol kulübesinde | Kemal | "Bizi değil, orayı bekliyorlardı." |
| Evde | Kemal | "Şunu dikin, geceyi görelim." |
| Kampta, bir gün | Leyla | "Bu sefer yatak boş kalsın." |
| İlk İri karanlıktan gelince | Kemal | "Işığı ona çevir!" |
| *projektör kurulmamışken* | Kemal | "Işık lazım!" |
| Baskında ışıklar yanınca | Kemal | "Yumun gözünüzü!" |
| Patlamadan sonra | Ece | "Arkasında bir kapı daha var." |
| Giderken | Kemal | "Işığı yola çevirdim. Gelen görsün." |

### Kayıt
Sürüm 3 kalır; iki alan eklendi: `projektor` (yönü) ve `arac` listesinin sonunda ödenmiş parça sayısı. Alanı olmayan eski kayıtlar açılır. **2.2.0'ın 2. bölge sonu kaydı "Devam" ile 3. bölgeyi varışından başlatır.** Gidişte 4. bölgeye giriş yazılır (`gelenler = ["leyla", "kemal"]`, `ogrenilen = ["RE", "PR"]`). "Devamı gelecek." 4. bölge yapılınca onun sonuna geçti.

### Görünüş ve ses
Dil 17. bölümdekidir: koyu çam yeşili, haki sac, beton. **Turuncu yalnız insandadır** (Kemal'in tulumu, ateş, amblem); pas koyu kahvedir. Havada yaprak değil seyrek çam iğnesi süzülür. Bunlar `Bolge.hava`, `hava_pus` ve `yaprak` alanlarıdır; boş bırakan bölge değişmez.

- **Projektör:** kurulurken kafa ayağın dibinde yatar, ayak bitince yukarı çekilir. Kafanın üç karesi vardır (yandan, üç çeyrek, bize dönük): dönüş ve **baktığı yan gündüz de** okunur. Sönükken cam koyudur, yanınca bembeyaz olur, jeneratör uğuldar.
- **Huzme** tek çizimdir; `shaders/huzme.gdshader` içinde dünyaya bağlı sis sürükler ve toz parlatır. Nokta ışık değildir. Figürlerin ardından geçer; altı kampın içinde loştur, dış duvardan sonra yere tam değer. İçine giren zombinin kendi rengi her yerde, insanınki yalnız parlak bölümde açılır (`Figur.ISIKTA`): kampta göz içeri girene gider.
- **İri** 96 piksellik karededir, insanların bir buçuk katıdır; sırtına ve bileklerine sac kaynamıştır. Karanlıkta kapanık yürür, gözleri parlar, mermi sacdan beyaz çizgilerle seker. Işıkta geri yaslanır, ön koluyla gözünü kapatır, karnı açılır.
- **Kemal:** kır saç ve bıyık, alnında sarı gözlük, kahverengi gömlek, turuncu askılı tulum, elinde ingiliz anahtarı; durur, yürür, çalışır, gösterir, oturur.
- **Yer altı kapısı:** betonun üstünde silik amblem; patlayınca ardında ikinci, sağlam kapı ve parlak amblem kalır.
- **Kayıptan varışa:** "Yeniden" denince yıkıntı 0,5 sn'de bütünüyle kararır, sonra başlanacak an açılır (her bölgede).
- **Mola:** ufukta altı turuncu yanan bacalar (`mola_ufku`) sıradaki bölgenin sessiz işaretidir.
- **Sesler:** ağır adım, duvara inen yumruk, seken mermi, dişli, yanan lamba, jeneratör, patlayan lastik; gündüz sesi çam rüzgârı ve arada gıcırdayan sac (`gunduz_sesi`). Süreleri ve düzeyleri ölçüldü, **kulakla dinlenmedi**.
- **Kare süresi** (aynı kadro, 1280x720, yazılımsal çizim, iki ölçümün iyisi; bölge 1, 2, 3): gündüz 16,4 / 16,1 / 15,1 ms, gece 20,1 / 20,3 / 19,8 ms; huzme ve iki İri ekrandayken 21,0 ms. Telefonda ölçülmedi.

Üreten: `tools/art/kontrol.py`, `karakter.sh kemal iri` (kareler `brute_*`), `ses.sh`. Ekranlar: `tests/foto`, `sahne=b3_`.

### Ölçüm (2.3.0 denemesi)
Ölçen `tests/surucu`. Hedef (karar 128 ve 129): acemi ilk denemede yaklaşık %70 bitirsin, kayıp tek geceye yığılmasın. Sürücü projektörü kurar ve çevirir: iyi oyuncu akşam işaretini ve İri'nin yanını hep, izci beşte dört, acemi yarı yarıya fark eder.

| Sürücü ve giriş | Giden | Gün | Dakika |
|---|---|---|---|
| iyi, 1. bölgeden kesintisiz 1-2-3 (tohum 9001-9006) | 6/6 | 5 | ortanca 20 |
| izci, 1. bölgeden kesintisiz 1-2-3 (tohum 9001-9006) | 6/6 | 5-6 | 20-25, ortanca 20 |
| acemi, 1. bölge (tohum 9101-9160) | 52/60 (%87) | 7-10 | 27-40, ortanca 31 |
| acemi, 2. bölge, 1.'nin o 52 çıkışıyla (9201-9280) | 63/80 (%79) | 5-8 | 20-34, ortanca 24 |
| **acemi, 3. bölge, 2.'nin o 63 çıkışıyla (9401-9508)** | **78/108 (%72)** | 5-8 | 20-36, ortanca 25 |

- **Kayıplar güne göre** (baskın günü ya da gecesi): 1. bölge 3. gün 4, 7-10. günlerde birer; 2. bölge 2-5. günlerde 1, 5, 10, 1; 3. bölge 3-6. günlerde 3, 10, 14, 3. 2. bölgede 17 kaybın 10'u 4. gündedir; örnek küçüktür, ayarı bu turda değişmedi.
- **Hata payı** 3. bölgede yaklaşık ±8, ötekilerde ±9 puandır. Üç bölgenin sırası (87, 79, 72) istenen yöndedir ama 2. ile 3. arasındaki fark tek başına kesin değildir.
- **Gelene göre** (3. bölge): iki kişi 3/5, üç 8/12, dört 67/91. Tek silahlı 18/25, iki 37/50, üç 17/25, dört 5/6.
- **Projektörün etkisi** (aynı 102 tohum ve giriş, 14 yerine 11 zombilik baskınla): kurunca 77/102 (%75), hiç kurmayınca 29/102 (%28). Işık kapıya ulaşmazken aynı karşılaştırma 7/20 ve 5/20 idi.
- **Sayılar nasıl seçildi:** ışık kapıya ulaşınca 25 kaybın 14'ü 4. geceye yığıldı. O gecenin İri'si 2 sn geç gelir oldu, yük 3., 5. ve 6. geceye ve baskına dağıtıldı (`yuva_dalga` 11 yerine 15). Ayar 102 koşuluk beş tur ve 108 koşuluk bir turla yapıldı; o son tur %80 çıktığı için bir kez daha zorlaştırıldı. Tablodaki 9401-9508 tohumları ondan sonra ilk kez kullanıldı, ardından yalnız 6. geceden bir zombi çıkarıldı ve 6. güne kalan koşular yeniden koşuldu.
- `akin` duyarlıdır: 3 olunca (baskında eve gelen bir zombi fazla) acemi %64'e indi, kayıpların 18'i 5. güne yığıldı.
- Sürücü ekranı görmez; akşam işaretlerinin ve Kemal'in seslenişinin anlaşılıp anlaşılmadığını ancak telefondaki deneme söyler.

## 21. 4. bölge: Sanayi
Yerler, bedeller, geceler ve sözler `data/bolge4.tres`, kapağın ve komşunun ölçüleri `data/ayar.tres` içindedir. Yeni düğme, sayı ya da ok yoktur: komşu da kapak da yanına yürüyüp ödenir.

### Bir bakışta
- **Yuva batıda** (x=-2150, siloların altındaki kapı), kamyon evin hemen doğusunda (x=620), **Selim'in fabrikası** daha doğuda (x=1260). Haritanın yuva yanında hiç ışık yoktur, fabrikanın camı hep yanar.
- Gelen kişi **Selim**, yenilik **komşu**, tehlike **borudan çıkan**, sonda **kart**.
- Kısa ot, tuğla, paslı boru, uzak bacalar; hava soluk turuncu ve pusludur.

### Varış
Kamyon doğudan, önce fabrikanın önünden geçerek gelir ve bozulmadan durur. Kemal: "Yol bitti. Ray gidiyor." Gün işlemez, ilk dokunuş kısaltır. Önünden geçilirken Selim susar: tanışma, lider kapıya kendi gelince olur. Ateşin başında bekleyenin kuralı 2. bölgedekidir (kimse gelmezse üç kişi).

### Selim ve komşu
1. Karargâh ödenince Ece fabrikaya yürür (lider kapıya önce kendi gittiyse yürümez). Lider yaklaşınca Selim kapının ardından konuşur: "Adamım var. Bedava değil." Kapıyı açmaz; tanışma bedeli yoktur.
2. **6 hurdaya üç silahlısı bir gece bizim duvarımızda durur.** Günde bir kez, akşama 15 sn kalana kadar ödenir. Gündüz kamyonun ötesindeki boşlukta beklerler (x=752; tezgâhı ve ödeme yapanı örtmezler), akşama 21 sn kala **projektörün bakmadığı yana** geçerler (projektör yoksa silahlımızın az olduğu yana), sabah evlerine dönerler. Akşam ışık çevrilirse onlar da öbür yana yürür; gece başlayınca yerleri değişmez. Yarın yeniden ödenir.
3. Güçleri bizim silahlımızla aynıdır. Zombi ya da tükürük vurursa feneri söner, tek başına evine döner; alet düşürmez, revirde yatmaz, kampa gitmez. Nüfusa, silah askısına, araçtaki yere sayılmaz; baskına gelmez, evi bekler.
4. **Yuva patlayınca** Selim o akşam (patlama geceyse hemen) üç adamıyla kendisi gelir: "Bu gece para istemem." Bu geceden sonra adamları parasız durur. **Ertesi gün** yer altı kapısının kartını kamyona takar: "Yer altının kartı. Yıllardır bende." "Sormadım. Para iyiydi." Sonra biner ve sonraki bölgeye de gelir. Hiç gidilmemiş ve hiç ödenmemiş olsa da gelir; lider uzaktaysa da kartı takar, yani kart kilit olmaz. **Sözleri kaybolmaz:** lider o gün araca uğramazsa akşam evine döner, ertesi gün yine kamyonun yanında bekler; beklenmeden yola çıkılırsa ikisini kabinde söyler.

### Borular ve kapak
Yerleşimin içinde iki boru ağzı vardır: **kalın** (x=-244, batı, yürüyen) ve **ince** (x=340, doğu, koşan). Açık ağızdan çıkan **duvarı görmez**, doğruca karargâha yürür, 1,2 saniyede bir vurur; insan kovalamaz, yalnız yolunda durana vurur. İri ve Tüküren borudan çıkmaz.

| Borudan çıkan, gece | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 ve sonrası |
|---|---|---|---|---|---|---|---|---|
| Kalın | ses | 1 | 3 | 4 | 5 | 6 | 6 | 7 |
| İnce | ses | - | 1 | 3 | 4 | 5 | 6 | 7 |

- **Haber:** 4 sn önce borunun içinden üç vuruş duyulur, ağızdan pas dökülür, gözler yanar. İki ağız gecenin 14. ve 36. saniyesinde sırayla çalışır, hangisinin önce olduğu geceden geceye değişir. İlk gece yalnız ses vardır.
- **Kapak** 5 hurdadır, bir kez ödenir; 2. günden sonra çekiçli takar. Çıkmak isteyen her zombi kapağa sekiz kez vurup döner (dayanım 36). Yarının altında cıvatası düşer. **Biterse menteşesinden sarkar, zorlayanlar çıkar; yeniden ödenmez**, sabah çekiçliler parasız onarır. Kapak yaklaşık dört buçuk zombi tutar. Her gece başı sağlam kapakla ölçülen: 4. gece ikisi de tutar (kalında 4, incede 12 kalır); **5. gece kalın olan 31. saniyede açılır**, ince 4 dayanımla tutar; 6. geceden sonra o gecenin ilki 30-31., ikincisi 52. saniyede açılır. Yani kapak gecenin ilk yarısını satın alır, sonrası içeridekilere kalır.
- **Baskında** eve gelen akın buradan gelir: açık kalın ağızdan iki yürüyen, açık ince ağızdan bir koşan içeri çıkar; kapalı her ağız için bir zombi doğu duvarına gelir.
- **Ağzın önü boş kalır:** bu bölgede Leyla iki yatağın arasında durur (`yoldas_yeri`); duvarın içine dizilenlerin beşten sonrası aralara girer, sıra ağza kadar uzamaz.
- Yuva patlayınca ağızlardan alev fışkırır ve ikisi de ölür; kapak yerleri bir daha ödeme istemez.

### Geceler
| Zombi sayısı (boru dahil), gece | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Kimsesiz gelen, yuva var | 4 | 7 | 18 | 26 | 29 | 43 | 44 | 48 |
| Silahsız gelen, yuva var | 4 | 10 | 26 | 37 | 40 | 56 | 60 | 64 |
| Aynısı, yuva yok | | | | 16 | 14 | 23 | 30 | 31 |
| İki silahlıyla gelen, yuva var | 4 | 14 | 34 | 49 | 56 | 76 | 84 | 92 |
| Aynısı, yuva yok | | | | 22 | 22 | 33 | 42 | 45 |
| Dört silahlıyla gelen, yuva var | 4 | 18 | 42 | 61 | 72 | 96 | 108 | 120 |
| Aynısı, yuva yok | | | | 28 | 30 | 43 | 54 | 59 |
| *İçinde İri* | *0* | *0* | *0* | *1* | *1* | *2* | *2* | *2* |

İri 4. geceden, Tüküren 4. geceden (en çok iki, yalnız batıdan) başlar. Akşam işareti 3. bölgedekidir ve borudan çıkanları saymaz. Ekranda aynı anda en çok 30 zombi olur, kalanı bekler. Araçla hiç kimse gelmediyse yürüyenlerin yarısı eksilir (`yalniz_pay`): kaybeden aynı kişilerle yeniden başladığı için bu giriş çıkmaza dönmemelidir.

### Baskın ve araç
- İki fıçı (10'ar hurda, ikincisi 4. günden sonra), bayrak 4. Yuvadan 15 zombi çıkar (3. günden sonra iki günde bir artar, kalabalık takıma daha çok). Kemal bu kez gelmez, ışık yanmaz.
- Kamyonun üç parçasını (8, 9, 8 hurda) Kemal takar, art arda ödenebilir. Dördüncü parça Selim'in kartıdır. Kamyon evin önünden batıya, siloların altına gider.

### Sözler (10)
| Ne zaman | Kim | Cümle |
|---|---|---|
| Kamyon durunca | Kemal | "Yol bitti. Ray gidiyor." |
| Fabrikaya yürürken | Ece | "Bacası tütüyor. Orada insan var." |
| Kapıya yaklaşınca | Selim | "Adamım var. Bedava değil." |
| İlk gece, borular ses verince | Ece | "Ses ayağımızın altından geliyor." |
| 2. günden sonra bir ağzın yanında | Kemal | "İki ağız var. Önce hangisi?" |
| Fıçılar sökülmeye başlayınca | Leyla | "Bilekliklerdeki damga bu. Atlas'ın." |
| Patlamanın akşamı | Selim | "Bu gece para istemem." |
| Kartı takınca | Selim | "Yer altının kartı. Yıllardır bende." |
| Hemen ardından | Selim | "Sormadım. Para iyiydi." |
| Giderken | Ece | "Telsizdeki ses aşağıdan geliyor." |

### Kayıt
Sürüm 3 kalır. Eklenenler: `komsu` (tutulduğu gün, yanı, yerleri), `arac` listesinin sonunda kart, zombi satırının sonunda borudan çıktığı, `borular` (ağız başına vakti gelmemiş ve bekleyenler, kapağı zorlayanlar) ve `dalga_bekler` (ekran kalabalık olduğu için bekleyen dalga). Yani gece kapatıp açmak ne kapağı korur ne zombi eksiltir. Kapağın dayanımı öteki yapılarla aynı yerdedir. **2.3.0'ın 3. bölge sonu kaydı "Devam" ile burayı varışından başlatır**; gerçek kayıtlarla sınanır (`tests/kayitlar`). Gidişte 5. bölgeye giriş yazılır: `gelenler = ["leyla", "kemal", "selim"]`, `ogrenilen = ["RE", "PR", "KP"]`, `kart = true`. 2.4.0'da "Devamı gelecek." bu bölgenin sonundaydı; artık sonu doğrudan 5. bölgeye bağlanır. Mola ufkunda aralık kapının beyaz ışığı vardır.

### Görünüş ve ses
Piksel dili 17. bölümdekidir. İlk bakışta ayıran dört şey: **ufku boydan boya kesen boru yolu, testere dişli çatılar, silolar ve doğuya yatan turuncu duman**. Ağaçlar yapraksız ve ince, ot hardal sarısı, tuğla kiremit değil is rengidir; havada kül uçar. Parlak turuncu yalnız insanda, ateşte ve amblemdedir, dumanın turuncusu tozludur.

- **Ev** eski kantar binasıdır: tuğla, arduvaz çatı, alnında ibresi duran kadran; gece kadran yanar.
- **Selim:** kırklarında, siyah saç ve kısa sakal, haki kazak, koyu yelek. Durur, yürür, oturur, kartı uzatır. Kart sözü bitene dek elindedir, sonra **kamyonun ön camında** beyaz durur ve yolda da görünür.
- **Selim'in fabrikası** haritadaki tek canlı bacadır; dumanı uzaktan görünür. Kapıda turuncu bez asılıdır, içerisi sıcak ışıktır.
- **Adamları** siyah bere, toprak rengi kaban ve kolda turuncu bez taşır; bizimkiler mavi ve miğferlidir. Gece küçük fenerleri yanar. Kapının karanlığından birer birer çıkarlar; sabah lider ekrandaysa el sallar, kapı aralanınca içeri girip kaybolurlar.
- **Boru ağzı:** açıkken kara, haberde sürtünme sesiyle titrer, pas döker ve içinde gözler yanar. Kapak sağlamken sönük kurşun rengidir; yarının altında cıvatası düşer ve yamulur; bitince menteşesinden sarkar. Patlamada ağızdan yatay alev uzanır ve kopar.
- **Borudan çıkan** karaltı olarak yatarak iner, sonra doğrulur (yere serilişin çizimleri sondan başa). Süresi ve kuralı aynıdır.
- **Yuva** siloların altındaki tuğla kemerdir; patlayınca beton ve amblemli kapı ortaya çıkar. **Ray** oradan kamyonun altına uzanır.
- **Kamyon** onarıldıkça takozdan inip ray tekeri, demir burun ve far alır. **Gidişte** kapının kilidi yeşile döner, kapı iki yana çekilir, soğuk beyaz ışık vurur; kamyon ışığın önünde kararır ve ekran orada kapanır (`cikis_x` -2070).
- **Dördü bir arada** (revir, projektör, kapak, komşu): projektör ve komşu iki ayrı yana baktığı için parlak yer tektir; kapak gece parlamaz.
- **Sesler:** boruya üç vuruş, içinden sürtünme, kapağa vuruş, kapağın kopması, sürgülü göz, rayın ek yeri, borudan alev, yer altı kapısı; gündüz rüzgârın altında uzak hangar uğultusu. Hepsi `ses.sh` içinde üretilir. Süre ve düzeyleri ölçüldü, **kulakla dinlenmedi**.
- **Kare süresi** (aynı koşuda, 1280x720, yazılımsal çizim, üç ölçümün en iyisi; bölge 1, 2, 3, 4): gündüz 18,3 / 15,9 / 16,3 / 19,1 ms, gece 20,2 / 21,8 / 21,2 / 25,0 ms; projektör ve iki İri 3. bölgede 24,2, burada 23,6 ms. Bölgelerin sırası değiştirilince gündüz ve gece farkı ölçüm oynamasının (yaklaşık 3 ms) içinde kaldı. Dördü bir arada 26,8 ms; fazlalığın çoğu 2. bölgeden gelen revirin ışığıdır. Telefonda ölçülmedi.

Bölgeye özgü çizim alanları (`gecit_cizim`, `ray`, `kapi_baca`, `arac_parca`) boş ya da varsayılan bırakan bölge değişmez. Üreten: `tools/art/sanayi.py`, `karakter.sh selim komsu`, `ses.sh`. Ekranlar: `tests/foto`, `sahne=b4_`.

### Ölçüm (2.4.0 denemesi)
Ölçen `tests/surucu`. Her bölgenin gerçek çıkışı (kişiler ve çanta) sonrakinin girişidir; tohumların hiçbiri ayarda kullanılmadı (51000-55055). Telefonda denenmedi.

| Acemi, ilk denemede | Bitiren | Bitirenin süresi, ortanca (en kısa-en uzun) | Kayıplar, güne göre |
|---|---|---|---|
| 1. bölge | 50/60 (%83) | 32 dk (23-39) | 3-8: 4, 1, 1, 1, 2, 1 |
| 2. bölge | 43/60 (%72) | 24 dk (16-31) | 3-5: 5, 7, 5 |
| 3. bölge | 50/60 (%83) | 24 dk (19-31) | 4-5: 3, 6; 3. gün 1 |
| **4. bölge** | **84/120 (%70)** | **25 dk (20-34)** | **2-7: 2, 8, 16, 8, 1, 1** |

İyi ve izci, 1. bölgeden kesintisiz 1-2-3-4: **12'de 12** (altışar tohum); 4. bölge 5-6 günde, 19-24 dakikada biter.

- **%70, hata payı yaklaşık ±8 puan:** hedef %68-70. İlk üç bölgenin kuralları değişmedi; 2.3.0'daki %87, %79 ve %72 ile fark 60 koşunun oynaması içindedir.
- **Kayıplar yayılır:** en ağır gece dördüncüdür (36 kaybın 16'sı); İri ve Tüküren o gece gelir.
- **Gelene göre:** bir kişi 7/11, iki 11/20, üç 6/8, dört 60/81. Kimsesiz ayrı ölçüldü (önceki sürüm): 9/20, `yalniz_pay` olmadan 5/20; 3. bölgenin çıkışlarında kimsesiz gelen hiç olmadı.
- **Komşunun ve kapağın etkisi** (aynı 60 tohum ve giriş): ikisi de varken 41, komşusuz 36, kapaksız 25. Bir önceki sürümde aynı sıra 41, 25 ve 36 idi: ikisi de işe yarar, hangisinin daha çok yaradığı bu büyüklükte ayrılmaz.
- **Tanışma çalışıyor:** 120 aceminin 106'sı Ece'nin bacayı göstermesini duydu (önceki sürümde 72'de 0); kapıdaki söz hiçbirinde varışta harcanmadı. Bitiren 84'ünün hepsi Selim'in iki kart sözünü duydu.
- **Hiçbiri şart değil:** iyi oyuncu kapaksız ve komşusuz da 9'da 9 bitirir.
- **Sayılar nasıl seçildi:** benzetimin sayılarıyla acemi 20'de 20 bitirdi. Geceler ve baskın büyütüldü. İlk ayarda kapak hiçbir işe yaramıyordu (39'a 40): borudan çıkanlar artırıldı, kapağın dayanımı 20'den 36'ya çıktı.
- Sürücü ekranı görmez; boru sesinin, sarkan kapağın ve komşunun hangi yana geçtiğinin anlaşılıp anlaşılmadığını ancak telefondaki deneme söyler.

## 22. 5. bölge: Yer altı ve iki son
Yerler, bedeller, geceler ve sözler `data/bolge5.tres`, Denek 0'ın hızı ve ödemenin temposu `data/ayar.tres` içindedir. Yeni düğme, sayı ya da ok yoktur: ışık, panolar ve son seçim de yanına yürüyüp ödenir.

### Bir bakışta
- **Yuva, baskın ve onarılacak araç yoktur.** Onların yerinde sırayla ödenen **üç pano**, sonunda iki ödeme yeri vardır.
- Yenilik **ışık**, tehlike **Denek 0**, sonda **yayın direği ya da kapı**.
- Beton kemerler, tavanda lambalar, soğuk mavi gri ışık. Gökyüzü, rüzgâr, yaprak ve kuş yoktur.

| x | Ne |
|---|---|
| -1810, 1130 | sandıklar (5'er) |
| -1750 / 1760 / 1070 | boru demetleri (4'er) / dolaplar (5) |
| -1400 | **2. pano**, hücreler |
| -900 | gelen kamyon, ilk enkaz (5) |
| -430 .. 400 | yerleşim: DW, revir, silah tezgâhı, **jeneratör** (-186), projektör (-112), karargâh, **yayın direği** (92), alet tezgâhı, kule, DE |
| 760 | **1. pano**, makara |
| 1560 | **3. pano**, soğuk dolap |
| 1990, 2150 | bekçi kulübesi, **kapı** |

### Varış
Kamyon batıdan gelir, evin gerisinde (-900) durur, bir daha yürümez ve ilk enkaz olur. Kemal: "Güneş yok burada. Işığı biz yakacağız." Ateşin başında bekleyenin kuralı 2. bölgedekidir.

### Işık
- Gündüz **120 saniyedir**; jeneratöre atılan her hurda bir lambasını yakar ve gündüzü **10 saniye** uzatır, en çok sekiz (200 saniye). Hiç atılmasa da gündüz olur, yani kilit yoktur.
- İlk gün dört lamba yanık gelir. Karargâh kurulunca, gece çökene kadar ödenir; basılı tutuldukça sürer. Her sabah lambalar söner, hesap yeniden başlar.
- **Salon da okunur:** yanan her jeneratör lambası iki yanda birer kemeri tam parlatır (sekizincisi kapıya varır), gerisi kısıktır. Hurda düşünce ışık jeneratörden iki yana kemer kemer yürür. Lamba on saniyesini bitirince söner, en dıştaki kemer kısılır.
- **Akşam görünür:** son 30 saniyede tavan lambaları uçlardan eve doğru birer birer söner. O sırada atılan hurda sönenleri geri yakar. Denek 0'ın geleceği akşam onun yanındaki uzak lambalar 18 saniye önce söner.

### Panolar
Sırayla, en erken 2., 3. ve 4. gün, karargâh ikinci düzeydeyken ödenir (10, 12, 12 hurda). Lider öder, Kemal yürüyüp takar; Kemal yoksa çekiçliler takar. Her pano yanındaki eşyayı aydınlatır ve direkte ile kapıda birer ışık yakar. Üçüncüsü takılınca **ertesi sabah** iki son yer birden açılır; soğuk dolabın sözü (tedavi) takıldığı gün duyulur.

### Denek 0
- İki gecede bir, ağır yandan, 22. saniyede **tek başına** gelir (kimsesiz gelene ilk kez 4. gece). İlk gece yalnız sesi duyulur. İri'nin geceleri tek sayılıdır, ikisi aynı gece gelmez.
- Dayanımı gelişine göre **14, 24, 34, 44**. Karanlıkta 4 saniyede bir yarası kapanır, ışıkta kapanmaz ve hızı 0,4'e iner. İnsan kovalamaz, duvarı kırar.
- **Ölmez:** dayanımı bitince yarasını tutup karanlığa çekilir, ardında üç hurda kalır. Şafakta da çekilir. Kaçıncı gelişi olduğu kayıttadır.

### Geceler
| Gece (doğu, batı) | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Taban, Denek 0 ve İri dışında | 3, 1 | 5, 3 | 10, 8 | 5, 7 | 12, 14 | 12, 10 | 14, 16 | 14, 12 |
| Büyük | ses | Denek D | İri D | Denek B | İri B | Denek D | İri B | Denek D |

2. geceden sonra araçla gelen her silahlı için iki yana 0,7 ve 0,6 zombi daha, dört gecede bir büyüyüp durur (`gelen_ek_tavan`). Kimsesiz gelende yürüyenlerin yarısı eksilir. Zombinin bıraktığı hurda bu bölgede yarı yarıyadır (`ganimet_pay`). Boru ağzı olmadığı için kapak burada kurulmaz; revir ve projektör hurdayla kurulur.

### İki son
İkisi de **16 hurdadır** ve hurda 0,6 saniyede bir girer: ödeme yaklaşık on saniye sürer. İlk hurdada ötekinin ışığı söner ve yeri kapanır; bırakınca hurda da ışık da geri gelir. Yani seçim geri alınabilir bir basıştır, son hurdaya kadar.

- **İki yer olduğu ödemeden önce bilinir.** Direk evin dibindedir, kapı 2150 pikseldedir. Seçim sabahı Kemal evde iki yeri söyler; direğin yuvaları ancak o sözden sonra belirir (söz kaçırılırsa ertesi gün yine açılır). Sonra Ece, oyuncu kapıyı görene dek günde bir kez, sözsüz kapıya yürür.
- **Başlanmış ödeme bitmeden gece çökmez.** Çantası yetmeyenin ya da bırakanın hurdası yere döner. Seçim öncesi kayıt akşama en az 40 saniye kalacak biçimde yazılır: dönen oyuncu ötekine yetişir.

- **Yayın direği (zor son).** Jeneratör yalnız direği kaldırır: kalan gündüz en çok 40 saniyedir, ışığa bir daha ödenmez. **Son gece** 135 saniyedir; ağır yandan 22, öbür yandan 16 zombi (silahlılara ve 5. günden sonraki günlere göre artar; kulesi olmayan batı ağırken oradan dört eksik, `son_kulesiz`), Denek 0 iki kez. 45. ve 90. saniyede yayının sesi bütün zombileri 4 saniye durdurur. Şafak yoktur, erken bitmez; süre dolunca karargâh ayaktaysa kazanılır. Denek 0 diz çöker, Leyla yürüyerek yanına gider, yarası kapanır.
- **Kapı (kolay son).** Gece gelmez. Herkes ekranın dışından yürüyüp dizilir, lider kapının öbür kanadında bekler; Selim en önde kartı okutur, kapı açılır, herkes birer birer girer, lider en son. Kapı kapanır, lambalar söner; Denek 0 gelip sırtını kapıya verir ve durur.
- **Kapanış** ikisinde de aynı uzunlukta ve aynı müzikledir; hüküm ya da puan yoktur. Yanımızda kim kaldıysa oradadır, son gece vurulan kolunu tutar.
  - Yayın: direğin dibinde gün doğumu ve ateş. Ufukta geride bıraktığımız dört yerin ışığı tek tek yanar. Ece: "Ateş yakmışlar."
  - Kapı: sıcak, tahta kaplı bir oda; ranzalar, masa. Yuvarlak camın ardında Denek 0 bekler. Ece: "Ateşi söndürmezler, değil mi?"
- **Emeği geçenler**, altında küçük **Lisanslar** (motorun ve yazı tipinin tam izin metinleri, kaydırılır) ve **Devam**: aynı gün, aynı çanta, liderin ödediği yer. Görülen sonun yerinde küçük bir ışık yanık kalır; öteki son da oynanabilir.

### Sözler (12)
| Ne zaman | Kim | Cümle |
|---|---|---|
| Kamyon durunca | Kemal | "Güneş yok burada. Işığı biz yakacağız." |
| Makara dönünce | Ece | "Ses kayıtmış. 'Işığı söndürmeyin' diyor." |
| Hücreler aydınlanınca | Leyla | "Atlas'ta çalıştım. Yaralar kapansın istedik." |
| Denek 0 ışıksız yandan gelirken | Kemal | "Işıkta ağırlaşıyor. Ona çevir!" |
| İlk çekilişinde | Leyla | "İlk denek o. Yarası kapanıyor, durmuyor." |
| Sonra, bekçi kulübesinde | Selim | "Kart onundu. Bu kapıyı beklerdi." |
| Soğuk dolap aydınlanınca | Leyla | "Tedavi bu. Yarayı kapatıyor, sonra duruyor." |
| Seçim sabahı evde (dolabı görmüşse nerede olursa) | Kemal | "Jeneratör birini kaldırır. Direği ya da kapıyı." |
| Direğe yaklaşınca | Ece | "Herkes duyar. Onlar da." |
| Kapıya yaklaşınca | Selim | "İçeride hepimize yer var. Kapı bir kez kapanır." |
| Direğe ödenince | Ece | "Yayın gidiyor. Sabaha kadar susmasın." |
| Kapanışta | Ece | iki sondan birinin sözü |

Bir seferde tek söz söylenir, ikincisi en az 4 saniye bekler. Hiçbiri kilit değildir: eşyaya uğramayan yalnız sözü kaçırır.

### Kayıt
Sürüm 3 kalır. Eklenenler: `isik` (yanan lamba), `tesis` (panolar, takıldığı gün, seçilen son), `denek` (geliş sayısı) ve `sonlar` (görülen sonlar). **2.4.0'ın 4. bölge sonu kaydı "Devam" ile burayı varışından başlatır**; gerçek kayıtlarla sınanır (`tests/kayitlar`). Son hurda girince seçim öncesi `donus` olarak ana kayda girer, bedel çantada sayılır (bölüm 13). Son gece ortasında kapatılan oyun o gecenin başından, süresi dolduktan sonra kapatılan seçimden (son görülmüş olarak), kapı kapanışında kapatılan oyun seçimden açılır.

### Görünüş ve ses
Piksel dili 17. bölümdekidir. Kural: **beton ve lamba soğuktur; sıcak ışık yalnız ateşimizde, jeneratörde, makarada ve kapının ardındadır.** Akşam turuncuya dönmez, çünkü güneş yoktur.

- **Gölge:** lambanın ulaşamadığı yer tek satırlık bir dokuyla karartılır (`Tesis._golge_isle`); ateşin ve açık kapının çevresinde gölge durmaz. Gece dünyanın kendi rengi kararır, gölge çekilir.
- **Lamba** iki kez kırpıp yanar, röle sesi çıkar. Sabah jeneratör öksürür, ışık evden dışarı yürür.
- **Ödeme:** iki son yerden birine öderken salon kısılır, ötekinin ışığı söner. Direğin ışığı **soğuk beyazdır** ve yukarı tırmanır, kapının yuvarlak camı **sıcaktır**.
- **Denek 0:** kan yoktur. Gözü ve yarası buz rengidir; her isabet göğsünde bir çatlak açar, karanlıkta parıltı dolaşır ve çatlaklar kısalır. Üstünden geçtiği ölü lamba titrer, karaltısı ondan belirir. **Her gelişte irileşir** (dört boy, 1 - 1,36) ve sırtındaki kapıcı ceketi dar gelip yırtılır. Çekilirken elini yarasına basar, karanlığa karışır.
- **Son gece** direğin ışığı geçen süredir: tepeye varınca biter. Nabız geçerken lambalar çakar.
- **Tedavi:** sıcak, ağır bir halka yayılır; değdiği zombinin gözü söner, olduğu yerde kalır. Lambalar direkten dışa doğru yanar, kimse ateş etmez.
- **Kapı** iki yana kayar, sıcak ışık yere dökülür. Kapanınca lambalar uçtan kapıya söner; karanlıkta yalnız cam sıcak kalır, Denek 0 önünde bekler.
- **Kapanışlar:** dışarıda direğin halkaları, ufukta dumanı, penceresi, ışını ve bacası seçilen dört yer. İçeride tahta oda, duvara dayalı tüfekler, rafta tek şişe, ranzada uyuyan biri.
- **Sesler** (`ses.sh`, hepsi üretildi): röle, beslenme, öksürük, susuş, kapanan yara, soluk, çekiliş, yayının açılışı, nabız, yayılış, son kapanış. Süre ve düzeyleri ölçüldü, **kulakla dinlenmedi**. Uğultu, son müzik ve Denek 0'ın sesi eldekilerdendir.
- **Kare süresi:** aynı koşuda, 1280x720, yazılımsal çizim, üç ölçümün en iyisi: 5. bölgede gündüz 19-22 ms, gece 18-23 ms, akşam sönüşü 18-25 ms, kapanışlar 18,5 ve 18,7 ms; 1. bölge gece 22,4, 2. bölge gece 18,4, 4. bölge gece 24,0 ms. Bu görünüşten önceki sürüme göre 5. bölgenin gündüzü 1-5 ms arttı (gölge ve lambalar), kapının ardındaki oda 34,6'dan 18,5'e indi. Telefonda ölçülmedi.

Üreten `tools/art/yeralti.py` ve `ses.sh`; ekranlar `tests/foto`, `sahne=b5_`.

### Ölçüm
Sürücüler ışığa da öder; acemi birkaç hurda, iyi oyuncu akşama kadar doldurur. `kapanis=yayin|kapi` sonu seçer, `oteki=1` bitince "Devam" deyip öteki sonu da oynar, `lamba=0` ışığa hiç ödemez.

| Acemi, 4. bölgenin oyundaki gerçek çıkışlarından, her son 120 koşu (ayarda kullanılmamış tohumlar, 2.5.0) | |
|---|---|
| Kapı sonu, ilk denemede | **%65** (78) |
| Yayın sonu, ilk denemede | **%61** (73); son geceye gelen 90 kişinin 73'ü kazandı |
| İki sonun ortalaması | **%63** (hedef yaklaşık %65) |
| Kapıda kayıplar, 2-9. gün | 3, 12, 12, 7, 1, 5, 1, 1 |
| Yayında kayıplar, 3-9. gün | 6, 14, 5, 4, 10, 7, 1 (17'si son gecede) |
| Bitirme | kapı 6-10. gün, ortanca 28 dakika (22-39); yayın 6-9. gün, ortanca 30 dakika (24-42) |

- 120 koşunun hata payı yaklaşık 4-5 puandır. Önceki sürümün ölçümü (72 koşu) %70 ve %59, iki denetiminki birlikte %62 ve %54 idi.
- **Son gecenin iki yanı dengelendi.** Kule yalnız doğudadır: son gece batı ağırken 38 acemiden 27'si, doğu ağırken 22'sinden 20'si kazanıyordu. Batıdan dört zombi eksilince (`son_kulesiz`) yeni tohumlarda 49'da 40 ve 41'de 33 oldu.
- **Son geceyi kaybeden seçimden yeniden dener** (karar 137; 20 kayıp, `yeniden=8`, hep yayın): 20'si de sonunda kazandı. 16'sı ilk yeniden denemede, 1'i ikincide, 3'ü üçüncüde. En çok kaybettiren üç an on ikişer kez daha denendi: 36'da 22, her biri en az 4 kez kazanıldı. Takılan yine de kapıyı seçebilir: seçimden dönen her kayıtta bedeli vardır.
- **Direğe ödeyen 90 aceminin hepsi** iki yeri söyleyen sözü duymuştu (önceki sürümde 83'te 15); 43'ü kapının yanına da gitmişti.
- **Öteki bölgeler** (ödemedeki düzeltme her bölgede çalışır, 60'ar acemi koşusu, bölgeler zincirleme): 1. bölge %85, 2. bölge %70, 3. bölge %82, 4. bölge %68; ortanca 31, 24, 25 ve 25 dakika. Önceki ölçümler %83, %72, %83, %70.
- **Benzetimin sayıları oyunda ağır geldi** (kapı %60, yayın %31): 3-8. geceler yaklaşık beşte bir, son gece 29 ve 23'ten 22 ve 16'ya indi.
- 3. geceye projektörle giren 115 acemiden 86'sı, projektörsüz giren 17 kişiden 7'si kapıya vardı (iki ayar birlikte). Projektör burada da en değerli yapıdır; Ece ilk gün yerini gösterir.
- İyi ve izci: 1-2-3-4-5 kesintisiz ve iki sonla 12'de 12 (altışar tohum), hiç kaybetmeden; doğrudan 5. bölgeden kimsesiz ve boş çantayla da 2'de 2 bitirdi. İyi oyuncu 5-6 günde, 21-25 dakikada bitirir.
- İlk dört bölge değişmedi: aynı tohumlu dört koşu önceki sürümle aynı saniyede, aynı kişi ve yapılarla ilerledi.
- **Ölçülmeyenler:** telefon, kulakla ses, akşam lambaların sönüşünün ve iki yerin birbirini kapattığının gerçek bir oyuncuya anlaşılır gelip gelmediği.
