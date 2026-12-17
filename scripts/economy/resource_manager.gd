extends Node
## Kaynak miktarlarını tutar (GDD 7). Maliyetler {Const.RES_WOOD: 5, Const.RES_METAL: 2} biçiminde sözlüktür.

var _amounts: Dictionary = {}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	reset()

func reset() -> void:
	for type in Const.ALL_RESOURCES:
		_amounts[type] = int(Balance.STARTING_RESOURCES.get(type, 0))
		EventBus.resource_changed.emit(type, _amounts[type])

func get_amount(type: StringName) -> int:
	return _amounts.get(type, 0)

func get_all() -> Dictionary:
	return _amounts.duplicate()

func add(type: StringName, amount: int) -> void:
	if not _amounts.has(type):
		push_error("Bilinmeyen kaynak türü: %s" % type)
		return
	if amount <= 0:
		return
	_amounts[type] += amount
	EventBus.resource_changed.emit(type, _amounts[type])

func can_afford(cost: Dictionary) -> bool:
	for type in cost:
		if get_amount(type) < int(cost[type]):
			return false
	return true

## Yeterli kaynak varsa harcar ve true döner; yoksa hiçbir şeyi değiştirmez.
func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for type in cost:
		_amounts[type] -= int(cost[type])
		EventBus.resource_changed.emit(type, _amounts[type])
	return true

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "resources"

func get_save_data() -> Dictionary:
	var out := {}
	for type in _amounts:
		out[String(type)] = _amounts[type]
	return out

func load_save_data(data: Dictionary) -> void:
	for key in data:
		var type := StringName(key)
		if _amounts.has(type):
			_amounts[type] = int(data[key])
			EventBus.resource_changed.emit(type, _amounts[type])
