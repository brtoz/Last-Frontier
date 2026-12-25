class_name LampGlow
extends Node2D
## Sokak lambasının gece görünüşü: alevin çevresinde hâle, aydınlanan direk başı ve yere düşen basamaklı ışık. Fener
## ipiyle (`SettlementYard`) aynı dil. Dünyanın karartmasından etkilenmez; gündüz görünmez.

const HALO := Color("f5a942")
const WOOD_LIT := Color("d59a3c")
const POOL_LIGHT := Color("c9782e")
const POOL := preload("res://assets/environment/ortak/ortam/isik_yer.png")
## Alevin yeri ve direğin aydınlanan boyu (px).
@export var flame_at := Vector2(7.5, -80.0)
@export var lit_height := 15.0

var _pool: Sprite2D
static var _halos := {}
var _shown := -1.0

## Basamaklı ışık halkası: beyaz doku, her yarıçapın içi kendi saydamlığında (dıştan içe). Doku tek çizimde toplanır;
## her daire ayrı çizim çağrısı olurdu.
static func halo(radii: Array[float], alphas: Array[float]) -> Texture2D:
	var key := str(radii, alphas)
	if not _halos.has(key):
		var r := int(radii[0])
		var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for y in r * 2:
			for x in r * 2:
				var d := Vector2(x - r + 0.5, y - r + 0.5).length()
				for i in radii.size():
					if d <= radii[i]:
						img.set_pixel(x, y, Color(1, 1, 1, alphas[i]))
		_halos[key] = ImageTexture.create_from_image(img)
	return _halos[key]

func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	_pool = Sprite2D.new()
	_pool.texture = POOL
	_pool.position = Vector2(roundf(flame_at.x), roundf(POOL.get_height() * 0.5) - 1.0)
	_pool.z_as_relative = false  # zeminin üstünde
	_pool.modulate = POOL_LIGHT
	var add := m.duplicate() as CanvasItemMaterial
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_pool.material = add
	add_child(_pool)

func _process(_delta: float) -> void:
	var g := clampf(DayNightVisual.darkness / 0.5, 0.0, 1.0)
	if absf(g - _shown) < 0.02:
		return
	_shown = g
	visible = g > 0.02
	modulate.a = g
	queue_redraw()

func _draw() -> void:
	draw_texture(halo([15.0, 10.0, 5.0], [0.08, 0.19, 0.35]), (flame_at - Vector2(15.0, 15.0)).round(), HALO)
	# direğin üst ucu ve kol: aleve yakın yer daha parlak
	draw_rect(Rect2(-1.5, -84.0, 10.5, 1.0), WOOD_LIT)
	for i in 3:
		var h := lit_height / 3.0
		draw_rect(Rect2(0.5, -81.0 + h * i, 1.0, h), Color(WOOD_LIT, 0.9 - 0.28 * i))
