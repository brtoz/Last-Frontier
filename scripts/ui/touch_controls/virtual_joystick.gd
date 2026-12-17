class_name VirtualJoystick
extends Control
## Sanal joystick; yalnızca yatay eksen kullanılır. Değeri move_left/move_right
## eylemlerine yazar (klavye A/D ile aynı yol).

@export var radius := 40.0

## -1 (sol) .. +1 (sağ)
var value := 0.0
var _finger := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _local(pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * pos

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger == -1 and is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(_local(event.position)):
				_finger = event.index
				set_value(_value_from(_local(event.position)))
		elif event.index == _finger:
			_finger = -1
			set_value(0.0)
	elif event is InputEventScreenDrag and event.index == _finger:
		set_value(_value_from(_local(event.position)))

func _value_from(local: Vector2) -> float:
	return clampf((local.x - size.x * 0.5) / radius, -1.0, 1.0)

func set_value(v: float) -> void:
	value = clampf(v, -1.0, 1.0)
	if value > 0.0:
		Input.action_release("move_left")
		Input.action_press("move_right", value)
	elif value < 0.0:
		Input.action_release("move_right")
		Input.action_press("move_left", -value)
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, radius, Color(0.1, 0.1, 0.12, 0.45))
	draw_arc(c, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
	draw_circle(c + Vector2(value * radius, 0), radius * 0.45, Color(1, 1, 1, 0.6 if _finger != -1 else 0.35))

func _exit_tree() -> void:
	if _finger != -1:
		_finger = -1
		set_value(0.0)
