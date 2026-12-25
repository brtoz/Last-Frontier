class_name AmbiencePalette
extends Resource
## Saate göre gökyüzü, pus ve ışık. Bütün açık hava bölgeleri aynı dosyayı kullanır
## (`data/ambience/ortak/saatler.tres`): tek dünya, tek gökyüzü. Bölgenin farkı `RegionAmbience`'taki küçük
## çarpanlardır; yalnız kapalı mekânın (yer altı) kendi dosyası olabilir.

## Anahtar saatler (0..24, artan) ve her birinin rengi; aradaki saatler karışır, gece yarısı sarar.
@export var hours: PackedFloat32Array = PackedFloat32Array()
@export var sky_top: PackedColorArray = PackedColorArray()
@export var sky_mid: PackedColorArray = PackedColorArray()
@export var sky_horizon: PackedColorArray = PackedColorArray()
## Pusun rengi (uzak katmanlar buna karışır) ve katmanlara vuran ışık (çarpan).
@export var haze_color: PackedColorArray = PackedColorArray()
@export var light_color: PackedColorArray = PackedColorArray()
## Ufuktaki güneşin gücü ve yıldızlarla ayın görünürlüğü (0..1).
@export var sun: PackedFloat32Array = PackedFloat32Array()
@export var stars: PackedFloat32Array = PackedFloat32Array()

## Saat `h` için iki komşu anahtar ve aralarındaki oran.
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
