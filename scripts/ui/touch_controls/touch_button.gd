class_name TouchButton
extends Control
## Dokunmatik daire düğme. Basılınca `action` eylemini InputEventAction olarak yollar
## (klavye tuşuyla aynı yoldan geçer). Çoklu dokunuşa uygun: kendi parmağını izler.

@export var action: StringName = &""
@export var label_text := ""
## Yazı yerine çizilen simge (`UiIcons`); doluysa `label_text` yalnız ad olarak kalır.
@export var icon_name: StringName = &"":
	set(v):
		icon_name = v
		if _label != null:
			_label.visible = v == &""
			_update_look()
		queue_redraw()
## Çizilen dairenin yarıçapı (0: düğme kadar). Dokunma alanı her zaman `size`dır.
@export var draw_radius := 0.0
@export var enabled := true:
	set(v):
		enabled = v
		_update_look()

var is_pressed := false
var _finger := -1
var _label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 10)
	_label.text = label_text
	_label.visible = icon_name == &""
	add_child(_label)
	_update_look()

func set_label_text(text: String) -> void:
	label_text = text
	if _label != null:
		_label.text = text

func _hit(pos: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * pos
	return Rect2(Vector2.ZERO, size).has_point(local)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger == -1 and enabled and is_visible_in_tree() and _hit(event.position):
				_finger = event.index
				_set_pressed(true)
		elif event.index == _finger:
			_finger = -1
			_set_pressed(false)
	elif event is InputEventScreenDrag and event.index == _finger:
		if not _hit(event.position):
			_finger = -1
			_set_pressed(false)

func _set_pressed(value: bool) -> void:
	if is_pressed == value:
		return
	is_pressed = value
	if action != &"":
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = value
		ev.strength = 1.0 if value else 0.0
		Input.parse_input_event(ev)
	_update_look()

func _update_look() -> void:
	modulate.a = 1.0 if (enabled and is_pressed) else ((0.85 if icon_name != &"" else 0.6) if enabled else 0.25)
	queue_redraw()

func _draw() -> void:
	var r := look_radius()
	var c := size * 0.5
	draw_circle(c, r, Color(UiStyle.INK, 0.6))
	var tex := UiIcons.icon(icon_name) if icon_name != &"" else null
	if tex == null:
		draw_arc(c, r - 1.0, 0.0, TAU, 32, Color(1, 1, 1, 0.8), 2.0)
	else:
		draw_arc(c, r - 0.5, 0.0, TAU, 32, Color(UiStyle.PAPER, 0.45), 1.0)
		draw_texture(tex, (c - tex.get_size() * 0.5).round())
	if is_pressed:
		draw_circle(c, r - 4.0, Color(1, 1, 1, 0.25))

func look_radius() -> float:
	return draw_radius if draw_radius > 0.0 else minf(size.x, size.y) * 0.5

func _exit_tree() -> void:
	if is_pressed:
		_finger = -1
		_set_pressed(false)
