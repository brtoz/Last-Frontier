class_name TouchButton
extends Control
## Dokunmatik daire düğme. Basılınca `action` eylemini InputEventAction olarak yollar
## (klavye tuşuyla aynı yoldan geçer). Çoklu dokunuşa uygun: kendi parmağını izler.

@export var action: StringName = &""
@export var label_text := ""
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
	modulate.a = 0.85 if (enabled and is_pressed) else (0.6 if enabled else 0.25)
	queue_redraw()

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	draw_circle(c, r, Color(0.1, 0.1, 0.12, 0.7))
	draw_arc(c, r - 1.0, 0.0, TAU, 32, Color(1, 1, 1, 0.8), 2.0)
	if is_pressed:
		draw_circle(c, r - 4.0, Color(1, 1, 1, 0.25))

func _exit_tree() -> void:
	if is_pressed:
		_finger = -1
		_set_pressed(false)
