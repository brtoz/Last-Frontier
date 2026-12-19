class_name WeatherVisual
extends Node2D
## Hava görseli (A4, GDD 4.3 / 13.2, KARARLAR 58). test_map → Visuals/Weather. `Weather` autoload'un
## `weather_changed` sinyaliyle yağmuru ve sisi yumuşakça açıp kapatır; harita genelinde kameraya
## göre çizildiği için bütün bölgelerde görünür.
## - Yağmur (`WeatherRain`, z 30): ekran alanında çizgiler + hafif karanlık filtre. Damla sayısı
##   grafik kalitesine bağlı (PerfQuality parçacık çarpanı; DÜŞÜK'te en aza iner).
## - Sis (`WeatherFog`): zemine yakın katmanlı sis şeritleri. Arka katmanlar (z -40) bölge arka
##   planının önünde, dünyanın arkasında, parallax hızlarıyla kayar; ön katman (z 15) ayakları örter.
##   Gece daha yoğundur (DayNightVisual.darkness). `Weather.block_fog` (final/Denek 0) sisi kapatır.
## Sesi U'nun AudioDirector'ı bağlar (aynı sinyal).

## Açılma/kapanma süresi (sn).
@export var fade_time := 2.5
## Arka sis katmanlarının parallax hızları (uzaktan yakına; ART-BIBLE 8 ile uyumlu).
@export var back_fog_speeds: PackedFloat32Array = PackedFloat32Array([0.3, 0.6])
@export var front_fog_speed := 1.0

var rain_amount := 0.0
var fog_amount := 0.0
var rain_target := 0.0
var fog_target := 0.0

var rain: WeatherRain
var fog_back: WeatherFog
var fog_front: WeatherFog

func _ready() -> void:
	rain = WeatherRain.new()
	rain.name = "Rain"
	rain.z_index = 30
	add_child(rain)
	fog_back = WeatherFog.new()
	fog_back.name = "FogBack"
	fog_back.z_index = -40
	fog_back.speeds = back_fog_speeds
	add_child(fog_back)
	fog_front = WeatherFog.new()
	fog_front.name = "FogFront"
	fog_front.z_index = 15
	fog_front.front = true
	fog_front.speeds = PackedFloat32Array([front_fog_speed])
	add_child(fog_front)
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.settings_changed.connect(_on_settings_changed)
	_on_weather_changed(Weather.current)
	snap()

func _on_weather_changed(kind: StringName) -> void:
	rain_target = 1.0 if kind == Weather.RAIN else 0.0
	fog_target = 1.0 if kind == Weather.FOG and not Weather.block_fog else 0.0

func _on_settings_changed() -> void:
	if rain:
		rain.rebuild()
	if fog_back:
		fog_back.rebuild()
	if fog_front:
		fog_front.rebuild()

## Geçişi atlar (yükleme, test).
func snap() -> void:
	rain_amount = rain_target
	fog_amount = fog_target
	_apply()

func is_rain_on() -> bool:
	return rain_target > 0.0

func is_fog_on() -> bool:
	return fog_target > 0.0

func _process(delta: float) -> void:
	if Weather.block_fog:
		fog_target = 0.0
	var step := delta / maxf(fade_time, 0.01)
	rain_amount = move_toward(rain_amount, rain_target, step)
	fog_amount = move_toward(fog_amount, fog_target, step)
	_apply()

func _apply() -> void:
	if rain:
		rain.set_intensity(rain_amount)
	if fog_back:
		fog_back.set_intensity(fog_amount)
	if fog_front:
		fog_front.set_intensity(fog_amount)

## Görünen dünya dikdörtgeni (düğümün yerel koordinatında).
static func view_rect(item: CanvasItem) -> Rect2:
	var vp := item.get_viewport()
	if vp == null:
		return Rect2(-320, -300, 640, 360)
	var inv := item.get_global_transform().affine_inverse() * item.get_canvas_transform().affine_inverse()
	var size := vp.get_visible_rect().size
	var a := inv * Vector2.ZERO
	var b := inv * size
	return Rect2(a, b - a).abs()
