class_name WindowLight
extends AnimatedSprite2D
## Bina pencere ışığı katmanı (X2, Art Bible 3.2 "ışık kaynakları unshaded"). Binanın
## `assets/buildings/<id>/<id>_light_frames.tres` karesi: yalnız lamba sarısı pencere pikselleri,
## bina karesiyle aynı boyut ve animasyon adları (idle, idle_2, idle_3, damaged). Unshaded çizilir:
## gece CanvasModulate'i onu karartmaz, pencereler "sıcak ada" gibi parlar. Gündüz görünmez; akşam
## karanlık arttıkça belirir (`DayNightVisual.darkness`). Hasarlıda `damaged` karesi (çoğu pencere
## sönük); bina yıkılınca kapanır. Ucuz (tek sprite), her kalitede açık.
## BuildingVisual oluşturur; bina sprite'ının çocuğudur (konum, ofset ve yön ondan gelir).

const GROUP := &"window_lights"
## Bu karanlıkta tam parlaklık (akşam ~0,3'te yarı saydam başlar).
const FULL_AT := 0.6
const MIN_VISIBLE := 0.05

static var _unshaded: CanvasItemMaterial

## Bina yıkıldı ya da kare yok: kapalı.
var off := false
var _darkness := 0.0

static func light_path(building_id: String) -> String:
	return "res://assets/buildings/%s/%s_light_frames.tres" % [building_id, building_id]

static func create(f: SpriteFrames) -> WindowLight:
	var w := WindowLight.new()
	w.name = "WindowLight"
	w.sprite_frames = f
	return w

func _ready() -> void:
	add_to_group(GROUP)
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = _unshaded
	set_darkness(DayNightVisual.darkness)

## Bina animasyonuna uyar: aynı adlı ışık karesi yoksa (construction, destroyed) kapanır.
func follow(anim: StringName) -> void:
	if sprite_frames == null or not sprite_frames.has_animation(anim):
		off = true
	else:
		off = false
		if animation != anim:
			play(anim)
	_update()

func turn_off() -> void:
	off = true
	_update()

func set_darkness(d: float) -> void:
	_darkness = clampf(d, 0.0, 1.0)
	_update()

func glow() -> float:
	return 0.0 if off else clampf(_darkness / FULL_AT, 0.0, 1.0)

func is_lit() -> bool:
	return visible and glow() > MIN_VISIBLE

func _update() -> void:
	var g := glow()
	visible = g > MIN_VISIBLE
	modulate.a = g
