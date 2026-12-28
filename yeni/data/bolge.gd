class_name Bolge
extends Resource
## Bir bölgenin haritası, bedelleri, geceleri ve sözleri (`data/bolge<no>.tres`). Kurallar `Ayar`dadır.
## Uzunluk piksel, süre saniye, x=0 karargâhın ortası, + yuvanın ve çıkış yolunun yanı, - aracın yanı.

const YOL := "res://data/bolge%d.tres"

@export var no: int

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
@export var kapi_x: float                     ## onarılan aracın yolcu beklediği yer
@export var ates_x: float                     ## ateşin yeri; oturanlar çevresinde
@export var gelen_x: float                    ## yerleşim boşalınca kendiliğinden gelenin göründüğü yer
@export var kapi_dibi: float                  ## yerleşimde az kişi varken kamptakilerin gelip beklediği yer
@export var yuva_x: float
@export var cikis_x: float                    ## araç buraya varınca bölge biter
@export var gunluk_yerler: Array[float]
@export var kuslar: Array[float]
@export var yer: Dictionary[StringName, float]

@export_group("Çizimler")
## Hepsi `assets/` altında, uzantısız. Yeni bölge kendi çizimlerini burada gösterir; koda dokunulmaz.
@export var ortam: String                     ## arka plan klasörü: `Manzara.KATMANLAR`daki adlar
@export var agaclar: Array[String]            ## iki kare: ağaç ve kütüğü; ilk ikisi kesilebilenlerdir
@export var susler: Array[String]
@export var gecis: String                     ## haritanın iki ucunu kapatan sık örtü
@export var enkaz_cizim: Array[String]        ## üç kare: tam, yarım, bitmiş; enkaz sayısı fazlaysa baştan döner
@export var yuva_cizim: String                ## yanında `_goz`, `_uyan` ve `_acik` çizimleri de olur

@export_group("Bedel ve iş")
## Hurda bedelleri: yapı kimliği, `cekic`, `silah`, `kisi`, `enkaz`, `FI` fıçı, `BA` bayrak, `fitil`, `AR1..` araç parçaları, `yolcu`, `kontak`.
@export var bedel: Dictionary[StringName, int]
## Kişi-saniye; çekiçli saniyede `cekic_gucu`, eli boş köylü 1 iş yapar.
@export var is_yuku: Dictionary[StringName, float]

@export_group("Söz")
@export var rehber: Dictionary[StringName, float]   ## Ece'nin ilk gün götürdüğü yerler
@export var sozler: Dictionary[StringName, String]
@export var telsiz_gunu: int                  ## bu günün sabahı telsizden ses gelir

@export_group("Zombiler")
@export var yuva_bekcisi: int
## Gün başına gündüz gezenleri: [saniye, yan].
@export var gezenler: Array[Array]
## İlk gecelerin dalgaları: [saniye, yan, tür]. Sonrakileri `dalga` üretir.
@export var dalgalar: Array[Array]
@export var sonraki_dogu: int                 ## listeden sonraki ilk gecenin sayıları
@export var sonraki_bati: int
@export var gece_artis: int                   ## her gece yan başına
@export var sert_gun: int                     ## bu geceden sonra yan başına ayrıca `sert_artis`, en çok `sert_en_cok`
@export var sert_artis: int
@export var sert_en_cok: int
@export var kosan_payi: Vector2               ## (ilk, en çok)
@export var kosan_artis: float
@export var dalga_suresi: float
@export var yuvasiz_ek: int                   ## yuva yokken batıya eklenen
@export var motor_ek: int                     ## araç kapıda beklerken geceye eklenen
@export var motor_ara: float                  ## araç kapıda beklerken gündüz gelenlerin arası
@export var yuva_dalga: int                   ## baskında yuvadan çıkan; 3. günden sonra her gün `yuva_dalga_artis` artar
@export var yuva_dalga_artis: float
@export var yuva_dalga_kisi: int              ## takımda bundan çok silahlı varsa her fazlası `yuva_dalga_kisi_artis` zombi ekler
@export var yuva_dalga_kisi_artis: int
@export var akin: int                         ## yuva uyanınca batıdan yerleşime gelen


static func var_mi(kac: int) -> bool:
	return ResourceLoader.exists(YOL % kac)


func gun_uzunlugu(gun: int) -> float:
	return gun_suresi[mini(gun, gun_suresi.size()) - 1]


func gece_uzunlugu(gun: int) -> float:
	return gece_suresi[mini(gun, gece_suresi.size()) - 1]


func gezen(gun: int) -> Array:
	return gezenler[mini(gun, gezenler.size()) - 1]


func yuvadan(gun: int) -> int:
	return yuva_dalga + int(maxi(0, gun - 3) * yuva_dalga_artis)


## Gecenin zombileri, saniyeye göre sıralı. Aynı gün hep aynı dalgayı verir.
func dalga(gun: int, yuva_var := true, motor := false) -> Array:
	var l := []
	if gun <= dalgalar.size():
		l = dalgalar[gun - 1].duplicate()
		return l if yuva_var else l.filter(func(d: Array) -> bool: return d[1] < 0)
	var r := RandomNumberGenerator.new()
	r.seed = gun * 7
	var sonra := gun - dalgalar.size() - 1
	var ek := sonra * gece_artis + clampi((gun - sert_gun) * sert_artis, 0, sert_en_cok)
	var kosan := minf(kosan_payi.y, kosan_payi.x + kosan_artis * sonra)
	for yan: int in [1, -1]:
		var n := ek + (sonraki_dogu if yan > 0 else sonraki_bati + (0 if yuva_var else yuvasiz_ek) + (motor_ek if motor else 0))
		for i in (n if yan < 0 or yuva_var else 0):
			l.append([3.0 + dalga_suresi * (i + r.randf() * 0.6) / n, yan, &"kosan" if float(i) / n > 1.0 - kosan else &"yuruyen"])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return l
