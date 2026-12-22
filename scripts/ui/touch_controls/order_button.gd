class_name OrderButton
extends TouchButton
## Asker emri (KARARLAR 89): yerleşimde asker varken görünen tek düğme. Peşinde asker yokken "Topla"
## (yakındakiler liderin peşine takılır), varken "Burada tut" (liderin durduğu yerde mevzilenirler).

const RALLY_TEXT := "Topla"  # i18n
const HOLD_TEXT := "Burada tut"  # i18n
const LABEL_INSET := 7.0

func _ready() -> void:
	super._ready()
	# İki kelimelik yazı halkaya değmeden iki satıra iner.
	_label.offset_left = LABEL_INSET
	_label.offset_right = -LABEL_INSET
	EventBus.unit_orders_changed.connect(refresh)
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: refresh())
	visible = false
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
	visible = um != null and not um.get_units(Const.ROLE_SOLDIER).is_empty()
	set_label_text(tr(HOLD_TEXT) if is_following() else tr(RALLY_TEXT))
	queue_redraw()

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
		EventBus.interaction_denied.emit(self, tr("Yakında asker yok"))
	else:
		AudioManager.play_ui(&"ui_click")

func _manager() -> UnitManager:
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager if is_inside_tree() else null

## Peşinde asker varken düğme lamba renkli bir halkayla çevrilir.
func _draw() -> void:
	super._draw()
	if is_following():
		draw_arc(size * 0.5, minf(size.x, size.y) * 0.5 - 1.0, 0.0, TAU, 32, UiStyle.LAMP, 3.0)
