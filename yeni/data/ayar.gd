class_name Ayar
extends Resource
## Oyunun bütün sayıları. Değerler yalnız `data/ayar.tres` içindedir; burada tür ve anlam durur.
## Uzunluk piksel, süre saniye, x=0 karargâhın ortası, + doğu (yuva yanı), - batı (araç yanı).

@export_group("Zaman")
@export var gun_suresi: Array[float]          ## gündüz, son `alaca` saniyesi alacakaranlık; sonuncusu sürer
@export var gece_suresi: Array[float]         ## gecenin en uzun hâli
@export var alaca: float
@export var erken_tan: float                  ## son zombiden bu kadar sonra gün doğar
@export var gece_en_az: float
@export var dilim_gunu: int                   ## bu günün gecesinden sonra kapanış gelir

@export_group("Lider")
@export var baslangic_x: float
@export var yuru: float
@export var kos: float
@export var soluk: float
@export var soluk_dolma: float
@export var canta: int
@export var mermi: int
@export var mermi_dolma: float                ## boş silahın dolma süresi, ortalık sakinken
@export var mermi_dolma_sicak: float          ## aynı süre, `sicak_menzil` içinde zombi varken
@export var sicak_menzil: float
@export var mermi_az: int                     ## bu sayıda beldeki ışık yanıp söner
@export var karargah_yakin: float
@export var lider_menzil: float
@export var lider_aralik: float
@export var lider_isabet: float
@export var sacilan: int                      ## vurulunca saçılan hurda
@export var dokunulmaz: float
@export var kalkma: float
@export var toplama_menzili: float
@export var cep_menzili: float                ## kişi cebindekini bu yakınlıkta verir

@export_group("Ödeme")
@export var odeme_menzili: float
@export var odeme_ilk: float
@export var odeme_ara: float
## Hurda bedelleri: yapı kimliği, `cekic`, `silah`, `kisi`, `enkaz`.
@export var bedel: Dictionary[StringName, int]

@export_group("Yapılar")
@export var yer: Dictionary[StringName, float]
## Kişi-saniye; çekiçli saniyede `cekic_gucu`, eli boş köylü 1 iş yapar.
@export var is_yuku: Dictionary[StringName, float]
@export var cekic_gucu: float
@export var ayni_iste: int
@export var duvar_can: Dictionary[StringName, int]
@export var karargah_can: Array[int]          ## karargâh aşamasına göre
@export var karargah_sabah: int               ## karargâhın her sabah kendiliğinden toparladığı dayanım
@export var onarim_hizi: float                ## çekiçli başına saniyede dayanım
@export var sabah_geliri: Array[int]          ## karargâh aşamasına göre

@export_group("Harita")
@export var harita: Vector2
@export var yol_hurdasi: Array[float]
@export var sandik: Dictionary[float, int]
@export var enkaz: Dictionary[float, int]     ## x -> katman
@export var enkaz_verir: int
@export var kamp: Dictionary[float, int]      ## x -> başlangıçtaki başıboş
@export var kamp_en_cok: int
@export var nufus_hedef: int
@export var nufus_en_cok: int
@export var arac_x: float
@export var yuva_x: float
@export var gunluk_hurda: int
@export var gunluk_yerler: Array[float]

@export_group("İnsanlar")
@export var koylu_hiz: float
@export var kacis_hiz: float
@export var kacis_menzili: float
@export var silahli_menzil: float
@export var kule_menzil: float
@export var silahli_aralik: float
@export var silahli_isabet: float
@export var av_menzili: float
@export var cep_dolu: int

@export_group("Zombiler")
@export var zombi_can: Dictionary[StringName, int]
@export var zombi_hiz: Dictionary[StringName, float]
@export var ganimet: Dictionary[StringName, int]
@export var vurus_ara: float
@export var vurus_hazirlik: float
@export var dogus: float
@export var liderden_uzak: float
@export var yuva_bekcisi: int
@export var yuva_ipi: float
## Gün başına gündüz gezenleri: [saniye, yan].
@export var gezenler: Array[Array]
## Gece başına dalga: [saniye, yan, tür].
@export var dalgalar: Array[Array]


func gun_uzunlugu(gun: int) -> float:
	return gun_suresi[mini(gun, gun_suresi.size()) - 1]


func gece_uzunlugu(gun: int) -> float:
	return gece_suresi[mini(gun, gece_suresi.size()) - 1]


func gezen(gun: int) -> Array:
	return gezenler[mini(gun, gezenler.size()) - 1]


func dalga(gun: int) -> Array:
	return dalgalar[mini(gun, dalgalar.size()) - 1]
