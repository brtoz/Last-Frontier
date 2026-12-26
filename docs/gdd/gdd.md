# SON SINIR
## GAME DESIGN DOCUMENT (GDD)
**Sürüm:** 0.2  
**Proje Türü:** 2D Side-Scrolling Survival Strategy / Base Defense  
**Platform:** Yalnızca Android  
**Oyun Modu:** Single Player  
**Oyun Motoru:** Godot 4.x  
**Programlama Dili:** GDScript  
**Grafik Tarzı:** Detailed Atmospheric Pixel Art  
**Dağıtım:** Google Play Store (AAB) / APK

---

# 1. OYUNUN KİMLİĞİ (HIGH CONCEPT)

## 1.1. Oyun Tanımı

Son Sınır, zombi salgını sonrasında insanlığın hayatta kalmak için verdiği mücadeleyi konu alan, 2D yandan görünümlü, hikâye odaklı bir hayatta kalma ve koloni yönetimi oyunudur.

Oyuncu, küçük bir hayatta kalan grubun liderini kontrol eder. Lider yalnız dururken ve sınırlı mermiyle yakındaki zombilere ateş edebilir; asıl güç yerleşimdir. Oyuncunun görevi çevreyi keşfetmek, kaynakları toplamak, hayatta kalan insanları kurtarmak, yerleşimi geliştirmek ve askerî birlikleri yöneterek topluluğun hayatta kalmasını sağlamaktır.

Gündüzleri keşif ve hazırlık yapılırken geceleri zombi sürüleri yerleşime saldırır.

Oyuncunun temel amacı yalnızca hayatta kalmak değil, salgının ardındaki gerçeği keşfetmek ve insanlık için güvenli bir gelecek oluşturmaktır.

## 1.2. Temel Oyun Felsefesi

- Oyuncu önce liderdir; silahı savunmayı destekler, yerini tutmaz.
- Saldırı düğmesi yoktur: lider dururken kendiliğinden ateş eder, yürürken edemez (KARARLAR 80).
- Hayatta kalmak kaynakları doğru yönetmeye bağlıdır.
- Kurtarılan her insan yerleşimin geleceğini etkiler.
- Her gece daha büyük bir tehditle karşılaşılabilir.
- Keşif, hikâyenin ve ilerlemenin temel parçalarındandır.
- Savunma hazırlığı, gündüz yapılan seçimlerin sonucudur.
- Oyun yalnız Karargâh yıkılınca biter; lider düşerse Karargâh'ta ayağa kalkar ve çantasındakileri kaybeder (KARARLAR 82).

## 1.3. Oyundan Beklenen Deneyim

Oyuncu:
- Küçük bir topluluğu büyütmenin sorumluluğunu hissetmeli.
- Kaynakları dikkatli kullanmalı.
- Gündüz ve gece arasında stratejik kararlar vermeli.
- Yeni insanlarla karşılaşmalı ve onları kurtarmalı.
- Savunma hattını geliştirmeli.
- Tehlikeli bölgeleri keşfetmeli.
- Hikâyenin ilerleyişinde önemli kararlar almalı.
- Oyunun sonunda tamamlanmış bir hikâye deneyimi yaşamalıdır.

---

# 2. OYUN DÖNGÜSÜ (CORE GAMEPLAY LOOP)

Oyunun temel döngüsü aşağıdaki gibidir:

1. Gündüz başlar.
2. Oyuncu çevreyi keşfeder.
3. Kaynaklar toplanır.
4. Kurtarılabilecek insanlarla karşılaşılır.
5. Oyuncu yerleşime döner.
6. Kaynaklar depolanır ve dağıtılır.
7. Binalar inşa edilir ve geliştirilir.
8. Birlikler görevlendirilir.
9. Gece yaklaşırken savunma hazırlığı yapılır.
10. Zombiler yerleşime saldırır.
11. Birlikler otomatik olarak savunma yapar.
12. Gece sona erer ve yeni gün başlar.
13. Hikâye, görevler ve dünya ilerlemesi devam eder.

**Temel prensip:** Oyuncunun gündüz aldığı kararlar, gece yaşanacak olayları doğrudan etkilemelidir.

---

# 3. DÜNYA TASARIMI (WORLD DESIGN)

## 3.1. Dünya Yapısı

Oyun büyük, keşfedilebilir ve yatay ilerleyen bir dünyada geçer.

Harita sağa ve sola doğru genişler. Oyuncu farklı bölgelere geçerek yeni kaynaklar, insanlar, yapılar ve hikâye unsurları keşfeder.

Dünya tamamen açık olmak zorunda değildir. Bazı bölgeler belirli şartlar yerine getirildiğinde açılabilir.

## 3.2. Bölge Türleri

Önerilen bölgeler:

1. **Başlangıç Yerleşimi:** Oyuncunun ilk sığınağı ve temel eğitim alanı.
2. **Terk Edilmiş Kasaba:** Evler, marketler, küçük depolar ve hayatta kalan insanlar.
3. **Orman Bölgesi:** Odun, yiyecek ve doğal kaynaklar.
4. **Askerî Kontrol Noktası:** Silah, mühimmat ve askerî ekipman.
5. **Hastane:** İlaç, tıbbi malzeme ve doktor kurtarma görevleri.
6. **Sanayi Bölgesi:** Metal, yakıt, makineler ve mühendislik malzemeleri.
7. **Yer Altı Tesisi:** Salgının geçmişine ilişkin bilgiler.
8. **Şehir Merkezi:** Yüksek riskli, yoğun zombi nüfusuna sahip bölge.
9. **Son Sığınak:** Ana hikâyenin final bölgesi.

## 3.3. Bölge Açma Sistemi

Yeni bölgelere ulaşmak için bazı engeller aşılmalıdır.

Örnekler:
- Yıkılmış köprünün onarılması.
- Terk edilmiş aracın çalışır hâle getirilmesi.
- Yol üzerindeki enkazın temizlenmesi.
- Gerekli ekipmanların bulunması.
- Belirli bir teknolojinin geliştirilmesi.
- Hikâye görevlerinin tamamlanması.

## 3.4. Keşif Sistemi

Oyuncu keşif sırasında:
- Kaynak bulabilir.
- Zombi gruplarıyla karşılaşabilir.
- Hayatta kalanları kurtarabilir. Bulunan kişi yerleşime yürür; yerleşimde yer yoksa yerleşimin kampına yollanır ve yer açılınca oradan işe alınır (KARARLAR 114).
- Sandık ve terk edilmiş depoları arayabilir: verdikleri doğrudan depoya girer ve üstünde simgeyle görünür; depoya sığmayan sandıkta kalır.
- Peşine taktığı askerler ("Topla") duvarın dışında önünde yürür, yürürken de ateş eder ve zombiyle önce onlar karşılaşır: darbeyi lider yerine asker alır, yaralanan eve çekilir. Gece olmadan duvara dönerler.
- Hikâye belgeleri ve kayıtları bulabilir.
- Yeni görevler açabilir.
- Gizli alanlara ulaşabilir.
- Nadir ekipmanlar elde edebilir.

Keşif risk ve ödül dengesi üzerine kurulmalıdır.

---

# 4. GÜNDÜZ VE GECE SİSTEMİ (DAY & NIGHT CYCLE)

## 4.1. Gündüz

Gündüz oyuncunun hazırlık ve keşif zamanıdır.

Yapılabilecek işlemler:
- Haritayı keşfetmek.
- Kaynak toplamak.
- Hayatta kalanları kurtarmak.
- Yerleşime dönmek.
- Bina inşa etmek.
- Binaları geliştirmek.
- Birlikleri görevlendirmek.
- Yaralıları tedavi etmek.
- Teknoloji araştırmak.
- Hikâye görevlerini ilerletmek.

## 4.2. Gece

Gece başladığında zombi saldırıları gerçekleşir.

Saldırı sistemi:
- Zombiler farklı yönlerden gelebilir.
- Savunma hatlarına saldırabilir.
- Duvarları aşmaya çalışabilir.
- Savunmasız noktalara yönelebilir.
- Bazı özel zombiler savunma düzenini bozabilir.
- Oyuncunun yerleşim hazırlığı saldırının sonucunu belirler.

## 4.3. Zorluk Artışı

Geçen günlerle birlikte zorluk artar.

Zorluk şu değişkenlerle ayarlanır:
- Zombi sayısı.
- Zombi çeşitliliği.
- Saldırı yoğunluğu.
- Saldırı yönleri.
- Düşmanların dayanıklılığı.
- Özel zombi görülme olasılığı.
- Hava ve çevre koşulları.

Zorluk yalnızca zombilerin canını artırarak yükseltilmemelidir.

## 4.4. Gece Süresi

Gündüz ve gece süreleri henüz kesinleştirilmemiştir.

Oynanış testlerinde:
- Keşfe yeterli zaman tanınmalı.
- İnşa ve yönetim için zaman kalmalı.
- Gece savunması sıkıcı derecede uzun olmamalı: dalga temizlenince gün erken doğar (büyük hikâye geceleri hariç).
- Oyuncunun her gün anlamlı kararlar vermesi sağlanmalıdır.

---

# 5. OYUNCU KARAKTERİ (PLAYER CHARACTER)

## 5.1. Karakterin Rolü

Oyuncu, yerleşimin lideridir.

Lider dövüşür, ama sınırlı biçimde (KARARLAR 80; başlangıç sayıları `data/player/leader.tres`):
- Durduğunda yaklaşık 110 px içindeki zombiye kendiliğinden ateş eder. Yürürken ya da koşarken edemez.
- Üstünde 18 mermi taşır. 6'lık şarjörü 1,5 saniyede doldurur. Mermisi yerleşim stoğundan düşmez.
- Hasarı askerinkinden düşüktür.
- Mermisi ve canı kurulu Karargâh'ın yanında, çatışma yokken bedava dolar.
- Aynı kural gece savunmasında ve gündüz keşifte geçerlidir.
- Uzak yoldan dönerken duvara gece olmadan yetişemeyecek ya da geceyi dışarıda karşılayan lidere görev satırı ve ok en yakın ilk yardım noktasını gösterir; lider sabahı orada bekler (KARARLAR 113). O gece yerleşim lidersiz savunur.

Oyuncunun asıl gücü karar vermek, konumunu seçmek ve topluluğu yönetmektir.

## 5.2. Kontroller

Android dokunmatik kontrolleri:

| Kontrol | İşlev |
|---|---|
| Sanal joystick | Sağa ve sola hareket; sonuna itince yürür, dış halkada kısa süre tutunca koşar |
| Etkileşim butonu | Nesnelerle etkileşim |
| Bağlama duyarlı buton | Kurtarma, inceleme, toplama vb. |
| Menü butonu | Yönetim ve ayarlar |
| Kamera takibi | Karakteri takip eden kamera |

Kontroller farklı ekran boyutlarında kullanılabilir olmalıdır.

## 5.3. Karakter Özellikleri

- Sağlık.
- Taşınan mermi.
- Hareket hızı.
- Dayanıklılık.
- Taşıma kapasitesi.
- Etkileşim mesafesi.

Bu özelliklerin geliştirilmesi ilerleyen aşamalarda değerlendirilebilir.

## 5.4. Karakter Ölümü

Oyuncu karakterinin sağlığı sıfıra düştüğünde lider düşer, çantasındakileri kaybeder ve birkaç saniye sonra Karargâh'ta yarı canla ayağa kalkar. Karargâh henüz kurulmadıysa gece hemen biter ve lider sabah Karargâh iskelesinin yanında kalkar.

Oyun yalnız Karargâh yıkılınca sona erer. Duvarı aşan zombiler Karargâh'a yürüyüp ona vurur; hasar alan Karargâh'ın can çubuğu görünür, saldırı başlayınca alarm verilir.

"Sığınak düştü" ekranından o günün sabah kaydına dönülebilir (ilk gün hariç). Ekranda:
- Gün bilgisi.
- Kurtarılan insan sayısı.
- Toplam kaynaklar.
- Tamamlanan görevler.
- Hayatta kalma süresi.

gösterilebilir.

---

# 6. HAYATTA KALANLAR VE BİRLİK SİSTEMİ (UNIT SYSTEM)

Yerleşimin gelişmesi ve hayatta kalması, kurtarılan insanların doğru görevlendirilmesine bağlıdır.

## 6.1. İşçi (Worker)

Görevleri:
- Odun toplamak.
- Kaynak taşımak.
- İnşaat yapmak.
- Binaları onarmak.
- Üretim alanlarında çalışmak.

## 6.2. Asker (Soldier)

Görevleri:
- Yerleşimi savunmak.
- Zombilere otomatik saldırmak.
- Devriye gezmek.
- Savunma noktalarını korumak.
- Diğer birlikleri korumak.

Oyuncu askerleri doğrudan kontrol etmez. Askerler kendilerine verilen görevlere ve savunma düzenine göre hareket eder.

## 6.3. Doktor (Doctor)

Görevleri:
- Yaralı insanları tedavi etmek.
- Hastanede çalışmak.
- İlaç kullanmak.
- Yaralanma sonrası iyileşme sürecini yönetmek.
- Hastalık ve enfeksiyon risklerini kontrol etmek.

## 6.4. Mühendis (Engineer)

Görevleri:
- Gelişmiş binalar inşa etmek.
- Savunma sistemlerini geliştirmek.
- Elektrik sistemlerini kurmak.
- Jeneratörleri onarmak.
- Mekanik ekipmanları geliştirmek.

## 6.5. Birlik Yapay Zekâsı

Her birlik için durum tabanlı bir yapay zekâ kullanılmalıdır.

Önerilen durumlar:

- Idle
- Moving
- Working
- Returning
- Defending
- Fighting
- Injured
- Resting
- Following
- Repairing

Birliklerin davranışları verilen görevlere göre değişmelidir.

Gündüz, emir almamış askerlerin en çok yarısı, duvarın dışında çalışan köylülerin (çoğunlukla toplananların) yanında nöbet tutar; köylüden önce duvarın içine döner, gece savunmasına katılır (KARARLAR 114).

## 6.6. Birlik Kaybı

Birlikler saldırılarda yaralanabilir. Canı biten birlik çoğunlukla ölmez, bir basamak düşer (KARARLAR 109):
- Asker silahını düşürür ve yaralı köylü olarak içeri kaçar. Silah sabah bedelsiz geri verilir; tek dokunuş yerdeki öteki silahları da uygun köylülere dağıtır, köylü sayısı ikinin altına inmedikçe (KARARLAR 113).
- Köylü, mühendis ve doktor (aynı gece ikinci kez vurulan asker de) kampa kaçar. Ertesi sabahtan sonra kamptan yiyecekle geri çağrılır.
- Hikâye karakterleri, final gecesindeki herkes ve tedavi edilmeyen enfekteler gerçekten ölür.
- Final gecesi, liderin yerleşimde karşıladığı ilk gecedir: karar akşamı lider uzaktaysa o gece sıradan dalga gelir (KARARLAR 117).

Birlik kayıpları:
- Üretim kapasitesini azaltır.
- Savunma gücünü düşürür.
- Yerleşimin moralini etkileyebilir.
- Oyuncuyu yeni insan kurtarmaya teşvik eder.

---

# 7. KAYNAK VE EKONOMİ SİSTEMİ (RESOURCE SYSTEM)

## 7.1. Temel Kaynaklar

| Kaynak | Kullanım |
|---|---|
| Odun | İnşaat ve onarım |
| Metal | Gelişmiş yapılar ve savunma |
| Yiyecek | İnsanların beslenmesi |
| Mühimmat | Silahların ve askerî geliştirmelerin bedeli (savaşta harcanmaz) |
| İlaç | Tedavi ve sağlık |
| Yakıt | Jeneratör ve araçlar |

## 7.2. Kaynak Toplama

Kaynaklar:
- Haritadan toplanabilir.
- Binalarda üretilebilir.
- Terk edilmiş depolardan bulunabilir.
- Görev ödülü olarak kazanılabilir.

## 7.3. Kaynak Tüketimi

Kaynaklar:
- İnşaat.
- Bina geliştirme.
- Birliklerin günlük ihtiyaçları.
- Tedavi.
- Savunma.
- Araştırma.

için kullanılmalıdır.

## 7.4. Ekonomi Dengesi

Ekonomi sistemi oyuncuyu sürekli kaynak aramaya zorlamamalı; ancak kaynakları düşünmeden harcamanın da sonuçları olmalıdır.

Kesin üretim ve tüketim değerleri prototip aşamasında belirlenecektir.

## 7.5. Telsiz İkmali

Dördüncü günden başlayarak Karargâh'ın üstünde bir halka dolar. Dolunca Karargâh'ın yanına ikmal sandığı gelir: yiyecek karşılığı metal ve (nüfusta yer varsa, günde bir kez) bir kişi bırakır. Çabuk ödenirse sonraki ikmal daha erken gelir, ödenmezse bir süre bekleyip gider. Sandık depoya sığan kadar metal verir ve başlığında onu yazar; hiçbir şey bırakmayacaksa (depo dolu, kişi gelmiyor) bedel istemez. Onuncu günden sonra, stok bedelin iki katına yetiyorsa ikmal büyük gelir: odun, metal ve yiyecek ister, o gece askerlerin hasarını az da olsa artırır. Deposu küçük yerleşime olağan ikmal gelmeye devam eder. Görev satırı, lider yerleşimdeyken bedeli ödenebilen ikmali söyler ve ok sandığı gösterir: olağan ikmal yıkılan giderildikten hemen sonra, büyük ikmal yapılacak başka iş kalmayınca. Bırakılan metal sandığın, gelen kişi kendi üstünde simgeyle görünür. Sayılar `data/economy/supply.tres`, karar `docs/KARARLAR.md` 115 ve 116.

---

# 8. İNŞA SİSTEMİ (BUILDING SYSTEM)

## 8.1. İnşaat Mantığı

İnşaat sistemi Kingdom Two Crowns benzeri bir yapıda olacaktır.

Oyuncu haritada belirlenmiş inşa noktalarını keşfeder.

Bu noktalarda:
- Uygun kaynaklar harcanır.
- İnşaat başlatılır.
- İşçiler otomatik olarak çalışmaya başlar.
- İnşaat tamamlandığında yapı kullanılabilir hâle gelir.

Oyuncu istediği yere serbestçe bina yerleştiremez.

## 8.2. Önerilen Binalar

| Bina | Görev |
|---|---|
| Ana Karargâh | Yerleşimin merkezi |
| Depo | Kaynak saklama |
| Odun Atölyesi | Odun işleme |
| Gıda Üretim Alanı | Yiyecek üretimi |
| Metal Atölyesi | Metal işleme |
| Kışla | Asker yetiştirme (ilk asker Karargâh'taki silah askısından) |
| Gözetleme Kulesi | Savunma |
| Savunma Duvarı | Zombi saldırılarını engelleme |
| Mühimmat Atölyesi | Asker hasarını artırma, her sabah bir silahlık mühimmat |
| Hastane | Tedavi |
| İlaç Deposu | Tıbbi malzeme saklama |
| Mühendislik Atölyesi | Gelişmiş üretim |
| Jeneratör | Elektrik üretimi |
| Tamir İstasyonu | Yapı ve ekipman onarımı |

Bütün binaların ilk sürümde bulunması zorunlu değildir.

## 8.3. Bina Geliştirme

Binalar seviye atlayabilir.

Örnek:
- Daha yüksek üretim kapasitesi.
- Daha fazla depolama alanı.
- Daha dayanıklı savunma.
- Daha hızlı inşaat.
- Yeni üretim seçenekleri.

Kilometre taşı bonusu: Karargâh seviye atlayınca ve dış duvar halkası tamamlanınca Karargâh'ın yanındaki panoda üç bonustan biri seçilir (daha hızlı toplama, ucuz silah, hızlı inşa ve onarım, geniş depo, hızlı iyileşme; savunma çarpanı yoktur). Seçim oyunu durdurmaz ve bekleyebilir; görev satırı, lider yerleşimdeyken ve yıkılan giderilmişken panoyu gösterir. Liste `data/milestones/bonuses.tres`, karar `docs/KARARLAR.md` 115 ve 116.

---

# 9. SAVAŞ VE ZOMBİ SİSTEMİ (COMBAT & ENEMIES)

## 9.1. Savaş Sistemi

Savaşın ağırlığını birlikler, savunma yapıları ve otomatik sistemler taşır. Lider dururken kendiliğinden ateş ederek destek olur (5.1); oyuncu hedef seçmez, düğmeye basmaz.

Askerler:
- Zombileri algılar.
- Hedef seçer.
- Saldırı gerçekleştirir.
- Mermisi bitmez; atış stok harcamaz.
- Gerekirse pozisyon değiştirir.

## 9.2. Zombi Türleri

### Walker
- Yavaş hareket eder.
- Düşük saldırı hızı.
- Standart düşman türü.
- Kalabalık gruplar hâlinde tehlikelidir.

### Runner
- Hızlı hareket eder.
- Savunma hattına çabuk ulaşır.
- Düşük dayanıklılığa sahip olabilir.

### Brute
- Yüksek dayanıklılığa sahiptir.
- Duvarlara ve yapılara ciddi zarar verir.
- Ağır savunma gerektirir.

### Spitter
- Uzaktan saldırı yapar.
- Savunma hattının arkasındaki birlikleri tehdit edebilir.

### Special Infected
- Özel yeteneklere sahip nadir düşmanlar.
- Belirli hikâye ve ilerleme aşamalarında ortaya çıkar.

## 9.3. Zombi Yapay Zekâsı

Zombiler:
- Oyuncuyu algılayabilir.
- Yerleşimi hedef alabilir.
- Savunma yapılarına saldırabilir.
- Birliklere saldırabilir.
- Farklı davranış durumlarına geçebilir.

## 9.4. Saldırı Dengelemesi

Saldırıların zorluğu:
- Oyuncunun ilerlemesi.
- Yerleşimin büyüklüğü.
- Gün sayısı.
- Savunma seviyesi.
- Hikâye aşaması.

gibi faktörlere göre belirlenebilir.

---

# 10. TEKNOLOJİ VE GELİŞİM SİSTEMİ (TECH TREE)

Oyuncu belirli binalar ve kaynaklar aracılığıyla yeni teknolojiler açabilir.

Önerilen araştırmalar:

### Savunma
- Gelişmiş duvarlar.
- Güçlendirilmiş gözetleme kuleleri.
- Daha etkili savunma sistemleri.

### Üretim
- Daha hızlı kaynak üretimi.
- Daha büyük depolar.
- Verimli üretim yöntemleri.

### Sağlık
- Gelişmiş tedavi.
- İlaç üretimi.
- Yaralıların daha hızlı iyileşmesi.

### Mühendislik
- Jeneratör geliştirmeleri.
- Elektrik sistemleri.
- Mekanik savunmalar.

### Askerî
- Asker eğitimi.
- Silah geliştirmeleri.
- Mühimmat verimliliği.

Teknoloji ağacı oyunun ilerleyişine göre açılmalıdır.

---

# 11. HİKÂYE VE GÖREV SİSTEMİ (STORY & QUEST SYSTEM)

## 11.1. Hikâye Temeli

Dünya, bilinmeyen bir salgın nedeniyle çökmüştür.

İnsanların büyük bölümü zombiye dönüşmüş, şehirler terk edilmiş ve hayatta kalan küçük topluluklar güvenli yerleşimler kurmaya başlamıştır.

Oyuncu, küçük bir grupla başladığı yolculukta hem insanları kurtarmaya hem de salgının gerçek nedenini araştırmaya çalışır.

## 11.2. Hikâyenin İlerlemesi

Önerilen hikâye aşamaları:

1. İlk sığınağın kurulması.
2. Hayatta kalanlarla tanışma.
3. İlk büyük zombi saldırısı.
4. Terk edilmiş kasabaların keşfi.
5. Askerî bölgeye ulaşma.
6. Salgının geçmişine ilişkin ipuçlarının bulunması.
7. Daha büyük insan topluluklarıyla karşılaşma.
8. Yer altı tesisinin keşfi.
9. Salgının gerçek nedeninin ortaya çıkması.
10. Son bölgeye ulaşılması ve final.

## 11.3. Görev Türleri

- Kaynak toplama.
- İnsan kurtarma.
- Bölge keşfi.
- Bina onarma.
- Savunma hazırlığı.
- Belirli bir düşmanı etkisiz hâle getirme.
- Hikâye belgelerini bulma.
- Yeni bölgeye ulaşma.

## 11.4. Hikâye Anlatımı

Hikâye şu araçlarla anlatılabilir:
- Diyaloglar.
- Kısa ara sahneler.
- Bulunan belgeler.
- Ses kayıtları.
- Çevresel hikâye anlatımı.
- Kurtarılan karakterlerin kişisel hikâyeleri.

## 11.5. Final

Oyun tamamlanabilir bir hikâyeye sahip olacaktır.

Final, oyuncunun ilerlemesi ve aldığı önemli kararlarla ilişkilendirilebilir.

Kesin final senaryosu henüz belirlenmemiştir.

---

# 12. ÖLÜM VE SONUÇ SİSTEMİ (DEATH & CONSEQUENCES)

Oyunu yalnız Karargâh'ın yıkılması bitirir (bölüm 5.4).

Bunun dışında:
- Birlikler kaybedilebilir (kademeli, bölüm 6.6).
- Binalar yıkılabilir.
- Kaynaklar tükenebilir.
- Yerleşimin savunması zayıflayabilir.
- Görevler başarısız olabilir.
- Bazı karakterler kalıcı olarak kaybedilebilir.

Oyuncunun kararları uzun vadeli sonuçlar doğurmalıdır.

---

# 13. GRAFİK TASARIMI (ART DIRECTION)

## 13.1. Genel Stil

Oyun detaylı, atmosferik ve yoğun pixel art grafiklere sahip olacaktır.

Görsel referanslar:
- Until We Die
- Kingdom Two Crowns

Kingdom Two Crowns'un yatay perspektif ve sade kontrol yaklaşımı; Until We Die'ın daha yoğun, detaylı ve karanlık atmosferi referans alınacaktır.

Bu oyunların görsel varlıkları doğrudan kopyalanmayacaktır.

## 13.2. Görsel Özellikler

- Detaylı pixel art.
- Katmanlı arka planlar.
- Parallax efektleri.
- Karanlık ve atmosferik çevre tasarımı.
- Akıcı karakter animasyonları.
- Farklı zombi animasyonları.
- Işık ve gölge efektleri.
- Gündüz ve gece renk farklılıkları.
- İnşa ve yıkım animasyonları.

## 13.3. Karakter Animasyonları

Oyuncu:
- Idle
- Walk
- Run
- Interact
- Injured
- Death

Zombiler:
- Idle
- Walk
- Run
- Attack
- Hit
- Death

Birlikler:
- Idle
- Walk
- Work
- Attack
- Defend
- Injured
- Death

## 13.4. Pixelbolt Kullanımı

Pixelbolt, pixel art üretiminde kullanılacak temel araçlardan biridir.

Kullanım alanları:
- Karakter sprite'ları.
- Zombi sprite'ları.
- Birlik sprite'ları.
- Bina görselleri.
- Çevre nesneleri.
- Sprite sheet'ler.
- Animasyon kareleri.
- UI ikonları.
- Görsel efektler.

Pixelbolt tarafından üretilen varlıklar oyunun görsel standartlarına göre kontrol edilmeli ve gerektiğinde düzenlenmelidir.

## 13.5. Görsel Tutarlılık

Tüm varlıklar ortak bir Art Bible'a uymalıdır.

Belirlenmesi gereken standartlar:
- Pixel ölçeği.
- Karakter yükseklikleri.
- Renk paleti.
- Kontur kullanımı.
- Işık yönü.
- Gölgelendirme.
- Animasyon kare sayıları.
- Sprite sheet düzeni.
- Zemin ve çevre ölçekleri.

---

# 14. SES TASARIMI (AUDIO DESIGN)

Ses tasarımı oyunun atmosferini desteklemelidir.

## 14.1. Ortam Sesleri
- Rüzgâr.
- Yağmur.
- Uzak zombi sesleri.
- Orman sesleri.
- Terk edilmiş şehir atmosferi.
- Gece ortamı.

## 14.2. Oyun Sesleri
- İnşaat sesleri.
- Kaynak toplama.
- Ayak sesleri.
- Silah sesleri.
- Zombi saldırıları.
- Yaralanma sesleri.
- UI etkileşimleri.

## 14.3. Müzik

- Gündüz daha sakin ve melankolik.
- Gece daha gergin ve tehditkâr.
- Önemli hikâye anlarında atmosferik müzik.
- Finalde hikâyeye uygun özel müzik.

---

# 15. KULLANICI ARAYÜZÜ (UI / UX)

## 15.1. Ana Oyun Ekranı

Ekranda gösterilecek bilgiler:
- Gün sayısı.
- Saat / gündüz-gece göstergesi.
- Odun miktarı.
- Metal miktarı.
- Yiyecek miktarı.
- Mühimmat, ilaç ve yakıt miktarı (ilgili bina kurulunca ya da o kaynak gerekince; ilaç, yerleşime doktor katılınca da).
- Oyuncu sağlığı.
- Aktif görev.

## 15.2. Yönetim Ekranı

- Nüfus bilgisi.
- İşçi sayısı.
- Asker sayısı.
- Doktor sayısı.
- Mühendis sayısı.
- Kaynak durumu.
- Bina listesi.
- Üretim bilgileri.
- Birlik görevleri.

## 15.3. İnşaat Ekranı

- Mevcut inşa noktaları.
- İnşa edilebilir yapılar.
- Gerekli kaynaklar.
- İnşaat süresi.
- Bina geliştirme seçenekleri.

## 15.4. Görev Ekranı

- Ana görevler.
- Yan görevler.
- Görev açıklamaları.
- Görev ilerlemesi.
- Görev ödülleri.

## 15.5. Mobil Kullanılabilirlik

- Landscape ekran düzeni.
- Farklı ekran oranlarına uyum.
- Dokunmatik butonlar.
- Okunabilir yazı boyutları.
- Güvenli ekran alanları.
- Gereksiz ekran kalabalığından kaçınma.
- Yönetim ekranlarında kolay gezinme.

---

# 16. KAYIT SİSTEMİ (SAVE SYSTEM)

Oyun yerel kayıt sistemine sahip olacaktır.

Kaydedilecek veriler:
- Oyuncu konumu.
- Oyuncu sağlığı.
- Gün ve saat.
- Kaynak miktarları.
- Kurtarılan insanlar.
- Birlik görevleri.
- Bina durumları.
- Açılan bölgeler.
- Teknoloji ilerlemesi.
- Görev ilerlemesi.
- Hikâye bayrakları.

Kayıt sistemi:
- Manuel kayıt (otomatik kayıtlar üzerine yazmaz).
- Her sabah otomatik kayıt.
- Önemli olaylarda güvenli kayıt.
- Uygulama kapandığında veri kaybını önleme.

Kayıt dosyaları bozulmaya karşı kontrollü biçimde yönetilmelidir.

---

# 17. TEKNİK MİMARİ (TECHNICAL ARCHITECTURE)

## 17.1. Oyun Motoru

Godot 4.x kullanılacaktır.

Nedenleri:
- 2D oyun geliştirme için uygun olması.
- GDScript'in hızlı geliştirme sağlaması.
- Android dışa aktarma desteği.
- Açık kaynak olması.
- Pixel art projelerine uygun iş akışı.
- Hafif ve modüler mimari.

## 17.2. Programlama

GDScript kullanılacaktır.

Kod:
- Modüler olmalı.
- Tekrar kullanılabilir olmalı.
- Gereksiz bağımlılıklardan kaçınmalı.
- Anlaşılır isimlendirme kullanmalı.
- Küçük sistemlere ayrılmalı.
- Hata kontrolü içermelidir.

## 17.3. Önerilen Proje Yapısı

    SonSinir/
    ├── assets/
    │   ├── characters/
    │   ├── zombies/
    │   ├── units/
    │   ├── buildings/
    │   ├── environment/
    │   ├── ui/
    │   ├── effects/
    │   └── audio/
    ├── scenes/
    │   ├── player/
    │   ├── units/
    │   ├── enemies/
    │   ├── buildings/
    │   ├── world/
    │   ├── ui/
    │   └── systems/
    ├── scripts/
    │   ├── player/
    │   ├── ai/
    │   ├── economy/
    │   ├── combat/
    │   ├── progression/
    │   └── save/
    ├── data/
    ├── resources/
    ├── addons/
    ├── audio/
    └── project.godot

## 17.4. Temel Sistemler

- Player Controller
- Camera Controller
- Interaction System
- Day Night Manager
- Resource Manager
- Inventory System
- Building System
- Unit Manager
- Unit AI
- Zombie AI
- Combat System
- Wave Manager
- Quest Manager
- Story Manager
- Technology Manager
- Region Manager
- Save Manager
- Audio Manager
- UI Manager

## 17.5. Android Teknik Gereksinimleri

- Android hedef platformu.
- APK ve AAB dışa aktarma.
- Landscape yönü.
- Farklı çözünürlük ve ekran oranlarına uyum.
- Dokunmatik giriş desteği.
- Android Safe Area desteği.
- Uygulama duraklatma ve devam ettirme yönetimi.
- Yerel kayıt sistemi.
- Mobil GPU ve RAM optimizasyonu.
- Cihaz performansına göre grafik ayarları.

## 17.6. Performans Hedefleri

- Hedef: 60 FPS.
- Alternatif: 30 FPS.
- Optimize edilmiş sprite sheet kullanımı.
- Gereksiz fizik hesaplamalarının azaltılması.
- Görünmeyen nesnelerin işlem yükünün azaltılması.
- Büyük haritalarda bölgesel yükleme.
- Gereksiz animasyon ve parçacıkların sınırlandırılması.
- Düşük donanımlı Android cihazların desteklenmesi.

Hedef çözünürlük ve minimum cihaz gereksinimleri gerçek cihaz testlerinden sonra kesinleştirilecektir.

---

# 18. MVP – İLK OYNANABİLİR SÜRÜM

Oyunun tamamını geliştirmeden önce küçük ama oynanabilir bir prototip hazırlanmalıdır.

## 18.1. MVP İçeriği

### Oyuncu
- Tek oyuncu karakteri.
- Sağa ve sola hareket.
- Kamera takibi.
- Dokunmatik joystick.
- Etkileşim sistemi.

### Dünya
- Tek test haritası.
- Sağ ve sola keşif.
- Sabit inşa noktaları.
- Basit çevre nesneleri.

### Zaman Sistemi
- Gündüz.
- Gece.
- Otomatik zaman geçişi.

### Kaynak
- Odun.
- Metal.

### İnşaat
- Üç inşa noktası.
- İki farklı bina.
- Basit inşaat süreci.

### Birlikler
- İşçi.
- Asker.
- Basit görev sistemi.

### Zombiler
- Walker.
- Runner.
- Basit düşman yapay zekâsı.

### Savaş
- Askerlerin otomatik saldırısı.
- Basit düşman dalgaları.
- Savunma sistemi.

### UI
- Kaynak göstergeleri.
- Gün ve saat göstergesi.
- Oyuncu sağlık göstergesi.
- Yönetim arayüzünün temel hâli.

### Kayıt
- Manuel kayıt.
- Otomatik kayıt.

### Oyun Sonu
- Oyuncu ölümü.
- Game Over ekranı.
- Yeniden başlatma.

## 18.2. MVP Başarı Kriterleri

MVP tamamlandığında:
- Oyuncu Android cihazında hareket edebilmelidir.
- Dokunmatik kontroller sorunsuz çalışmalıdır.
- Oyuncu kaynak toplayabilmelidir.
- İnşaat noktaları kullanılabilmelidir.
- İşçiler görevlerini yapabilmelidir.
- Askerler zombilere otomatik saldırabilmelidir.
- Gündüz/gece döngüsü çalışmalıdır.
- Gece saldırıları gerçekleşmelidir.
- Karargâh yıkıldığında "Sığınak düştü" ekranı açılmalıdır.
- Kayıt ve yükleme çalışmalıdır.
- Oyun hedeflenen Android cihazlarda kararlı çalışmalıdır.

---

# 19. GELİŞTİRME YOL HARİTASI (ROADMAP)

## Aşama 1 – Ön Üretim
- GDD hazırlanması.
- Art Bible hazırlanması.
- Teknik mimari belirlenmesi.
- Grafik standartlarının belirlenmesi.
- Pixelbolt üretim iş akışının kurulması.

## Aşama 2 – Temel Prototip
- Godot projesi.
- Oyuncu hareketi.
- Kamera.
- Etkileşim.
- Android dokunmatik kontrolleri.
- İlk test haritası.

## Aşama 3 – Yerleşim Yönetimi
- Kaynak toplama.
- Kaynak yönetimi.
- İnşaat sistemi.
- İşçi AI.
- Bina sistemi.

## Aşama 4 – Savaş Sistemi
- Asker AI.
- Zombi AI.
- Otomatik saldırı.
- Gece saldırıları.
- Savunma sistemi.

## Aşama 5 – Dünya ve Keşif
- Büyük harita.
- Bölge sistemi.
- Yeni kaynaklar.
- Kurtarılabilir insanlar.
- Yeni binalar.

## Aşama 6 – Hikâye ve İlerleme
- Ana görevler.
- Yan görevler.
- Diyalog sistemi.
- Teknoloji ağacı.
- Bölge açma sistemi.
- Final senaryosu.

## Aşama 7 – Optimizasyon ve Yayın
- Android performans testleri.
- Farklı cihazlarda test.
- UI düzenlemeleri.
- Ses ve grafik iyileştirmeleri.
- APK/AAB hazırlığı.
- Google Play yayını.

---

# 20. YAPAY ZEKÂ İLE GELİŞTİRME KURALLARI (AI DEVELOPMENT RULES)

Bu proje yapay zekâ destekli geliştirme araçlarıyla yürütülebilir.

Bu nedenle aşağıdaki kurallar geliştirme boyunca geçerli olmalıdır.

## 20.1. GDD Kaynak Dosyadır

- Bu GDD oyunun temel tasarım kaynağıdır.
- GDD'de olmayan özellikler izinsiz eklenmemelidir.
- Tasarım değişiklikleri belgelenmelidir.
- Çelişki durumunda kullanıcıdan onay alınmalıdır.

## 20.2. Mevcut Projeyi İncele

Kod yazmaya başlamadan önce:
- Proje dosyalarını incele.
- Mevcut sahneleri kontrol et.
- Kullanılan sistemleri analiz et.
- Mevcut kodun çalışma mantığını anla.
- Aynı işlevi yapan gereksiz sistemler oluşturma.

## 20.3. Küçük ve Test Edilebilir Geliştirme

- Büyük sistemleri tek seferde yazma.
- Her özelliği küçük parçalara böl.
- Her aşamada test et.
- Çalışan sistemleri bozma.
- Yeni sistemleri mevcut mimariye uygun geliştir.

## 20.4. Grafik Üretim Kuralları

- Tüm karakterler aynı pixel art standardını kullanmalıdır.
- Sprite boyutları tutarlı olmalıdır.
- Animasyon kareleri düzenli olmalıdır.
- Transparan arka plan kullanılmalıdır.
- Sprite sheet düzenleri belgelenmelidir.
- Geçici görseller ile final varlıkları ayrılmalıdır.
- Pixelbolt tarifleri ve üretim ayarları proje içinde saklanmalıdır.

## 20.5. Android Önceliği

- Her özellik Android düşünülerek geliştirilmelidir.
- Fare ve klavye kontrollerine bağımlı sistem oluşturulmamalıdır.
- Dokunmatik kontroller sürekli test edilmelidir.
- Farklı ekran oranları kontrol edilmelidir.
- Mobil performans göz önünde bulundurulmalıdır.
- Gereksiz yüksek çözünürlüklü varlıklardan kaçınılmalıdır.

## 20.6. Kod Kalitesi

- Anlaşılır isimlendirme.
- Modüler mimari.
- Tek sorumluluk prensibi.
- Gereksiz kod tekrarından kaçınma.
- Hata yönetimi.
- Performans kontrolü.
- Kullanılmayan dosyaların temizlenmesi.

## 20.7. Git Kullanımı

- Her önemli özellik ayrı commit olarak kaydedilmelidir.
- Çalışan sistemler korunmalıdır.
- Büyük değişikliklerden önce mevcut durum kaydedilmelidir.
- Test edilmemiş özellikler tamamlandı olarak işaretlenmemelidir.

## 20.8. Tamamlanma Kriteri

Bir özellik ancak:
1. Kodlandığında.
2. Projeye entegre edildiğinde.
3. Hatasız çalıştığı test edildiğinde.
4. Android cihazda kontrol edildiğinde.
5. Gerekli belgeleri güncellendiğinde.

tamamlanmış kabul edilmelidir.

---

# 21. HENÜZ KESİNLEŞMEMİŞ TASARIM KARARLARI

Aşağıdaki konular geliştirme sürecinde prototip ve test sonuçlarına göre belirlenecektir:

- Oyunun toplam bölüm ve bölge sayısı.
- Gerçek zamanlı bir günün dakika cinsinden uzunluğu.
- Maksimum nüfus.
- Birlik işe alma maliyetleri.
- Kaynak üretim ve tüketim oranları.
- Binaların kesin maliyetleri.
- Zombi sağlık ve saldırı değerleri.
- Oyuncunun başlangıç özellikleri.
- Teknoloji ağacının kapsamı.
- Ana karakterin geçmişi.
- Salgının gerçek nedeni.
- Hikâyedeki önemli karakterler.
- Final senaryosu.
- Minimum Android cihaz gereksinimleri.
- Nihai ekran çözünürlüğü ve grafik kalite seçenekleri.

Bu kararlar, erken aşamada gereksiz yere sabitlenmemelidir.

---

# PROJE ÖZETİ

**Son Sınır**, zombi kıyametinde küçük bir topluluğun liderliğini üstlendiğimiz, gündüz keşif ve yerleşim yönetimi, gece savunma üzerine kurulu, detaylı pixel art grafiklere sahip, hikâye odaklı bir 2D hayatta kalma strateji oyunudur.

Oyuncu yönetir, keşfeder, karar verir; gerektiğinde durup sınırlı mermisiyle savunmaya katılır.

**Temel Tasarım İlkesi:**
İnsanlığı kurtarmak için savaşmak zorunda değilsin. Onları hayatta tutmak zorundasın.

**Proje:** Son Sınır  
**GDD:** v0.2  
**Platform:** Android Only  
**Motor:** Godot 4.x  
**Durum:** Ön üretim / Tasarım aşaması
