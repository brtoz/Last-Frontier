class_name TouchControls
extends Control
## Dokunmatik kontrol kökü: yerleşimi güvenli alana ve ekran oranına göre kurar.

@export var margin := 12.0
@export var joystick_size := Vector2(130, 110)
@export var interact_size := Vector2(64, 64)
@export var menu_size := Vector2(44, 44)
## Çizilen daireler dokunma alanından küçüktür (px yarıçap).
@export var menu_radius := 13.0
@export var order_radius := 19.0
## Topla / Burada tut düğmesi (KARARLAR 89: en az 48 px).
@export var order_size := Vector2(52, 52)
## A3: dayanıklılık halkası + çanta göstergesi (joystick'in sağında, alt kenara hizalı).
@export var gauges_size := Vector2(34, 44)
@export var gauges_gap := 2.0

## Dokunuş sayılması için parmağın en çok kayabileceği mesafe (px). Bundan uzun (sn) basış da bir kez etkileşir,
## ama yalnız basıldığı andaki bedelsiz nesneyle.
@export var tap_max_move := 14.0
@export var tap_max_sec := 0.4
## Bedelli nesnede basılı tutarken parmağın kayabileceği mesafe (px): titreyen parmak ödemeyi kesmesin.
@export var hold_max_move := 32.0

var _tap_finger := -1
var _tap_start := Vector2.ZERO
var _tap_time := 0.0
## Basış başladığından beri seçili olan nesne (`get_instance_id`; seçim değiştiyse ya da yoksa 0).
var _tap_target := 0
## Araştırma balonunun "Tümü" düğmesine basıldı; parmak orada kalkarsa yönetim ekranı açılır.
var _on_all := false
## Dokunan parmak bedelli bir nesneyi ödemek için basılı tutuluyor.
var _holding := false

@onready var joystick: VirtualJoystick = $Joystick
@onready var interact_button: ContextButton = $InteractButton
@onready var menu_button: TouchButton = $MenuButton
@onready var gauges: PlayerGauges = $PlayerGauges
@onready var order_button: OrderButton = $OrderButton

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button.action = &"open_menu"
	menu_button.icon_name = &"menu"
	menu_button.draw_radius = menu_radius
	order_button.draw_radius = order_radius
	menu_button.set_label_text(tr("Menü"))
	EventBus.interaction_target_changed.connect(func(_t: Node) -> void: _tap_target = 0)
	get_viewport().size_changed.connect(layout)
	layout()

## Y1: dil değişince düğme yazısı yeniden çevrilir. Kontroller gizlenince (diyalog), oyun duraklayınca ya da
## uygulama arkaya geçince parmağın kalktığı duyulmayabilir: dokunuş orada biter.
func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_TRANSLATION_CHANGED:
			menu_button.set_label_text(tr("Menü"))
		NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE:
			_end_touch()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_end_touch()

## Basılı tutan parmak arayüzün üstünde kalksa da ödeme durur.
func _input(event: InputEvent) -> void:
	if _holding and event is InputEventScreenTouch and not event.pressed and event.index == _tap_finger:
		_end_touch()

## Ekrana dokunuş etkileşimdir (sağdaki düğmenin yerine): bedelsiz nesnede dokunuş (uzun basış da
## sayılır, parmak kalkınca bir kez), bedelli nesnede basılı tutma. Yalnız ilk parmak sayılır; joystick'i tutan parmak ve joystick, gösterge, menü ve emir
## düğmesinin üstünde başlayan dokunuşlar sayılmaz. Araştırma balonunda karta basmak o araştırmayı seçer; bonus kartına dokunmak seçer, yeniden dokunmak onaylar. Emir düğmesine ikinci parmakla basmak ödemeyi kesmez. Menü, diyalog gibi arayüzler dokunuşu kendileri tüketir.
func _unhandled_input(event: InputEvent) -> void:
	if not interact_button.tap_anywhere:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.index == _tap_finger:
				_end_touch()  # kalktığı duyulmamış parmak yeniden bastı
			if _tap_finger == -1 and not _on_control(event.position) and not _on_order(event.position):
				# Bonus kartına dokunuş orada biter: seçer ya da onaylar, etkileşim yollamaz.
				if interact_button.bonus.tap_at(event.position):
					return
				_tap_finger = event.index
				_tap_start = event.position
				_tap_time = Time.get_ticks_msec() / 1000.0
				_tap_target = _target_id()
				_on_all = interact_button.balloon.is_on_all(event.position)
				if _on_all:
					return
				interact_button.balloon.select_at(event.position)
				_holding = not interact_button.target_cost().is_empty() and interact_button.press()
		elif event.index == _tap_finger:
			if _holding:
				_end_touch()
				return
			_tap_finger = -1
			if _on_all:
				if interact_button.balloon.is_on_all(event.position):
					EventBus.research_menu_requested.emit()
				return
			var held := Time.get_ticks_msec() / 1000.0 - _tap_time
			if event.position.distance_to(_tap_start) <= tap_max_move and (held <= tap_max_sec or _same_free_target()):
				interact_button.tap()
	elif event is InputEventScreenDrag and event.index == _tap_finger:
		if event.position.distance_to(_tap_start) > (hold_max_move if _holding else tap_max_move) \
				or (_holding and _on_control(event.position)):
			_end_touch()

func _target_id() -> int:
	return interact_button.target.get_instance_id() if is_instance_valid(interact_button.target) else 0

## Uzun basış bitince: seçili nesne hâlâ basıldığı andaki nesne ve bedelsiz mi.
func _same_free_target() -> bool:
	return _tap_target != 0 and _tap_target == _target_id() and interact_button.target_cost().is_empty()

## Dokunuşu bitirir; basılı tutuluyorsa ödemeyi bırakır.
func _end_touch() -> void:
	_tap_finger = -1
	if _holding:
		_holding = false
		interact_button.release()

func is_holding() -> bool:
	return _holding

func _on_control(pos: Vector2) -> bool:
	for c in [joystick, menu_button, gauges]:
		if c != null and c.is_visible_in_tree() and (c as Control).get_global_rect().grow(6.0).has_point(pos):
			return true
	return false

func _on_order(pos: Vector2) -> bool:
	return order_button.is_visible_in_tree() and order_button.get_global_rect().has_point(pos)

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
	# Sağ alt köşe; eski görünür etkileşim düğmesi kullanılıyorsa onun üstü.
	order_button.size = order_size
	order_button.position = Vector2(vp.x - ins.z - margin - order_size.x, vp.y - ins.w - margin - order_size.y
			- (0.0 if interact_button.tap_anywhere else interact_size.y + margin))
	menu_button.size = menu_size
	# Dokunma alanı köşeye kadar uzanır, çizilen küçük daire ortasındadır.
	menu_button.position = Vector2(vp.x - ins.z - menu_size.x - 1.0, ins.y + 1.0)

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
