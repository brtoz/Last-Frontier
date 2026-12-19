class_name TouchControls
extends Control
## Dokunmatik kontrol kökü: yerleşimi güvenli alana ve ekran oranına göre kurar.

@export var margin := 12.0
@export var joystick_size := Vector2(130, 110)
@export var interact_size := Vector2(64, 64)
@export var menu_size := Vector2(36, 36)
## A3: dayanıklılık halkası + çanta göstergesi (joystick'in sağında, alt kenara hizalı).
@export var gauges_size := Vector2(34, 44)
@export var gauges_gap := 2.0

@onready var joystick: VirtualJoystick = $Joystick
@onready var interact_button: ContextButton = $InteractButton
@onready var menu_button: TouchButton = $MenuButton
@onready var gauges: PlayerGauges = $PlayerGauges

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button.action = &"open_menu"
	menu_button.set_label_text(tr("Menü"))
	get_viewport().size_changed.connect(layout)
	layout()

## Y1: dil değişince düğme yazısı yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		menu_button.set_label_text(tr("Menü"))

func layout() -> void:
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	var ins := current_insets(vp)
	joystick.size = joystick_size
	joystick.position = Vector2(ins.x + margin, vp.y - ins.w - margin - joystick_size.y)
	gauges.size = gauges_size
	gauges.position = Vector2(joystick.position.x + joystick_size.x + gauges_gap, vp.y - ins.w - margin - gauges_size.y)
	interact_button.size = interact_size
	interact_button.position = Vector2(vp.x - ins.z - margin - interact_size.x, vp.y - ins.w - margin - interact_size.y)
	menu_button.size = menu_size
	menu_button.position = Vector2(vp.x - ins.z - margin - menu_size.x, ins.y + margin)

func current_insets(vp: Vector2) -> Vector4:
	var screen := DisplayServer.window_get_current_screen()
	return compute_insets(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_position(screen),
			DisplayServer.screen_get_size(screen), vp, DisplayServer.window_get_size())

## Güvenli alan boşluklarını (sol, üst, sağ, alt) görüntü birimine çevirir.
static func compute_insets(safe: Rect2i, screen_pos: Vector2i, screen_size: Vector2i, vp_size: Vector2, window_size: Vector2i) -> Vector4:
	if safe.size.x <= 0 or safe.size.y <= 0 or window_size.x <= 0 or window_size.y <= 0:
		return Vector4.ZERO
	var l := maxf(0.0, safe.position.x - screen_pos.x)
	var t := maxf(0.0, safe.position.y - screen_pos.y)
	var r := maxf(0.0, screen_pos.x + screen_size.x - safe.end.x)
	var b := maxf(0.0, screen_pos.y + screen_size.y - safe.end.y)
	var sx := vp_size.x / window_size.x
	var sy := vp_size.y / window_size.y
	return Vector4(l * sx, t * sy, r * sx, b * sy)
