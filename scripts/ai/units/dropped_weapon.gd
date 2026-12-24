class_name DroppedWeapon
extends Interactable
## Vurulan askerin düşürdüğü silah (KARARLAR 109). Yerde, duvarın içinde durur; gündüz lider dokununca (bedelsiz)
## sağlam bir köylü gelip alır ve asker olur. Gece alınamaz: aynı gece asker geri kazanılmaz. Kurallar ve kayıt
## UnitManager'dadır (`drop_weapon`, `take_weapon`, `weapon_block`).

const GROUP := &"dropped_weapons"

## Almaya gelen köylü. Tipsiz: silinmiş olabilir.
var _taker: Variant = null

@onready var _marker: CanvasItem = $Marker

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	EventBus.night_started.connect(func(_day: int) -> void: _refresh())
	EventBus.day_started.connect(func(_day: int) -> void: _refresh())
	set_process(false)
	_refresh()

## Köylü yola çıktı: silah o gelene kadar görünür kalır, ama başkasına verilemez.
func take(unit: Unit) -> void:
	_taker = unit
	set_process(true)
	_refresh()

func is_taken() -> bool:
	return _taker != null

## Alan asker oldu ya da yolda kampa kaçtı (o zaman silahı yeniden kendisi düşürür): buradaki silah kalkar.
func _process(_delta: float) -> void:
	var u := _taker as Unit if is_instance_valid(_taker) else null
	if u == null or not u.is_alive() or not u.has_pending_role():
		queue_free()

func can_interact(_actor: Node) -> bool:
	return not is_taken() and not DayNightManager.is_night() and _manager() != null

func get_prompt() -> String:
	match _manager().weapon_block() if _manager() != null else &"no_unit":
		&"last_worker":
			return tr("Son işçi: önce birini işe al")
		&"no_unit":
			return tr("Silahı alacak sağlam köylü yok")
	return get_title()

func get_title() -> String:
	return "%s: %s → %s" % [tr("Silahı geri ver"), UiStyle.role_name(Const.ROLE_WORKER), UiStyle.role_name(Const.ROLE_SOLDIER)]

func _on_interact(_actor: Node) -> void:
	if not _manager().take_weapon(self):
		deny()

func _manager() -> UnitManager:
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager if is_inside_tree() else null

func _refresh() -> void:
	_marker.visible = not is_taken() and not DayNightManager.is_night()
