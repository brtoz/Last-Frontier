extends Node
## Kaynak miktarlarını tutar (GDD 7). Maliyetler {Const.RES_WOOD: 5, Const.RES_METAL: 2} biçiminde sözlüktür.

var _amounts: Dictionary = {}
## Kaynak başına depo kapasitesi. Kayıt yoksa sınırsız. I (ekonomi) Depo binalarıyla ayarlar.
var _capacity: Dictionary = {}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	reset()

func reset() -> void:
	_capacity.clear()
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
	var cap := get_capacity(type)
	var new_amount: int = _amounts[type] + amount
	if cap >= 0:
		new_amount = mini(new_amount, cap)
	if new_amount == _amounts[type]:
		return
	_amounts[type] = new_amount
	EventBus.resource_changed.emit(type, _amounts[type])

## Depoya daha ne kadar sığar. Sınırsızsa -1.
func free_space(type: StringName) -> int:
	var cap := get_capacity(type)
	return -1 if cap < 0 else maxi(cap - get_amount(type), 0)

## Kapasite: -1 sınırsız. Mevcut miktar kapasiteyi aşarsa fazlası silinmez (yeni ekleme yapılamaz).
func get_capacity(type: StringName) -> int:
	return int(_capacity.get(type, -1))

func set_capacity(type: StringName, capacity: int) -> void:
	if not _amounts.has(type):
		push_error("Bilinmeyen kaynak türü: %s" % type)
		return
	if capacity < 0:
		_capacity.erase(type)
	else:
		_capacity[type] = capacity
	EventBus.resource_capacity_changed.emit(type, get_capacity(type))

## Sınırsız depolu kaynakta "dolu" sayılan stok (ihtiyaç hesabı için).
const NEED_REFERENCE := 100.0

## Kaynağın ihtiyacı: stok (yoldaki `pending` dahil) kapasiteye göre ne kadar düşükse o kadar yüksek (0..1).
## Üretim ve toplama işlerinin ortak aciliyet ölçeği (`Job.urgency`).
func need_ratio(type: StringName, pending := 0) -> float:
	var cap := get_capacity(type)
	var ref := float(cap) if cap > 0 else NEED_REFERENCE
	return 1.0 - clampf(float(get_amount(type) + pending) / ref, 0.0, 1.0)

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
