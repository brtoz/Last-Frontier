# Tasarım Kararları

GDD'de karşılığı olmayan, kullanıcının onayladığı kararlar. Bölüm oturumları bunlara uyar; değiştirmek için kullanıcı onayı gerekir.

| # | Tarih | Konu | Karar | Kaynak |
|---|---|---|---|---|
| 1 | 2026-12-17 | Gün doğumunda kalan zombiler | Doğdukları kenara çekilip kaybolur. Çekilirken vurulabilirler. `wave_cleared` yayılmaz. | C |
| 2 | 2026-12-17 | Gözetleme Kulesi | Zombileri durdurmaz ve zombiler kuleyi hedeflemez (yıkılamaz). Yolu yalnızca duvar keser. | B |
| 3 | 2026-12-17 | Zombi hedefleme | Algı menzilindeki oyuncuya veya birliğe, yerleşimin ters yönünde olsa bile yönelir (GDD 9.3). | C |
| 4 | 2026-12-17 | Görsel standartlar | Art Bible v1 onaylandı: oyuncu 32 px, 48x48 kare, 48 renkli palet, gündüz/gece tek görsel seti + renk filtresi. | G |
| 5 | 2026-12-17 | MVP binaları | Savunma Duvarı ve Gözetleme Kulesi. | Koordinatör |
| 6 | 2026-12-17 | İptal edilen inşaat | Maliyet tamamen iade edilir (varsayılan; kullanıcı itiraz etmedi). | B |
| 7 | 2026-12-17 | Asker dağılımı | İki ve daha fazla asker sol/sağa dengeli dağılır; kule en çok 2 asker alır, fazlası duvar hattına. | D |
| 8 | 2026-12-17 | Tek asker | Gece merkezde bekler, zombinin yaklaştığı yana geçer (duvarın iç tarafına kadar). Gündüz merkez. | Kullanıcı |
| 9 | 2026-12-17 | Askerlerin gündüz ateşi | Askerler gündüz de menzildeki (geri çekilen) zombilere ateş eder. | D |
| 10 | 2026-12-17 | Kurtarma | Kurtarılan kişi bulunduğu yerde işçi olarak katılır. Hayatta kalanlar x = -1480, -760, 880, 1620. | D |
| 11 | 2026-12-17 | Yönetim ekranı | Açıkken oyun duraklar. Menü butonu bırakılınca açar/kapatır; ekranda ayrıca "Kapat" butonu var. | E |
| 12 | 2026-12-17 | Game Over | "Toplam kaynak" o anki stoktur. Görev satırı yok (görev sistemi MVP'de yok). | E |
| 13 | 2026-12-17 | Arayüz kenar boşluğu | Güvenli alan + 12 px (dokunmatik kontrollerle tutarlı). ART-BIBLE'daki 24 px önerisi yerine (koordinatör kararı, kullanıcıya ayrıca sorulmadı). | E |
| 14 | 2026-12-17 | Game Over ve kayıt | Ölünce kayıt (ana, yedek) silinir; "Yeniden Başla" yeni oyun açar. Ölüm kalıcıdır. | Kullanıcı |
| 15 | 2026-12-17 | Gece kaydı | Zombiler kaydedilmez. Gece kaydedilen oyun açılınca o gecenin dalgası baştan başlar. Manuel kayıt gece de serbest. | Kullanıcı |
| 16 | 2026-12-17 | Otomatik kayıt | Gün doğumu, bina tamamlanması, kurtarma (en az 5 sn arayla) ve uygulama arka plana alınınca/kapanırken. Açılışta kayıt varsa kaldığı yerden devam. | F |
| 17 | 2026-12-17 | Aşama 5 bölgeleri | Başlangıç Yerleşimi, Terk Edilmiş Kasaba, Orman, Askerî Kontrol Noktası. Diğer 5 bölge sonraki aşamada. | Kullanıcı |
| 18 | 2026-12-17 | Doktor ve Mühendis | Aşama 5'te gelir (yaralanma, tedavi, onarım, gelişmiş binalar). | Kullanıcı |
| 19 | 2026-12-17 | Yiyecek | Her gün doğumunda kişi başı 1 yiyecek. Yetmezse aç kalanlar o gün yavaş çalışır ve az hasar verir; açlıktan ölüm yok. | Kullanıcı |
| 20 | 2026-12-17 | Brute ve Spitter | Sonraki aşamaya kaldı. Aşama 5'te bölgelerde yalnızca Walker/Runner grupları. | Kullanıcı |
| 21 | 2026-12-18 | Mühimmat dengesi | Başlangıç mühimmatı 80 (temel kapasite 100); Mühimmat Atölyesi'ni işçi kurar (ön şart Mühendislik Atölyesi), Hastane mühendis ister; mühimmatsız yakın dövüş 6 hasar. | Kullanıcı |
| 22 | 2026-12-18 | Gündüz karşılaşmaları | Dolaşan zombi grupları yalnızca oyuncuyu hedefler (kurtarılanlar ve işçiler güvende). Ödül noktada grup dururken bekler; oyuncu atlatıp alabilir, alınınca 3 gün sonra yenilenir. Gruplar gece de dolaşır; Başlangıç'ta karşılaşma yok. | Kullanıcı |
| 23 | 2026-12-18 | Dalga A/B bölüm kararları | H, I, J, K, L raporlarındaki "onay bekliyor" kararları olduğu gibi kabul edildi (mühimmat uyarı eşiği 10, "İşçi → Asker" metni dahil). | Kullanıcı |
| 24 | 2026-12-18 | Hikâye | `docs/HIKAYE.md` taslağı onaylandı (SINIR-7, karakterler, 10 bölüm, iki karar, iki final). | Kullanıcı |
| 25 | 2026-12-18 | Bölgeler (Aşama 6) | Kalan 5 bölge (Hastane, Sanayi, Yer Altı Tesisi, Şehir Merkezi, Son Sığınak) bu aşamada. | Kullanıcı |
| 26 | 2026-12-18 | Teknoloji ağacı | Araştırma binası + kaynak + gündüz çalışmasıyla tamamlanan araştırmalar; bazı dallar görev/bölgeyle açılır. | Kullanıcı |
| 27 | 2026-12-18 | Brute, Spitter, Denek 0 | Bu aşamada. Denek 0 hikâye gecesinde yerleşime saldırır. ("Oyuncu saldıramaz" kısmı 80 ile değişti.) | Kullanıcı |
| 28 | 2026-12-18 | Araç | Askerî'de bulunan araç mühendisçe onarılır; gündüz yakıt harcayarak açık bölgelere hızlı yolculuk. | Kullanıcı (plan onayı) |
| 29 | 2026-12-18 | Dalga A varsayılanları | M/N/O/P raporlarındaki küçük kararlar onaylandı (ödül taşması kaybolur, araştırma iptalinde tam iade, yakıt 1/1500 px, Erdem asker, Hastane kapısı 12 metal + mühendis işi, Jeneratör günlük 1 yakıt vb.; ayrıntı `ENTEGRASYON-ASAMA6-A.md` ve bölüm raporları). | Kullanıcı |
| 30 | 2026-12-18 | Denek 0 | Ortaya çıkınca öldürülene kadar her gece gelir. | Kullanıcı |
| 31 | 2026-12-18 | Araştırma Masası maliyeti | Değişmez; ne zaman kurulacağı oyuncunun stratejik seçimi. | Kullanıcı |
| 32 | 2026-12-18 | Final gecesi | Temizlenemezse üs ayakta kaldıkça ertesi gece tekrar gelir. | Kullanıcı |
| 33 | 2026-12-18 | Mühendis yetiştirme | Mühendislik Atölyesi kuruluyken bir işçi mühendise çevrilebilir (tek yönlü). Kemal ölse de Hastane kapısı ve araç onarımı yapılabilir; hikâye kilitlenmez. | Kullanıcı |
| 34 | 2026-12-18 | Dalga B varsayılanları | Q ve R raporlarındaki "onay bekliyor" kararları onaylandı (zorla dalında Sanayi'den 6 Walker + 4 Runner + 1 Brute, teslimde final hemen, jeneratör 4 yakıt, diyalogda dokunmatik kontroller gizli, "Yeni Oyun" kaydı siler vb.). | Kullanıcı |
| 35 | 2026-12-18 | Hikâye metinleri | Q'nun taslak metinleri (55 diyalog, 17 belge, sonsöz) şimdilik kalır; sonra düzenlenebilir. | Kullanıcı |
| 36 | 2026-12-18 | Uzak işler | Duvar dışında işe gidip dönen birlikler 2,5 kat hızlı yürür (dövüş ve savunmada değil); uzak barikatlar bir gündüzde açılabilir. | Kullanıcı |
| 37 | 2026-12-18 | Geç oyun dengesi | Final gecesi 80 → 45 zombi; 8. günden sonraki ek artış günde 2 → 1; normal dalga üst sınırı 60 → 44 (final en büyük dalga kalır). | Kullanıcı |
| 38 | 2026-12-18 | Final gecesi süresi | Final gecesinde sabah, dalga tamamen öldürülene kadar gelmez (saat şafaktan önce bekler; güvenlik sınırı gece süresinin 2 katı, aşılırsa KARARLAR 32 gibi ertesi gece tekrar). | Kullanıcı |
| 39 | 2026-12-18 | Aşama 7 grafik | (43 ile değişti) Gerçek sprite'lar PixelLab ile üretilir (Art Bible'a göre, palete eşlenir); üretimi koordinatör yapar, önce örnekler onaya sunulur. | Kullanıcı |
| 40 | 2026-12-18 | Aşama 7 ses | Ses efektleri, ortam ve müzik ElevenLabs ile üretilir; önce örnekler onaya sunulur. | Kullanıcı |
| 41 | 2026-12-18 | APK | Aşamanın sonunda hazırlanır. | Kullanıcı |
| 42 | 2026-12-18 | Google Play | Yayın sonraki aşamada, cihaz testlerinden sonra. | Kullanıcı |
| 43 | 2026-12-18 | Görsel üretim aracı (39'un yerine) | Bütün görseller Pixelbolt ile üretilir (yerel, kredi harcamaz); ElevenLabs yalnızca ses için. Renkler serbest (48 renklik palete eşleme yok), Art Bible renk kimlikleri geçerli. Üretim üç varlık oturumuna bölündü: V1 karakterler, V2 binalar ve nesneler, V3 arka planlar ve efektler. | Kullanıcı |
| 44 | 2026-12-18 | Aşama 7 Dalga A varsayılanları | S, T, U, W, V1, V2, V3 raporlarındaki "onay bekliyor" kararları onaylandı (ölümde bağımsız ceset, DÜŞÜK kalitede 640x360 çizim, ilk açılışta otomatik kalite eşikleri, adım/çekiç ses varyantları, Denek 0 animasyon tablosu, Pixelbolt 0.26.0 sabit, toplanabilirde parıltı, hastane haçı soluk kırmızı, askerî bölge zeytin-gri vb.; ayrıntı `ENTEGRASYON-ASAMA7-A.md` ve bölüm raporları). İpucu bayrağının Settings'e taşınması Dalga B'de ele alınır. Mevcut görsel tarz kalır. | Kullanıcı |
| 45 | 2026-12-18 | Leyla ölürse | Sonraki diyaloglarda Leyla'nın replikleri "Leyla'nın Notları" olarak gelir: oyuncu onun bıraktığı notları okur; ilk seferde ölümüne kısaca değinilir. | Kullanıcı |
| 46 | 2026-12-18 | Aşama 7 Dalga B yapısı | İki paralel oturum: X1 Arayüz cilası (ikonlar, portreler, HUD, menü çizimi) ve X2 Oyun cilası (efektler, ışıklar, zemin, Leyla, kilitler, ek saldırı API'si); koordinatör aynı anda debug APK'yı hazırlar. | Kullanıcı |
| 47 | 2026-12-19 | Aşama 7 Dalga B varsayılanları | X1 ve X2 raporlarındaki "onay bekliyor" kararları onaylandı (HUD'da kaynak adı yerine ikon, telsiz ve bilinmeyen için ayrı portre, uygulama simgesi duvar + kamp ateşi, DÜŞÜK'te yalnız sprite efekt, pencere ışıkları her kalitede, kilit metinleri "Bölüm N'yi bitir", Leyla'nın Notları taslak metinleri vb.; ayrıntı `ENTEGRASYON-ASAMA7-B.md` ve bölüm raporları). | Kullanıcı |
| 48 | 2026-12-19 | Dağıtım modeli | Ücretsiz, reklamsız; veri toplanmaz. | Kullanıcı |
| 49 | 2026-12-19 | Dil | Türkçe + İngilizce; ilk açılışta cihaz diline göre, ayarlardan değiştirilebilir. | Kullanıcı |
| 50 | 2026-12-19 | Denge zamanı | Zorluk/denge düzeltmesi kullanıcının cihaz testinden sonra (Aşama 8 Dalga B). | Kullanıcı |
| 51 | 2026-12-19 | Google Play | Play Console hesabı şimdilik yok: yayın paketi hazırlanır, yüklemeyi hesap açılınca kullanıcı yapar. | Kullanıcı |
| 52 | 2026-12-19 | İngilizce ad | Oyun adı her dilde ve mağazada "Son Sınır". | Kullanıcı |
| 53 | 2026-12-19 | Aşama 8 Dalga A varsayılanları | Y1 ve Y2 raporlarındaki çeviri kararları onaylandı (Base, Lv., Ammo, Cache, Use, Keep Playing; shelter / Last Refuge, Depot, Farm, Master Kemal, New Dawn / Closed Gates, bölge adları, Leyla "she" ve diğerlerinde tarafsız anlatım; ayrıntı `ENTEGRASYON-ASAMA8-A.md` ve bölüm raporları). | Kullanıcı |
| 54 | 2026-12-19 | Dalga B cihaz testsiz | Kullanıcı cihaz bulgusu vermeden devam etmeyi seçti (50'nin yerine): bilinen yükleme döngüsü düzeltilir, denge bota göre hafifçe yumuşatılır (Z oturumu), ardından 1.0.0. Cihaz bulguları sonraki bir güncellemede ele alınır. | Kullanıcı |
| 55 | 2026-12-19 | Aşama 8 Dalga B (denge) | Z raporundaki kararlar onaylandı: Spitter menzili 150 → 130, Denek 0 canı 1500 → 900 ve binaya hasar ×3 → ×2, gece öncesi dönüş payı 6 sn, duvar dışı hız yaralı çekilme ve dönen askerde de, tehlikedeki yataktan merkeze çekilme 160 px. Sürüm 1.0.0. | Kullanıcı |
| 56 | 2026-12-19 | Moral | Moral iş hızını ve hasarı etkiler (düşük ×0,85 / ×0,9; yüksek ×1,10 / ×1,05); kimse yerleşimi terk etmez. Değerler B3'te ayarlanabilir. | Kullanıcı |
| 57 | 2026-12-19 | Enfeksiyon | Zombi yarası (ve Spitter isabeti) enfeksiyon riski taşır; enfekte çalışmaz/savaşmaz, doktor + ilaçla iyileşir, tedavisiz 3 gün doğumundan sonra ölür (öncesinde uyarı). | Kullanıcı |
| 58 | 2026-12-19 | Hava | Yağmur ve sis rastgele günlerde (3. günden sonra); hafif oynanış etkisi (yağmurda iş yavaşlar, sisli gece asker menzili kısalır), bir gün önceden uyarı. Final ve Denek 0 gecesinde sis yok. | Kullanıcı |
| 59 | 2026-12-19 | Oyuncu | Koşu + dayanıklılık; toplanan kaynaklar çantaya girer, yerleşime dönünce depoya geçer, çanta doluyken toplanamaz. Görev/depo/hikâye ödülleri doğrudan stoğa. | Kullanıcı |
| 60 | 2026-12-19 | Gizli alanlar | Başlangıç dışındaki her bölgede bir gizli oda; içinde kalıcı bonus veren nadir ekipman (+ kaynak, bazen belge). Yönetim ekranında Ekipman sayfası. | Kullanıcı |
| 61 | 2026-12-19 | Yeni binalar | Kışla, Odun Atölyesi, Metal Atölyesi, İlaç Deposu, Tamir İstasyonu, Jeneratör, Karargâh. | Kullanıcı |
| 62 | 2026-12-19 | Ara sahne ve ses kaydı | 5 ara sahne (Pixelbolt panoları + yazı); 8-10 ses kaydı ElevenLabs ile Türkçe ve İngilizce, önce örnekler onaya. | Kullanıcı |
| 63 | 2026-12-19 | Nüfus sınırı | Karargâh başta kurulu (seviye 1); seviyesi nüfus sınırını belirler (10/16/24). Hikâye karakterleri sınırı aşabilir, kurtarma kilitlenmez. | Kullanıcı |
| 64 | 2026-12-19 | Aşama 9 Dalga A kararları | Duvarlar geniş kalır (−640/700; savunma B3'te ölçülür). Jeneratör bina olarak tek model (günde 2 yakıt, yalnız atölyelere +%15; araştırma yalnız binayı açar). Yakın saldırıda enfeksiyon zarı yalnız yaralı eşiğine indiren darbede; ilaçsız enfeksiyon iyileşmez. | Kullanıcı |
| 65 | 2026-12-19 | Aşama 9 Dalga A varsayılanları | A1, A2, A3, A4 raporlarındaki diğer "onay bekleyen" kararlar onaylandı (Kışla kilitsiz, 12 odun + 2 metal; bina sayıları; çanta ayrıntıları; hava ve gizli oda değerleri; ayrıntı `ENTEGRASYON-ASAMA9-A.md`). | Kullanıcı |
| 66 | 2026-12-20 | Görsel ölçek (1.1.0) | Karakterler tıknaz oranla 72/96 px karede, siyah kontur yok; binalar, nesneler, efektler ve arka planlar 1,5 kat. Yerleşim düzeni buna göre genişledi. Ayrıntı: ART-BIBLE "Sürüm 1.1.0 ölçek güncellemesi". | Kullanıcı |
| 67 | 2026-12-20 | Savaş dengesi | Final gecesi Brute oranı 0,12; Brute bina çarpanı 2,5; duvar taban canı 400. Dalga yerleşim nüfusuna göre ölçeklenir (%75–%110), zombi canı günde %1 artar (en çok %25), Runner duvara 20 sn dayanınca aşar. Ölçümler: B3-RAPOR eki. | Kullanıcı |
| 68 | 2026-12-20 | Karargâh'la başlangıç | Karar 63'ün "başta kurulu" kısmı değişti: yeni oyunda Karargâh kurulu gelmez (8 odun), oyuncu kurar; öbür inşa noktaları o zamana dek kilitlidir. İlk görevin ilk hedefi Karargâh'tır. Eski kayıtlarda Karargâh kurulu kalır. | Kullanıcı |
| 69 | 2026-12-20 | Dokunarak etkileşim | Sağdaki etkileşim düğmesi kalktı; ekrana kısa dokunuş etkileşimdir (joystick ve menü düğmesi hariç). İstem şeridi sağ altta kalır. | Kullanıcı |
| 70 | 2026-12-20 | Kamplar ve ilk gün | Sıradan işçiler çadır kamplarında rastgele 1–2 kişi belirir (her sabah %60 olasılık, kampta en çok 2). Keşif zombi grupları ilk gün ortaya çıkmaz (2. gün sabahı). | Kullanıcı |
| 71 | 2026-12-20 | İşe alma ve roller | Kamptaki işçi 2 yiyecekle işe alınır. Roller yönetim menüsünden değil binalardaki tezgâhlardan verilir: Kışla'da silah (5 mermi + 2 metal, işçi → asker), Mühendislik Atölyesi'nde alet (4 metal, işçi → mühendis), Karargâh'ta iş önlüğü (asker → işçi, bedelsiz). Dönüşüm anındadır; birlik tezgâha yürümez. | Kullanıcı |
| 72 | 2026-12-20 | Sade HUD | HUD kutulu beş satır yerine yarı saydam iki ince satır: üstte gün, saat, can çubuğu, moral, hava, nüfus; altta altı kaynak (yalnız miktar, dolu depo lamba renginde) ve bölge adı. Görev satırı panelin dışında. Ayrıntılar yönetim ekranında. | Kullanıcı |
| 73 | 2026-12-20 | Sade yönetim ekranı | Üstte yalnız sekmeler; Kaydet, Yükle, Duraklat silik düğmelerle altta, Kapat yanında. Roller tek satırda, bölüm başlıkları küçük. Kilitli inşa noktaları soluk yazılır, Karargâh şartı açıkça belirtilir. Ana menü, ayarlar ve duraklatma ekranı aynı kaldı. | Kullanıcı |
| 74 | 2026-12-20 | Bölge kaynak çarpanları | Ekonomi önerileriyle Kasaba 1,0→1,5 ve Orman 1,25→1,5 oldu; Başlangıç'a "Hurda yığını" deposu eklendi (12 metal, 20 mermi). Risk-ödül farkı korunsun diye Askerî 1,5→1,75. | Kullanıcı |
| 75 | 2026-12-20 | Tezgâha yürüme | Rol tezgâhında bedel ödenince birlik anında dönüşmez: tezgâha yürür, varınca yeni rolünü alır. Yoldayken eski rolünde sayılır; 30 saniyede varamazsa rol yine verilir. Kayıtta yeni rolüyle yazılır. | Kullanıcı |
| 76 | 2026-12-20 | Mermi tüketimi | Atış başına 0,5 mermi (iki atışta bir mermi). Ölçüm: 8. günde 21 zombilik dalga 150'lik depoyu bir gecede bitiriyordu; savaşın zorluğu değişmeden tüketim depoya sığar hâle geldi. | Kullanıcı |
| 77 | 2026-12-20 | Odun ve dalga büyümesi | Odun Atölyesi iki kat hızlı (10 saniyede 2 odun); dalga günde 2 yerine 1,5 zombi büyür. Ölçüm: düzgün oynayan botla ekonomi kipinde odun geliri orta oyun ihtiyacının yarısıydı ve 13–15. gecelerde 39–46 zombilik dalgalar ikinci seviye duvarları aşıyordu; bu iki değerle bot ilk kez finale ulaştı. İşçiler üretim işini stoğu en düşük ürüne göre seçer. | Kullanıcı |
| 78 | 2026-12-21 | Kingdom tarzı açılış | Oyun 2 düz köylüyle başlar (asker yok). Açılışta yalnız Karargâh'ın kaba inşaatı (iskele) görünür. Karargâh kurulunca iki yanındaki nokta ve iki duvar noktası açılır; sonra kurulan her nokta o yandaki bir sonrakini açar (hikâye kilidindeki nokta zinciri bekletmez). Açılan nokta kapanmaz ve kayda yazılır; eski kayıtta hepsi açıktır. İlk gece 2 zombi gelir. Karar 68'in "öbür noktalar kilitli görünür" kısmı değişti: artık görünmezler. | Kullanıcı |
| 79 | 2026-12-21 | Yerleşim düzeni (zincir) | Odun Atölyesi Karargâh'ın hemen soluna alındı: Karargâh kurulunca açılan iki yan bina Odun Atölyesi ve Kışla. Sol zincir: Odun Atölyesi → Çiftlik → Kule → Depo → Araştırma Masası → İlaç Deposu → Metal Atölyesi. Ölçüm: eski sırada Odun Atölyesi'ne ulaşılmadan odun bitiyor, yerleşim 7–12. günde yok oluyordu. Boş nokta taş temel, kazık ve kalas yığınıyla kaba inşaat olarak çizilir. | Kullanıcı |
| 80 | 2026-12-21 | Lider dövüşür | Karar 27 ("oyuncu saldıramaz") değişti: lider yalnız dururken yakındaki zombiye kendiliğinden ateş eder, yürürken edemez. 18 mermi taşır; mermi ve can Karargâh'ın yanında dolar. | Kullanıcı |
| 81 | 2026-12-21 | Yakın duvar halkası | Karargâh kurulunca iki yakın duvar noktası açılır; önceki uzak duvarlar ikinci halkadır ve ötesindeki bina noktalarını açar. | Kullanıcı |
| 82 | 2026-12-21 | Kaybetme koşulu | Karargâh yıkılınca oyun biter. Lider düşerse Karargâh'ta ayağa kalkar ve çantasındakileri kaybeder. Her sabah otomatik kayıt alınır. | Kullanıcı |
| 83 | 2026-12-21 | Üç görünür kaynak | Odun, metal ve yiyecek görünür; mermi stok olmaktan çıkar, ilaç ve yakıt ilgili bina kurulunca görünür. Sonraki aşamada uygulanır. | Kullanıcı |
| 84 | 2026-12-21 | İlk asker ve gece sığınma | Karar 71'in Kışla şartı ilk asker için kalktı: silah askısı Karargâh'ın yanında da var (aynı bedel); yerleşimde asker varken yenisi Kışla ister. Son işçi rol değiştirmez. Gece köylüler Karargâh'a sığınır, içeride zarar görmezler. | Kullanıcı (yeniden tasarım planı) |
| 85 | 2026-12-21 | Kısa ve okunur gece | Son zombi ölünce gün birkaç saniyede doğar (final ve Denek 0 geceleri hariç). İlk gece dalga tek yandan gelir. Dalganın yönü akşam ekran kenarında kırmızı okla görünür, ekipman gerekmez; Telsiz Yükselticisi oku sabahtan gösterir ve zombi sayısını yazar. | Kullanıcı (yeniden tasarım planı); Yükseltici'nin yeni yararı geliştirme sırasında seçildi |
