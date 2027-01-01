# Beş bölge, tek sayfa

Her bölgede aynı iskelet var: yeni bir ateş, bir zombi yuvası, onarılacak bir araç. Her bölge buna **bir kişi, bir yenilik, bir tehlike** ekler. Yanınızda dört kişi ve çantanızdaki hurda gelir; yerleşim sıfırdan kurulur, geri dönülmez. Bulunan kişiler (Leyla, Kemal, Selim) ve öğrenilen yapılar da sizinle gelir. Ece bütün yol boyunca telsizin başındadır. **Yalnız 5. bölge iskeletten ayrılır:** yolun sonudur; onarılacak araç yoktur, yuvanın yerinde Denek 0 durur, bölge iki ödeme yerinden biriyle biter.

| | Kim | Yenilik | Yeni tehlike | Nasıl görünür |
|---|---|---|---|---|
| **1. Orman kenarı** | **Ece**, telsizci | **Baskın:** bayrağı çek, fıçıyı yuvaya götür | **Koşan** | Sonbahar ormanı, sis, alçak güneş |
| **2. Hastane** | **Leyla**, doktor | **Revir:** vurulan kişi kampa kaçmaz, sabah aletiyle ayağa kalkar (iki yatak) | **Tüküren:** duvarın üstünden arkadaki insanı vurur, yapıya dokunmaz | Soluk beyaz bina, demir parmaklık, yağmur |
| **3. Kontrol noktası** | **Kemal**, makine ustası | **Projektör:** her gece kendiliğinden yanar, yalnız bir yana bakar, lider kolundan çevirir; ışığındaki zombi yavaşlar | **İri:** duvarları kırar; karanlıkta mermi seker, ışıkta gözünü kapatır ve savunmasız kalır | Çamlar, paslı hangar, gözetleme kulesi |
| **4. Sanayi** | **Selim**, kalabalık bir topluluğun başı | **Komşu:** hurda verirsen adamları bir gece senin duvarında durur | **Borudan çıkan:** duvarın içinden gelir, kapağı kapatmak gerekir | Tuğla fabrika, silolar, turuncu duman |
| **5. Yer altı** | **Atlas'ın sırrı** | **Işık:** güneş yok; jeneratöre attığın hurda kadar gündüz olur | **Denek 0:** tek, büyük, geri dönen | Beton kemerler, soğuk ışık, sonunda aydınlık kapı |

## Atlas sırrı, parça parça
Yazıyla değil, görülen bir şeyle ve tek cümleyle.

1. **Orman:** aracın kapısında yarısı kazınmış bir amblem. Aynısı patlayan geçidin duvarında da çıkar.
2. **Hastane:** boş yataklardaki hasta bilekliklerinde aynı amblem. Leyla: "Hasta değillerdi. Atlas'ın denekleriydi."
3. **Kontrol noktası:** projektörlerin hepsi şehre değil, yerin altındaki kapıya bakıyor. Kemal: "Bizi değil, orayı bekliyorlardı."
4. **Sanayi:** fabrikanın fıçılarında aynı amblem. Selim kapının kartını yıllardır saklıyormuş. "Sormadım. Para iyiydi."
5. **Yer altı:** yaraları kapatan bir ilaç, durmayı bilmemiş. Tedavi de aynı odada.

**Son seçim iki ödeme yeridir:** yayın direğine öde, tedavi herkese gitsin ve son büyük geceyi göğüsle; ya da kapıya öde, içeride güvende kal, dünya dışarıda kalsın. İkisi de gerçek sondur; bitince 'Devam' seçimden hemen önceye döner, öteki de görülebilir.

## Eldeki çizimlerden ne kullanılır
| Bölge | Hazır olan | Yeniden çizilecek |
|---|---|---|
| 1 | Hepsi (oyunda) | |
| 2 | Hepsi (oyunda) | |
| 3 | Hepsi (oyunda) | |
| 4 | Oyunda; görünüş ve sesler tamam, sesler dinlenmedi | - |
| 5 | Oyunda; görünüş ve sesler tamam, sesler dinlenmedi | - |

Eski arka planlar 1. bölgede yapıldığı gibi sadeleştirilir: elektrik telleri, çitler ve süs kalabalığı çıkar, boşluk kalır.

## Sıra ve sınır
- Beş bölge ve iki son baştan sona oynanır (`TASARIM.md`, bölüm 18-22); 2. bölgeden sonrası telefonda denenmedi.
- Bölge başına en çok bir yeni kural (yapı, komşu, ışık gibi), bir yeni zombi, Ece'yle birlikte 6-10 kısa cümle.
- Süre hedefi bölge başına 20-30 dakika, oyunun tamamı yaklaşık 2-2,5 saat.

## Bölgeler arası kurallar (kullanıcı kararı, karar 126)
- **Kişiler bizimle gelir.** Leyla, Kemal ve Selim kendi bölgeleri bitince araca kendileri biner. Dört koltuktan yer tutmaz, nüfusa sayılmaz, vurulmazlar; kampta görünür, ara sıra kısa bir söz söylerler.
- **Öğrenilen yapı sonraki bölgelerde de kurulur**, yine hurdayla. Yeni bölgenin verisine yapının yeri, bedeli ve işi yazılır; sonraki bölgeler buna göre daha zor ayarlanır.

## Yeni bölge eklerken
`data/bolge<no>.tres` dosyası eklenince önceki bölgenin sonu oraya bağlanır; dosya yarımken eklenmemelidir. Yuva hangi yandaysa `yuva_yani` onu söyler, harfler (DE, DW) yuva yanına göredir. Eksik arka plan katmanı 1. bölgeden gelir. Yeni kişi `yoldas.gd` içinde `CIZIM` ve gerekiyorsa `YANI` satırı ister; gerisi veridedir:
- **Havası:** `hava` (göğün ve pusun çekildiği renk, saydamlığı payı), `hava_pus`, `yaprak` (süzülenin iki rengi), `gunduz_sesi`, `mola_ufku`. Boş bırakılınca 1. bölgenin havasıdır.
- **Kapısı:** `kapi_calisan` (içeriden ışık çakar, çekiç duyulur), `yoldas_x`, `yoldas_durak`, `kapi_cizim` (yanında `_isik` ve `_acik`), `kapi_kayma`, `durak_sus`, `uzak_pencere`. Boş bırakılan çizilmez. Kapının bir ekran yakınına kamp, sandık ve enkaz konmaz.
- **Öğrenilen yapılar:** `RE` (revir) ve `PR` (projektör) o bölgede kurulacaksa `yer`, `bedel` ve `is_yuku` satırları ister; yazılmayan sessizce yoktur. Leyla revirin, Kemal projektörün yanında durur; yapı yoksa ateşin başındadırlar. Işık baktığı yanda karargâhın kapısına kadar iner. Projektör yeri olan bölgede akşam işaretleri (ağır adım, kuşlar, Kemal) kendiliğinden çalışır.
- **İri:** listeye elle yazılır, listeden sonrası `iri`, `iri_saniye` ve `agir_yanlar`dan gelir. Boş bırakılan bölgede yoktur. Karanlıktan gelirken Kemal o yanı kendiliğinden gösterir; söylesin isteniyorsa `iri` ve `isiksiz` sözleri yazılır.
- **Aracı:** kapıda bozulacaksa `arac_x` ile `kapi_x` aynıdır. `usta` yazılırsa parçaları o takar ve aracı kapıya o getirir. `varis_durak` yazılırsa gelen araç orada kalıp ilk enkaz olur, onarılacak olan başkadır.
- **Yuvası:** `fici2_gunu` iki fıçı ister, `kapi_isigi` baskında yanan eski ışıkları açar (ustası yanımızdaysa).
- **Boruları:** `KP1` (kalın) ve `KP2` (ince) `yer`, `bedel` ve `is_yuku` ister; yazılmayan yoktur. `borular` gece başına kaç kişinin çıkacağını, `boru_ilk` ilk gecelerin, `boru_saniye` sonrakilerin saniyesini, `boru_akin` baskında çıkanları söyler. Ağzın önü boş kalmalıdır: yanına düşen yoldaş `yoldas_yeri` ile başka yere alınır. Kapak öğrenilen yapıdır (`KP`).
- **Komşusu:** `bedel` içinde `KO` varsa o bölgenin yoldaşı kapısını açmaz, adam yollar; yuva patlayınca kendisi gelir. Adamlarının gündüz beklediği boş yer `komsu_x`tir. `kart = true` ise aracı ertesi gün onun taktığı kart yürütür ve kart sonraki bölgenin girişine yazılır.
- **Sözleri:** bölgenin kişisi `kapi`, `durak` ve `yapi` (öğrettiği yapı) sözlerini sırayla söyler. Bizimle gelen eskiler o bölgede `leyla`, `leyla2`... sözlerini kendi ağızlarından, günde en çok birer kez söyler. Ece'nin ilk gün yürüyüşünde `yoldas` kapıya, `yapi` yapının yerine götürür.
- **Zorluğu:** `yalniz_pay` araçla kimse gelmeyenin gecelerini seyreltir. Taban `sonraki_yuva` ve `sonraki_arac` tek gelene, `gelen_ek` kalabalık gelene göre ayarlanır. `yuvasiz_pay` 1'in altında kalmalıdır: yuvayı yıkmak her zaman rahatlatır.

## Araçsız bölge ve oyunun sonu
- **Araçsız bölge:** `AR1` bedeli yazılmayan bölgede araç onarılmaz ve çizilmez, varış yine araçladır. `FI` yazılmayan bölgede baskın, `yuva_cizim` boşsa yuva yoktur.
- **Bölge sonu tek yerden geçer:** `Oyun.bolgeyi_bitir(ne)`; `yol` araçla gidiş, `yayin` ve `kapi` oyunun iki sonudur.
- **Yer altı alanları:** `isik_*` ve `jenerator_x` (gündüzü jeneratör verir), `pano*`, `yayin_x`, `son_kapi_x`, `kulube_x`, `son_*`, `nabiz*`, `denek_*`, `ganimet_pay`, `gelen_ek_tavan`, `yalniz_buyuk`, `gece_sesi`, `sus_ara`. Boş ya da varsayılan bırakan bölge değişmez.

## Kaybetme ve zorluk (kullanıcı kararı, karar 128 ve 137)
- **Kaybeden bölgenin başından başlar:** aynı kişiler, roller, çanta, yoldaşlar ve öğrenilenlerle, varış anından. Yeni bölge bunun için bir şey istemez; giriş durumu (`giris`) yeterlidir. Bölgede bulunan her şey `giris`e ancak yola çıkınca girer.
- **İki ayrı yer:** 1. bölgede 4. günün sabahından sonra kaybeden o sabahtan (`donus_gunu = 4`; yazılmayan bölgede hep varıştan), 5. bölgede yayın sonunun son gecesini kaybeden seçimden başlar; bir sonu gören de her kayıptan sonra seçime döner. Öteki bütün kayıplar varıştandır.
- **Orta zorluk:** acemi sürücü ilk denemede 2. bölgeyi yaklaşık %75, 3. bölgeyi yaklaşık %70 bitirir, sonraki bölgeler az az zorlaşıp yaklaşık %65'e iner. 5. bölgede kapı sonu %65, yayın sonu %61'dir (120'şer koşu). Kayıplar tek geceye yığılmaz: önce artışı (`gece_artis`, `yuvasiz_pay`), sonra ilk gecenin tabanını ayarla. En az 100 koşuyla, önceki bölgenin gerçek çıkışlarından ve ayarda kullanılmamış tohumlarla doğrula.
