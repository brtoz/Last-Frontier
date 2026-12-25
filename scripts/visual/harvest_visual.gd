class_name HarvestVisual
extends Node2D
## `HarvestSource` çizimi: `ResourcePickup` ekler ve kalan miktar değişince `show_ratio` çağırır. Bir şey alınınca
## nesne kısaca silkelenir.

## Seçili kaynağın çevresindeki bir piksellik sıcak kontur: hangi ağacın, hangi hurdanın toplanacağı yazısız anlaşılır.
class Outline extends Node2D:
	const COLOR := Color("ffd98a")
	## Alttaki bu kadar satır (ot) konturlanmaz.
	const FOOT := 7.0
	static var _mat: ShaderMaterial
	var owner_visual: HarvestVisual
	func _init(v: HarvestVisual) -> void:
		owner_visual = v
		show_behind_parent = true
		visible = false
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = preload("res://shaders/silhouette.gdshader")
		material = _mat
	func _draw() -> void:
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			owner_visual.draw_look(self, d, COLOR, FOOT)

const SHAKE_SEC := 0.28
const LAYER_GROUP := &"nature_layer"

var source: HarvestSource
var look := HarvestSource.Look.FULL
var _shake := 0.0
var _ratio := -1.0
var _home_x := 0.0
var mirrored := false
## Bu çizimin yığını (`ResourcePickup`): seçilince kontur belirir.
var pickup: Node = null
var _outline: Outline

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)
	_outline = Outline.new(self)
	add_child(_outline)
	EventBus.interaction_target_changed.connect(_on_target_changed)

func _on_target_changed(t: Node) -> void:
	_outline.visible = pickup != null and t == pickup

func is_highlighted() -> bool:
	return _outline != null and _outline.visible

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
		if _outline != null:
			_outline.queue_redraw()

func _process(delta: float) -> void:
	_shake -= delta
	position.x = _home_x + (0.0 if _shake <= 0.0 else roundf(sin(_shake * 44.0)))
	if _shake <= 0.0:
		set_process(false)

func _draw() -> void:
	draw_look(self, Vector2.ZERO, Color.WHITE)

func draw_look(on: CanvasItem, shift: Vector2, color: Color, foot := 0.0) -> void:
	var s := source.frame_size()
	on.draw_texture_rect_region(source.texture, Rect2(shift.x - roundf(s.x * 0.5), shift.y + 1.0 - s.y, -s.x if mirrored else s.x, s.y - foot),
			Rect2(s.x * look, 0, s.x, s.y - foot), color)
