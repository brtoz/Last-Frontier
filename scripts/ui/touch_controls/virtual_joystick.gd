class_name VirtualJoystick
extends Control
## Sanal joystick; yalnızca yatay eksen kullanılır. Değeri move_left/move_right
## eylemlerine yazar (klavye A/D ile aynı yol). Çubuğu sonuna itmek (`radius`) yürütür; koşmak için parmak
## çubuğun dış halkasında (`radius` × `run_ring`) `LeaderConfig.run_hold_sec` kadar durur.

const CONFIG: LeaderConfig = preload("res://data/player/leader.tres")

@export var radius := 40.0
## Dokunulmazken çubuğun solukluğu ve boyu (dokunma alanı değişmez).
@export var idle_alpha := 0.32
@export var idle_scale := 0.7
## Koşu yayının yarı açısı (radyan).
const RUN_ARC := 0.6

## Koşu halkasının yarıçapı, `radius` katı. Koşu başlayınca parmak çubuğun kenarına (1.0) dönene kadar sürer.
@export var run_ring := 1.25

## Etkin joystick koşma istiyor mu (Player okur).
static var run_requested := false

## -1 (sol) .. +1 (sağ)
var value := 0.0
## Parmağın merkeze uzaklığı, `radius` katı (kırpılmamış, işaretli).
var _reach := 0.0
## Parmağın koşu halkasında geçirdiği süre (sn).
var _ring_time := 0.0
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
				set_value(_reach_from(_local(event.position)))
		elif event.index == _finger:
			_finger = -1
			set_value(0.0)
	elif event is InputEventScreenDrag and event.index == _finger:
		set_value(_reach_from(_local(event.position)))

func _reach_from(local: Vector2) -> float:
	return (local.x - size.x * 0.5) / radius

func _process(delta: float) -> void:
	tick_run(delta)

## Halkada geçen süreyi ilerletir; süre dolunca koşu isteği başlar.
func tick_run(delta: float) -> void:
	if absf(_reach) < (1.0 if run_requested else run_ring):
		_stop_run()
		return
	if run_requested:
		return
	_ring_time += delta
	run_requested = _ring_time >= CONFIG.run_hold_sec
	queue_redraw()

func _stop_run() -> void:
	if _ring_time > 0.0 or run_requested:
		queue_redraw()
	_ring_time = 0.0
	run_requested = false

## `v`: parmağın uzaklığı, `radius` katı; yürüme değeri ±1'e kırpılır.
func set_value(v: float) -> void:
	# Bırakınca ya da öteki yana geçince koşu yeniden tutma ister.
	if is_zero_approx(v) or signf(v) != signf(_reach):
		_stop_run()
	_reach = v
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
	if _finger == -1 and is_zero_approx(value):
		var r := radius * idle_scale
		draw_circle(c, r, Color(0.12, 0.1, 0.09, 0.45 * idle_alpha))
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, idle_alpha), 1.0)
		draw_circle(c, r * 0.4, Color(1, 1, 1, idle_alpha * 0.8))
		return
	draw_circle(c, radius, Color(0.12, 0.1, 0.09, 0.45))
	draw_arc(c, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
	# Koşu halkası: iki yanda soluk yay; parmak halkadayken o yanınki dolar, koşarken tam parlar.
	for side: float in [-1.0, 1.0]:
		var mid := 0.0 if side > 0.0 else PI
		var fill := 0.0
		if signf(_reach) == side:
			fill = 1.0 if run_requested else clampf(_ring_time / CONFIG.run_hold_sec, 0.0, 1.0)
		draw_arc(c, radius * run_ring, mid - RUN_ARC, mid + RUN_ARC, 16, Color(1, 0.85, 0.45, 0.3), 2.0)
		if fill > 0.0:
			draw_arc(c, radius * run_ring, mid - RUN_ARC * fill, mid + RUN_ARC * fill, 16, Color(1, 0.85, 0.45, 0.95), 3.0)
	draw_circle(c + Vector2(value * radius, 0), radius * 0.45, Color(1, 1, 1, 0.6 if _finger != -1 else 0.35))

## Oyun duraklarken, uygulama arkaya geçince ya da kontroller gizlenince parmağın kalktığı duyulmaz: çubuk
## bırakılır, yoksa lider sonra kendi kendine yürürdü.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_release()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_release()

func _release() -> void:
	_stop_run()
	if _finger != -1:
		_finger = -1
		set_value(0.0)

func _exit_tree() -> void:
	_release()
