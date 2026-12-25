class_name GainMarker
extends Node2D
## Kazanç işareti (KARARLAR 114): keşifte kazanılan şeyin üstünde kısa süre yükselip solan simge ve "+N" satırı.
## Sandık açılınca verdiği kaynaklar (`show_loot`), bulunan kişi yerleşime katılınca rolünün simgesi (`show_person`).
## Yazılı bildirim değildir (KARARLAR 94): HUD'a satır eklemez, dokunuş almaz, oyunu durdurmaz.
## Efekt kapsayıcısına (`Fx.container`) eklenir; `LIFE` saniye sonra kendini siler.

const GROUP := &"gain_markers"
const LIFE := 2.6
const FADE := 0.7
const RISE := 14.0
const ICON := 16.0
const GAP := 1.0
const ITEM_GAP := 5.0
const PAD := 3.0

## Sırayla çizilen parçalar: {"icon": Texture2D ya da null, "text": String, "color": Color}.
var items: Array[Dictionary] = []
var _age := 0.0
var _start_y := 0.0

## `loot` ({tür: miktar}) içindeki sıfırdan büyük kazançları `from` nesnesinin üstünde gösterir. Kazanç yoksa null.
static func show_loot(from: Node2D, loot: Dictionary, top := -44.0) -> GainMarker:
	var parts: Array[Dictionary] = []
	for type: Variant in loot:
		var n := int(loot[type])
		if n > 0:
			var t := StringName(String(type))
			parts.append({"icon": UiIcons.resource_icon(t), "text": "+%d" % n, "color": UiStyle.resource_color(t)})
	return _spawn(from, parts, top)

## Yerleşime katılan kişinin üstünde rol simgesi ve "+1".
static func show_person(unit: Node2D, top := -52.0) -> GainMarker:
	var role: Variant = unit.get("role") if unit != null else null
	if not role is StringName:
		return null
	return _spawn(unit, [{"icon": UiIcons.role_icon(role), "text": "+1", "color": UiStyle.GOOD}], top)

static func _spawn(from: Node2D, parts: Array[Dictionary], top: float) -> GainMarker:
	var box := Fx.container(from)
	if box == null or parts.is_empty():
		return null
	var m := GainMarker.new()
	m.items = parts
	box.add_child(m)
	m.global_position = from.global_position + Vector2(0.0, top)
	m._start_y = m.position.y
	return m

func _ready() -> void:
	add_to_group(GROUP)
	z_index = 50
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	position.y = _start_y - RISE * minf(_age / (LIFE - FADE), 1.0)
	modulate.a = clampf((LIFE - _age) / FADE, 0.0, 1.0)

## Gösterilen yazılar (test ve ekran okuma için), ör. ["+6", "+4"].
func texts() -> PackedStringArray:
	var out := PackedStringArray()
	for it in items:
		out.append(String(it.text))
	return out

func _item_width(it: Dictionary, font: Font) -> float:
	return ICON + GAP + font.get_string_size(String(it.text), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE).x

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := -ITEM_GAP
	for it in items:
		w += _item_width(it, font) + ITEM_GAP
	var x := -roundf(w * 0.5)
	# Kaynak istemindeki koyu hapla aynı biçim (`ContextButton`).
	var pill := UiStyle.flat_box(Color(UiStyle.INK, 0.6), Color.TRANSPARENT, 0, 0)
	pill.set_corner_radius_all(9)
	draw_style_box(pill, Rect2(x - PAD - 3.0, -PAD, w + PAD * 2.0 + 6.0, ICON + PAD * 2.0))
	for it in items:
		var tex := it.icon as Texture2D
		if tex != null:
			draw_texture_rect(tex, Rect2(x, 0.0, ICON, ICON), false)
		else:
			draw_rect(Rect2(x + 3.0, 3.0, ICON - 6.0, ICON - 6.0), it.color as Color)
		draw_string(font, Vector2(x + ICON + GAP, ICON * 0.5 + 4.0), String(it.text), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.PAPER)
		x += _item_width(it, font) + ITEM_GAP
