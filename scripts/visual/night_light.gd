class_name NightLight
extends PointLight2D
## Gece ışığı (S, Art Bible 3.2): lamba, ateş, kule feneri, oyuncu çevresi. Gündüz sönük, karanlık
## arttıkça (`DayNightVisual.darkness`) parlar. Düşük kalitede kapalı, orta kalitede gölgesiz,
## yüksek kalitede gölgeli. `flicker` > 0 ise ateş gibi titrer. Doku: scenes/effects/light_gradient.tres (paylaşılan).

const GROUP := &"night_lights"

## Tam karanlıktaki enerji.
@export var max_energy := 1.0
## Titreşim genliği (0: sabit).
@export var flicker := 0.0
## Yarıçap (px).
@export var radius := 64.0:
	set(v):
		radius = v
		texture_scale = maxf(radius, 1.0) / 64.0

const TEXTURE := preload("res://scenes/effects/light_gradient.tres")

var _t := 0.0
var _darkness := 0.0
## X2: ateş karesine bağlı titreme çarpanı (FlameSprite kare değişince verir; 1 = sabit).
var frame_scale := 1.0

static func create(color_: Color, radius_: float, flicker_ := 0.0, energy := 1.0) -> NightLight:
	var l := NightLight.new()
	l.color = color_
	l.radius = radius_
	l.flicker = flicker_
	l.max_energy = energy
	return l

static func shared_texture() -> Texture2D:
	return TEXTURE

func _ready() -> void:
	add_to_group(GROUP)
	texture = shared_texture()
	texture_scale = maxf(radius, 1.0) / 64.0
	blend_mode = Light2D.BLEND_MODE_ADD
	_t = randf() * 10.0
	apply_quality()
	set_darkness(DayNightVisual.darkness)
	EventBus.settings_changed.connect(apply_quality)
	set_process(flicker > 0.0)

func _process(delta: float) -> void:
	if flicker > 0.0 and enabled:
		_t += delta
		energy = _base_energy() * (1.0 + sin(_t * 13.0) * flicker * 0.5 + sin(_t * 7.3) * flicker * 0.5)

## Kalite ayarını uygular.
func apply_quality() -> void:
	enabled = VisualKit.lights_enabled() and _base_energy() > 0.01
	shadow_enabled = VisualKit.light_shadows()

## 0 (gündüz) .. 1 (gece) karanlık düzeyi.
func set_darkness(d: float) -> void:
	_darkness = clampf(d, 0.0, 1.0)
	energy = _base_energy()
	enabled = VisualKit.lights_enabled() and energy > 0.01

func _base_energy() -> float:
	return max_energy * _darkness * frame_scale

## X2: titremeyi ateş karesine bağlar (sinüs titremesi kapanır).
func set_frame_scale(v: float) -> void:
	flicker = 0.0
	set_process(false)
	frame_scale = v
	energy = _base_energy()
	enabled = VisualKit.lights_enabled() and energy > 0.01
