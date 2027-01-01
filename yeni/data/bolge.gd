class_name Bolge
extends Resource
## Bir bölgenin haritası, bedelleri, geceleri ve sözleri (`data/bolge<no>.tres`). Kurallar `Ayar`dadır.
## Uzunluk piksel, süre saniye, x=0 karargâhın ortası, + doğu, - batı.

const YOL := "res://data/bolge%d.tres"

@export var no: int
@export var yuva_yani := 1                    ## yuva ve çıkış yolu doğuda mı (1), batıda mı (-1); yerleşim de buna göre dizilir

@export_group("Zaman")
@export var gun_suresi: Array[float]          ## gündüz, son `alaca` saniyesi alacakaranlık; sonuncusu sürer
@export var gece_suresi: Array[float]         ## gecenin en uzun hâli; sonuncusu sürer

@export_group("Harita")
@export var harita: Vector2
@export var baslangic_x: float
@export var yol_hurdasi: Array[float]
@export var sandik: Dictionary[float, int]
@export var enkaz: Dictionary[float, int]     ## x -> katman
@export var kamp: Dictionary[float, int]      ## x -> başlangıçtaki başıboş
@export var arac_x: float
@export var kapi_x: float                     ## onarılan aracın yolcu beklediği yer; `arac_x` ile aynıysa araç yerleşimin kapısında bozulmuştur
@export var varis_x: float                    ## araçla gelinen bölgede yola buradan girilir; 0 ise varış oynanmaz
@export var varis_durak: float                ## gelen araç burada durur ve ilk enkaz olur (onarılacak araç başkadır); 0 ise `arac_x`te durur, onarılacak olan odur
@export var mola_x: float                     ## bölgeden çıkanların kapanıştaki molası
@export var ates_x: float                     ## ateşin yeri; oturanlar çevresinde
@export var gelen_x: float                    ## yerleşim boşalınca kendiliğinden gelenin göründüğü yer
@export var kapi_dibi: float                  ## yerleşimde az kişi varken kamptakilerin gelip beklediği yer
@export var yuva_x: float
@export var cikis_x: float                    ## araç buraya varınca bölge biter
@export var gunluk_yerler: Array[float]
@export var kuslar: Array[float]
@export var yer: Dictionary[StringName, float]

@export_group("Yenilik")
@export var yoldas: StringName                ## bu bölgede bulunan ve sonra bizimle gelen kişi
@export var yoldas_x: float                   ## kilitli kapısı (`bedel.LK`)
@export var komsu_x: float                    ## komşunun adamları gündüz burada bekler (ilki; ötekiler dışa doğru)
@export var yoldas_yeri: Dictionary[StringName, float]   ## yoldaşın evdeki yeri; yazılmayan `Yoldas.YANI`dan gelir
@export var yoldas_durak: float               ## eve gelirken durup gösterdiği yer
@export var yoldas_gunu: int                  ## hiç gidilmezse bu günün sabahı kendisi gelir
@export var kapi_cizim := ""                  ## kapısı `yoldas_x`te; yanında `_isik` ve `_acik` çizimleri olur; boşsa çizilmez
@export var kapi_calisan: bool                ## kapalıyken içeriden kaynak ışığı çakar, çekiç duyulur
@export var kapi_baca := Vector2.ZERO         ## o kapının binasında tüten bacanın ağzı (kapıya göre); boşsa tütmez
@export var kapi_kayma := 0.0                 ## kapı çizimin ortasından ne kadar solda
@export var durak_sus: Dictionary[float, String]   ## `yoldas_durak` çevresindeki süsler: kayma -> çizim
@export var uzak_pencere: Rect2               ## o kişi gelene dek yanan uzak pencere: `orman_orta` çizimindeki yeri; boşsa yoktur
@export var ogretir: Array[StringName]        ## o kişi eve varınca kurulabilen yapılar; sonraki bölgelerde de kurulur (yeri `yer`de varsa)
@export var aku: bool                         ## aracın son parçası parasızdır ve yuvadan çıkar
@export var usta: StringName                  ## aracın parçalarını çekiçliler değil bu yoldaş takar; parçalar art arda ödenebilir
@export var kart: bool                        ## aracın son parçası parasızdır: bölgenin kişisinin (`yoldas`) kartı; patlamanın ertesi günü kendisi getirir
@export var fici2_gunu: int                   ## 0 değilse yuva iki fıçı ister, ikincisi (`FI2`) bu günden sonra ödenir
@export var kapi_isigi: float                 ## baskında yuva uyanınca yanan eski ışıkların ağzın önünde aydınlattığı uzunluk
## Evin içindeki boru ağızları (`yer`de `KP1` kalın: yürüyen, `KP2` ince: koşan). Gece gece (kalından, inceden) çıkan; sonuncusu sürer.
@export var borular: Array[Vector2i]
@export var boru_ilk: Array[float]            ## ilk gecelerin boru anı, saniye; kimse çıkmayacaksa yalnız ses duyulur
@export var boru_saniye: Vector2              ## sonraki geceler: tek gecede (kalın, ince), çift gecede yer değiştirir
@export var boru_akin: Vector2i               ## yuva uyanınca açık (kalın, ince) ağızdan çıkan; kapalı ağız başına araç yanından bir yürüyen gelir
@export var el_ayir: int                      ## çekiçli yokken bu kadar aletsize silah verilmez: yapacak el kalsın
@export var gunduz_sesi := "amb_forest"
@export var gece_sesi := "amb_night"
@export var yagmur: bool                      ## yuva patlayınca diner

@export_group("Yer altı")
## Işık kuralı: gündüzü jeneratör verir. `isik_en_cok` 0 ise bölgede güneş vardır, `gun_suresi` geçerlidir.
@export var isik_taban: float                 ## hiç ödenmese de süren gündüz
@export var isik_saniye: float                ## jeneratöre atılan her hurdanın uzattığı
@export var isik_en_cok: int                  ## bir günde yakılabilen lamba (hurda)
@export var isik_ilk: int                     ## ilk gün hazır yanan lamba
@export var jenerator_x: float
@export var pano: Array[float]                ## sona giden yol: ustanın sırayla taktığı panolar (`SG1`, `SG2`...); boşsa bölge araçla biter
@export var pano_gunu: Array[int]             ## o pano en erken bu gün ödenir
@export var pano_cizim: Array[String]         ## her panonun ışığa kavuşan eşyası; iki kare: karanlık, aydınlık
@export var yayin_x: float                    ## yayın direği (`YD`)
@export var son_kapi_x: float                 ## kapı (`KA`)
@export var kulube_x: float                   ## bekçi kulübesi
@export var secim_aksam: float                ## yayın direği ödenince kalan gündüz en çok bu kadardır
@export var son_gece_suresi: float            ## yayının süresi; şafak yok, erken bitmez
@export var son_dalga: Vector2i               ## son gecenin sayıları: (ağır yan, öbür yan)
@export var son_kulesiz := 0                  ## ağır yan kulesi olmayan yansa (`KW` yeri yoksa batı) oradan bu kadar eksik gelir
@export var son_dalga_gunu: int               ## bu günden sonra kalınan her gün için iki yana birer artar
@export var son_denek: Array[float]           ## son gecede Denek 0'ın gelişleri, saniye; ilki ağır yandan
@export var nabiz: Array[float]               ## yayının zombileri durdurduğu anlar
@export var nabiz_suresi: float

@export_group("Çizimler")
## Hepsi `assets/` altında, uzantısız. Yeni bölge kendi çizimlerini burada gösterir; koda dokunulmaz.
@export var ortam: String                     ## arka plan klasörü: `Manzara.KATMANLAR`daki adlar; olmayan katman 1. bölgeden gelir
@export var agaclar: Array[String]            ## iki kare: ağaç ve kütüğü; ilk ikisi kesilebilenlerdir
@export var susler: Array[String]
@export var sus_ara := Vector2(130, 330)      ## süslerin arası
@export var agacsiz: Vector2                  ## (batısı, doğusu) arasına ağaç dikilmez
@export var ev := ""                          ## karargâh çizimlerinin ön eki: `yapi/<ev>kulube` gibi
@export var yer_sus := "dunya/sus_yer"        ## yerleşimin çiğnenmiş zemini
@export var arac_cizim := "dunya/arac"        ## beş kare: bozuk, teker, motor, cam ve yürüyüşün ikinci karesi
@export var arac_ek := "dunya/arac"           ## aracın içi ve camlarının ışığı: yanında `_ic` ve `_isik`
@export var arac_parca := "dunya/arac_parca"  ## iş sürerken aracın yanında duran üç parça
@export var arac_gelen := "dunya/arac"        ## kapıda bozulana kadarki hâli (önceki bölgeden)
@export var hava := Color(0, 0, 0, 0)         ## uzak katmanların ve göğün ortasının çekildiği renk (açıklığı saatten gelir); saydamlığı payıdır, 0 ise 1. bölgenin havası
@export var hava_pus := 1.0                   ## katmanların pusu bununla çarpılır: küçükse yakın orman koyu ve keskin durur
@export var yaprak: Array[Color]              ## havada süzülenin iki rengi; boşsa sonbahar yaprağı
@export var mola_ufku := ""                   ## kapanış molasında ufukta görünen, sıradaki bölgenin işareti
@export var gecis: String                     ## haritanın iki ucunu kapatan sık örtü
@export var enkaz_cizim: Array[String]        ## üç kare: tam, yarım, bitmiş; enkaz sayısı fazlaysa baştan döner
@export var yuva_direk := ""                  ## yuvanın çevresindeki sönük ışık direkleri; yanında `_isik`
@export var gecit_cizim := ""                 ## yıkılan yuvanın ardındaki kapı: ilk karesi kilitli, sonrakiler açılışı; araç yaklaşınca açılır
@export var ray := ""                         ## yuvadan aracın altına kadar döşenen ray; yanında `_basi`
@export var fici_cizim := "dunya/fici_araba"  ## iki kare; iki fıçılı bölgede yanında ikinci fıçılı `2` çizimi olur
@export var yuva_cizim: String                ## yanında `_goz`, `_uyan` ve `_acik` çizimleri de olur

@export_group("Bedel ve iş")
## Hurda bedelleri: yapı kimliği, `cekic`, `silah`, `kisi`, `enkaz`, `FI` fıçı, `KP1` `KP2` kapak, `KO` bir geceliğine komşu, `BA` bayrak, `fitil`, `AR1..` araç parçaları, `yolcu`, `kontak`, `JN` bir lamba, `SG1..` panolar, `YD` yayın direği, `KA` kapı.
@export var bedel: Dictionary[StringName, int]
## Kişi-saniye; çekiçli saniyede `cekic_gucu`, eli boş köylü 1 iş yapar.
@export var is_yuku: Dictionary[StringName, float]

@export_group("Söz")
@export var rehber: Dictionary[StringName, float]   ## Ece'nin ilk gün götürdüğü yerler
@export var sozler: Dictionary[StringName, String]
@export var donus_gunu: int                   ## bu günün sabahından sonra kaybeden varıştan değil o sabahtan başlar; 0: hep varıştan
@export var telsiz_gunu: int                  ## bu günün sabahı telsizden ses gelir
@export var yoldasin_sozleri: Array[StringName]   ## bunları Ece değil, bölgenin kişisi söyler

@export_group("Zombiler")
@export var yuva_bekcisi: int
## Gün başına gündüz gezenleri: [saniye, yan].
@export var gezenler: Array[Array]
@export var gezen_durak := Vector2(620, 620)  ## gezenin gelip durduğu uzaklık: (batı, doğu)
## İlk gecelerin dalgaları: [saniye, yan, tür]. Sonrakileri `dalga` üretir.
@export var dalgalar: Array[Array]
@export var sonraki_yuva: int                 ## listeden sonraki ilk gecenin sayıları: yuva yanından
@export var sonraki_arac: int                 ## araç yanından
@export var gece_artis: int                   ## her gece yan başına
@export var sert_gun: int                     ## bu geceden sonra yan başına ayrıca `sert_artis`, en çok `sert_en_cok`
@export var sert_artis: int
@export var sert_en_cok: int
@export var gelen_ek: Vector2                 ## önceki bölgeden gelen her kişi için, 2. geceden sonra her gece yeniden: (yuva, araç) yanına eklenen
@export var gelen_silahli: bool               ## `gelen_ek` yalnız gelen silahlıları sayar
@export var yalniz_pay: float                 ## araçla hiç kimse gelmediyse her gece yürüyenlerin bu payı eksilir; 0: eksilmez
@export var kosan_payi: Vector2               ## (ilk, en çok)
@export var kosan_artis: float
@export var tukuren: Vector3i                 ## listeden sonraki gecelerde yuva yanından: (ilk gece kaç, kaç gecede bir artar, en çok)
@export var iri: Vector3i                     ## listeden sonraki gecelerde İri: (ilk gece kaç, kaç gecede bir artar, en çok)
@export var iri_saniye: Array[float]          ## her İri'nin çıkışı; ilki ağır yandan, sonrakiler sırayla öbür yandan
@export var agir_yanlar: Array[int]           ## listeden sonraki gecelerde ilk İri'nin yanı, sırayla
@export var denek_can: Array[int]             ## Denek 0'ın her gelişindeki dayanımı; sonuncusu sürer. Boşsa gelmez
@export var denek_ara: int                    ## kaç gecede bir gelir; onun gecesinde İri gelmez
@export var denek_saniye: float
@export var denek_kapanma: float              ## karanlıkta yarası bu kadar saniyede bir isabet kapanır
@export var yalniz_buyuk: int                 ## araçla kimse gelmediyse İri ve Denek 0 bu geceden önce gelmez
@export var gelen_ek_tavan: int               ## `gelen_ek` bu kadar gecelik artışta durur; 0: durmaz
@export var ganimet_pay := 1.0                ## gece ölen zombinin hurdasının kalma olasılığı
@export var dalga_suresi: float
@export var yuvasiz_ek: int                   ## yuva yokken araç yanına eklenen
@export var yuvasiz_pay: Vector3              ## yuva yokken onun yanından gelecek olanların bu payı araç yanından gelir: (listeden sonraki ilk gece, her gece artışı, en çok)
@export var motor_ek: int                     ## araç kapıda beklerken geceye eklenen
@export var motor_ara: float                  ## araç kapıda beklerken gündüz gelenlerin arası
@export var yuva_dalga: int                   ## baskında yuvadan çıkan; 3. günden sonra her gün `yuva_dalga_artis` artar
@export var yuva_dalga_artis: float
@export var yuva_son: StringName              ## yuvadan son çıkanın türü; boşsa olağan
@export var yuva_dalga_kisi: int              ## takımda bundan çok silahlı varsa her fazlası `yuva_dalga_kisi_artis` zombi ekler
@export var yuva_dalga_kisi_artis: int
@export var akin: int                         ## yuva uyanınca araç yanından yerleşime gelen


static func var_mi(kac: int) -> bool:
	return ResourceLoader.exists(YOL % kac)


## Yuvayı yıkmak için gereken fıçı.
func fici_sayisi() -> int:
	return 2 if fici2_gunu > 0 else 1


## Varışta aracın durduğu yer.
func durak() -> float:
	return varis_durak if varis_durak != 0.0 else arac_x


func gun_uzunlugu(gun: int) -> float:
	return gun_suresi[mini(gun, gun_suresi.size()) - 1]


func gece_uzunlugu(gun: int) -> float:
	return gece_suresi[mini(gun, gece_suresi.size()) - 1]


func gezen(gun: int) -> Array:
	return gezenler[mini(gun, gezenler.size()) - 1]


func yuvadan(gun: int) -> int:
	return yuva_dalga + int(maxi(0, gun - 3) * yuva_dalga_artis)


## Gecenin zombileri, saniyeye göre sıralı. Aynı gün hep aynı dalgayı verir.
## `gelen`: araçla gelenlerin sayısı (`gelen_silahli` ise yalnız silahlılar); kalabalık gelenin geceleri `gelen_ek` kadar büyür.
func dalga(gun: int, yuva_var := true, motor := false, gelen := 0) -> Array:
	var l := []
	var fazla := _fazla(gun, gelen)
	if gun <= dalgalar.size():
		l = dalgalar[gun - 1].duplicate()
		for yan: int in [yuva_yani, -yuva_yani]:
			var n := int(fazla.x if yan == yuva_yani else fazla.y)
			for i in n:
				l.append([6.0 + dalga_suresi * 0.8 * i / n, yan, &"yuruyen"])
		if fazla != Vector2.ZERO:
			l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		return _seyrelt(l if yuva_var else l.filter(func(d: Array) -> bool: return d[1] != yuva_yani), gun, gelen)
	var r := RandomNumberGenerator.new()
	r.seed = gun * 7
	var sonra := gun - dalgalar.size() - 1
	var ek := sonra * gece_artis + clampi((gun - sert_gun) * sert_artis, 0, sert_en_cok)
	var kosan := minf(kosan_payi.y, kosan_payi.x + kosan_artis * sonra)
	for yan: int in [yuva_yani, -yuva_yani]:
		var n := ek + (sonraki_yuva + int(fazla.x) if yan == yuva_yani else sonraki_arac + int(fazla.y) + (motor_ek if motor else 0))
		if yan != yuva_yani and not yuva_var:
			n += yuvasiz_ek + int((ek + sonraki_yuva + int(fazla.x)) * minf(yuvasiz_pay.z, yuvasiz_pay.x + yuvasiz_pay.y * sonra))
		for i in (n if yan != yuva_yani or yuva_var else 0):
			l.append([3.0 + dalga_suresi * (i + r.randf() * 0.6) / n, yan, &"kosan" if float(i) / n > 1.0 - kosan else &"yuruyen"])
		if yan == yuva_yani and yuva_var and tukuren.x > 0:     # Tüküren'ler dalgaya eşit aralıkla karışır
			var kac := mini(tukuren.z, tukuren.x + sonra / tukuren.y)
			for j in kac:
				l[l.size() - n + n * (2 * j + 1) / (2 * kac)][2] = &"tukuren"
	var denekli := denek_ara > 0 and gun % denek_ara == 0
	if denekli:
		l.append([denek_saniye, agir_yanlar[sonra % agir_yanlar.size()], &"denek"])
	if iri.x > 0 and not denekli:
		var ilk: int = agir_yanlar[sonra % agir_yanlar.size()]
		for i in mini(iri.z, iri.x + sonra / iri.y):
			l.append([iri_saniye[i], (ilk if i % 2 == 0 else -ilk) if yuva_var else -yuva_yani, &"iri"])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return _seyrelt(l, gun, gelen)


## Araçla gelenlerin geceye eklediği: (yuva, araç) yanı.
func _fazla(gun: int, gelen: int) -> Vector2:
	var kac := maxi(0, gun - 1)
	return gelen_ek * maxi(0, gelen) * (kac if gelen_ek_tavan <= 0 else mini(kac, gelen_ek_tavan))


## Yayın gecesi: iki yan da gecenin sonuna dek dolar, Denek 0 önce ağır yandan, sonra öbür yandan gelir.
func son_gece(gun: int, gelen := 0) -> Array:
	var l := []
	var agir := agir_yan(dalga(gun, true, false, gelen))
	var fazla := _fazla(gun, gelen)
	var r := RandomNumberGenerator.new()
	r.seed = gun * 7 + 1
	for yan: int in [agir, -agir]:
		var n := (son_dalga.x if yan == agir else son_dalga.y) + maxi(0, gun - son_dalga_gunu) + int(fazla.x if yan == yuva_yani else fazla.y)
		if yan == agir and not yer.has(&"KE" if yan == yuva_yani else &"KW"):
			n -= son_kulesiz
		for i in n:
			l.append([3.0 + (son_gece_suresi - 22.0) * (i + r.randf() * 0.6) / n, yan, &"kosan" if i % 3 == 2 else &"yuruyen"])
	for i in son_denek.size():
		l.append([son_denek[i], agir if i % 2 == 0 else -agir, &"denek"])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return _seyrelt(l, gun, gelen)


## Kimsesiz gelenin geceleri (`gelen` -1): 2. geceden sonra yürüyenler eşit aralıkla eksilir, büyükler geç gelir.
func _seyrelt(l: Array, gun: int, gelen: int) -> Array:
	if yalniz_pay <= 0.0 or gelen >= 0 or gun < 2:
		return l
	var i := [0]
	return l.filter(func(d: Array) -> bool:
		if d[2] in [&"iri", &"denek"]:
			return gun >= yalniz_buyuk
		if d[2] != &"yuruyen":
			return true
		i[0] += 1
		return floori(i[0] * yalniz_pay) == floori((i[0] - 1) * yalniz_pay))


## Bu gece borulardan çıkacaklar: [saniye, kaç]. `ince`: hangi ağız.
func boru(gun: int, ince: bool) -> Array:
	var kac: int = borular[mini(gun, borular.size()) - 1][int(ince)]
	if gun <= boru_ilk.size():
		return [boru_ilk[gun - 1], kac]
	return [boru_saniye[int(ince) if gun % 2 == 1 else 1 - int(ince)], kac]


## Gecenin ağır yanı: ilk büyüğün (İri ya da Denek 0) geleceği yan, yoksa kalabalık olan. Alacakaranlıktaki işaretler buradan okur.
func agir_yan(d: Array) -> int:
	var fark := 0
	for q: Array in d:
		if q[2] in [&"iri", &"denek"]:
			return q[1]
		fark += q[1]
	return signi(fark) if fark != 0 else yuva_yani
