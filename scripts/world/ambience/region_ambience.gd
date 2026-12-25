class_name RegionAmbience
extends Resource
## Bir bölgenin bütün ortamı: gökyüzü, pus ve ışık (saate göre), derinlik katmanları, zemin, ön plan, süsler ve
## yerleşimin binalarını bağlayan parçalar. `RegionBackground.ambience`'a atanır; atanmayan bölge eski arka planıyla
## çizilir. Yeni bölge için: çizimler `tools/art/gen_ortam.py`, ayarlar `data/ambience/<bölge>.tres`.

@export var layers: Array[AmbienceLayer] = []
@export var props: Array[AmbienceProp] = []

@export_group("Saate göre renkler")
## Anahtar saatler (0..24, artan) ve her birinin rengi; aradaki saatler karışır, gece yarısı sarar.
@export var hours: PackedFloat32Array = PackedFloat32Array()
@export var sky_top: PackedColorArray = PackedColorArray()
@export var sky_mid: PackedColorArray = PackedColorArray()
@export var sky_horizon: PackedColorArray = PackedColorArray()
## Pusun rengi (uzak katmanlar buna karışır) ve katmanlara vuran ışık (çarpan).
@export var haze_color: PackedColorArray = PackedColorArray()
@export var light_color: PackedColorArray = PackedColorArray()
## Ufuktaki güneşin gücü ve yıldızların görünürlüğü (0..1).
@export var sun: PackedFloat32Array = PackedFloat32Array()
@export var stars: PackedFloat32Array = PackedFloat32Array()

@export_group("Zemin")
@export var ground: Texture2D
## Ayakların önünde duran seyrek ot; dokunun alt kenarı `ground_front_bottom`.
@export var ground_front: Texture2D
@export var ground_front_bottom := 5.0
## Kameranın lidere göre yüksekliği: küçüldükçe (daha negatif) zemin bandı daralır. Harita geneli -90.
@export var camera_offset_y := -104.0

## Zemin dokusunun üstündeki kabartı payı: doku bu kadar yukarıdan başlar, tümsekler ayakların arkasında kalır.
@export var ground_rise := 0.0

@export_group("Bölge sınırı")
## Bu bölgenin ortamı komşuya bu kadar taşar (px): bölgenin içindeyken (duvarın dibinde de) komşunun arka planı
## ekrana girmez. Taşmanın sonunda ortam `border_fade` yarı genişliğinde silinir, orayı `border` çizimi örter.
@export var overlap := 0.0
@export var border_fade := 90.0
@export var border: Texture2D
## Taşma alanındaki eski yığınların yerine geçecek kaynak yerleri: tür adı -> `HarvestSource`. Yalnız görünüştür.
@export var border_sources: Dictionary = {}

@export_group("Yerleşim bağları")
## Yan yana kurulu binaların arkasındaki çit ve önlerindeki çiğnenmiş toprak (yatayda dikişsiz).
@export var yard_fence: Texture2D
@export var yard_ground: Texture2D
## Gece kapı ve pencerelerin önüne düşen ışık lekesi (beyaz; rengini `SettlementYard` verir).
@export var light_pool: Texture2D
## Fener ipinin direk yüksekliği (0: ip yok).
@export var rope_height := 70.0

## Saat `h` için dizideki iki komşu anahtar ve aralarındaki oran.
func _span(h: float) -> Array:
	var n := hours.size()
	for i in n:
		var a := hours[i]
		var b := hours[(i + 1) % n]
		if b <= a:
			b += 24.0
		var hh := h if h >= a else h + 24.0
		if hh <= b:
			return [i, (i + 1) % n, (hh - a) / maxf(b - a, 0.001)]
	return [0, 0, 0.0]

func color_at(keys: PackedColorArray, h: float) -> Color:
	if keys.size() < hours.size() or keys.is_empty():
		return Color.WHITE
	var s := _span(h)
	return keys[s[0]].lerp(keys[s[1]], s[2])

func value_at(keys: PackedFloat32Array, h: float) -> float:
	if keys.size() < hours.size() or keys.is_empty():
		return 0.0
	var s := _span(h)
	return lerpf(keys[s[0]], keys[s[1]], s[2])
