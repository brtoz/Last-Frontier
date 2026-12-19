class_name FlameSprite
extends AnimatedSprite2D
## Kamp ateşi ve lamba alevi (X2): V3'ün `campfire` / `lamp_flame` kareleri (4 kare @6, döngülü).
## Unshaded çizilir (Art Bible 3.2: ışık kaynakları gece renginden etkilenmez). Kare dosyası varsa
## yer tutucu çokgenler (`placeholders`) gizlenir; yoksa sprite görünmez ve eski çizim (flame.gd
## titremesiyle) kalır. Işık titremesi kareyle uyumlu: `light` (NightLight) enerjisi her karede
## `FRAME_SCALES` ile çarpılır.

const GROUP := &"flame_sprites"
## Kare başına ışık çarpanı (flame.gd'deki yer tutucu ölçekleriyle aynı ritim).
const FRAME_SCALES: Array[float] = [1.0, 0.85, 1.12, 0.92]

## Efekt kimliği: `campfire` ya da `lamp_flame`.
@export var effect_id: StringName = &"campfire"
## Senkron titreyecek ışık.
@export var light_path: NodePath
## Kare varken gizlenecek yer tutucular.
@export var placeholders: Array[NodePath] = []

var light: NightLight

func _ready() -> void:
	add_to_group(GROUP)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	light = get_node_or_null(light_path) as NightLight
	var f := VisualKit.load_frames(VisualKit.frames_path("effects", String(effect_id)))
	if f == null or f.get_animation_names().is_empty():
		sprite_frames = null
		visible = false
		return
	sprite_frames = f
	# Karenin alt kenarı zemin (düğüm konumu).
	offset = Vector2(0.0, -roundf(VisualKit.frame_size(f).y * 0.5))
	for p in placeholders:
		var n := get_node_or_null(p) as CanvasItem
		if n:
			n.visible = false
			n.set_process(false)
	visible = true
	frame_changed.connect(_on_frame_changed)
	var anim: StringName = &"default" if f.has_animation(&"default") else f.get_animation_names()[0]
	play(anim)
	# Lambalar aynı anda titremesin.
	frame = randi() % maxi(f.get_frame_count(anim), 1)
	_on_frame_changed()

func has_frames() -> bool:
	return sprite_frames != null

func _on_frame_changed() -> void:
	if light:
		light.set_frame_scale(FRAME_SCALES[frame % FRAME_SCALES.size()])
