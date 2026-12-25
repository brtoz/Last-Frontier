class_name HarvestVisual
extends Node2D
## `HarvestSource` çizimi: `ResourcePickup` ekler ve kalan miktar değişince `show_ratio` çağırır. Bir şey alınınca
## nesne kısaca silkelenir.

const SHAKE_SEC := 0.28
const LAYER_GROUP := &"nature_layer"

var source: HarvestSource
var look := HarvestSource.Look.FULL
var _shake := 0.0
var _ratio := -1.0
var _home_x := 0.0
var mirrored := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)

## Binaların önünde, karakterlerin arasında değil arkasında dursun: haritada `LAYER_GROUP` düğümü (Buildings ile Units
## arası) varsa oraya taşınır. Yoksa (tek başına sahne) sahibinin altında kalır.
func attach_to_world(owner_pickup: Node2D) -> void:
	var layer := get_tree().get_first_node_in_group(LAYER_GROUP) as Node2D
	if layer == null:
		return
	_home_x = owner_pickup.global_position.x
	reparent(layer, false)
	if source.behind:
		z_as_relative = false
		z_index = -1
	position = Vector2(_home_x, owner_pickup.global_position.y)

func show_ratio(r: float) -> void:
	if _ratio >= 0.0 and r < _ratio and is_inside_tree():
		_shake = SHAKE_SEC
		set_process(true)
	_ratio = r
	var l := source.look(r)
	if l != look:
		look = l
		queue_redraw()

func _process(delta: float) -> void:
	_shake -= delta
	position.x = _home_x + (0.0 if _shake <= 0.0 else roundf(sin(_shake * 44.0)))
	if _shake <= 0.0:
		set_process(false)

func _draw() -> void:
	var s := source.frame_size()
	draw_texture_rect_region(source.texture, Rect2(-roundf(s.x * 0.5), 1.0 - s.y, -s.x if mirrored else s.x, s.y), Rect2(s.x * look, 0, s.x, s.y))
