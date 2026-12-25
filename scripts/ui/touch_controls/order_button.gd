class_name OrderButton
extends TouchButton
## Emir düğmesi (KARARLAR 89, 96). Karargâh kurulunca gündüz, ilk askerden sonra her zaman görünür
## (`UnitManager.can_order`). Peşinde kimse yokken "Topla" (yakındaki asker ve köylüler liderin peşine takılır),
## asker varken "Burada tut" (liderin durduğu yerde mevzilenirler), yalnız köylü varken "Bırak".

const RALLY_TEXT := "Topla"  # i18n
const HOLD_TEXT := "Burada tut"  # i18n
const RELEASE_TEXT := "Bırak"  # i18n
const LABEL_INSET := 7.0
## Yazının simgesi (düğmede yalnız simge durur).
const ICONS := {RALLY_TEXT: &"order_rally", HOLD_TEXT: &"order_hold", RELEASE_TEXT: &"order_release"}

func _ready() -> void:
	super._ready()
	# İki kelimelik yazı halkaya değmeden iki satıra iner.
	_label.offset_left = LABEL_INSET
	_label.offset_right = -LABEL_INSET
	EventBus.unit_orders_changed.connect(refresh)
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: refresh())
	for sig: Signal in [EventBus.night_started, EventBus.day_started, EventBus.building_completed, EventBus.load_completed]:
		sig.connect(func(_v: Variant) -> void: refresh())
	visible = false
	set_process(false)
	# UnitManager sahnede sonra hazır olabilir.
	refresh.call_deferred()

## Oyun duraklarken basılı kalan parmağın kalktığı duyulmaz: düğme takılı kalmasın.
func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		refresh()
	elif what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_PAUSED:
		_finger = -1
		_set_pressed(false)

func refresh() -> void:
	var um := _manager()
	visible = um != null and um.can_order()
	var villagers := follow_ratio() > 0.0
	var text := HOLD_TEXT if is_following() else (RELEASE_TEXT if villagers else RALLY_TEXT)
	set_label_text(tr(text))
	icon_name = ICONS[text]
	set_process(villagers)
	queue_redraw()

## Köylülerin kalan süresi halkada azalır.
func _process(_delta: float) -> void:
	queue_redraw()

## Peşindeki köylülerin kalan takip süresinin oranı (köylü yoksa 0).
func follow_ratio() -> float:
	var um := _manager()
	var left := 0.0
	if um != null:
		for u: Unit in um.called():
			left = maxf(left, u.called_left)
		left /= maxf(um.setup.villager_follow_sec, 0.01)
	return left

## Liderin peşinde asker var mı (düğme "Burada tut" der).
func is_following() -> bool:
	var um := _manager()
	return um != null and not um.escorts().is_empty()

func _set_pressed(value: bool) -> void:
	var was := is_pressed
	super._set_pressed(value)
	if value and not was:
		_give_order()

func _give_order() -> void:
	var um := _manager()
	var leader := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if um == null or leader == null:
		return
	if um.toggle_order(leader.global_position.x) == &"":
		EventBus.interaction_denied.emit(self, tr("Yakında çağrılacak kimse yok"))
	else:
		AudioManager.play_ui(&"ui_click")

func _manager() -> UnitManager:
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager if is_inside_tree() else null

## Peşinde asker varken düğme lamba renkli bir halkayla çevrilir; köylü varken içeride, kalan süre kadar
## yeşil bir yay durur.
func _draw() -> void:
	super._draw()
	var left := follow_ratio()
	if left > 0.0:
		draw_arc(size * 0.5, look_radius() - 3.0, -PI * 0.5, -PI * 0.5 + TAU * left, 32, UiStyle.GOOD, 3.0)
	if is_following():
		draw_arc(size * 0.5, look_radius() - 1.0, 0.0, TAU, 32, UiStyle.LAMP, 2.0)
