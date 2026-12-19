extends Node
## Ekipman (autoload, Aşama 9, KARARLAR 60). Bulunan nadir ekipmanlar kalıcıdır.
## `TechManager` çarpan kaynağıdır (EquipmentData.modifiers); ek değerler `bonus(key)` ile okunur,
## bayrak gibi etkiler `has(id)` ile. Veri: `data/equipment/*.tres`. Kayıt kimliği `equipment`.

const DATA_DIR := "res://data/equipment"

var _catalog: Dictionary = {}   # id -> EquipmentData
var _owned: Array[StringName] = []

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	_load_catalog()
	TechManager.register_source(self)

func _load_catalog() -> void:
	_catalog.clear()
	var dir := DirAccess.open(DATA_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		var fname := f.trim_suffix(".remap")
		if not fname.ends_with(".tres"):
			continue
		var d := load(DATA_DIR + "/" + fname) as EquipmentData
		if d != null and d.id != &"":
			_catalog[d.id] = d

func reset() -> void:
	var keys := _all_modifier_keys()
	_owned.clear()
	TechManager.notify_changed(keys)

## Tüm ekipman verileri (arayüzün "?" listesi için), id sırasıyla.
func catalog() -> Array[EquipmentData]:
	var out: Array[EquipmentData] = []
	var ids := _catalog.keys()
	ids.sort()
	for id in ids:
		out.append(_catalog[id])
	return out

func get_data(id: StringName) -> EquipmentData:
	return _catalog.get(id) as EquipmentData

func has(id: StringName) -> bool:
	return _owned.has(id)

func owned() -> Array[StringName]:
	return _owned.duplicate()

## Ekipmanı verir; ilk kez verildiyse `equipment_found` yayılır ve true döner.
func grant(id: StringName) -> bool:
	if id == &"" or _owned.has(id):
		return false
	_owned.append(id)
	EventBus.equipment_found.emit(id)
	var d := get_data(id)
	if d != null:
		TechManager.notify_changed(d.modifiers.keys())
	return true

## TechManager çarpan kaynağı.
func source_modifier(key: StringName) -> float:
	var m := 1.0
	for id in _owned:
		var d := get_data(id)
		if d != null:
			m *= float(d.modifiers.get(key, 1.0))
	return m

## Sahip olunan ekipmanların ek değer toplamı (yoksa 0).
func bonus(key: StringName) -> float:
	var total := 0.0
	for id in _owned:
		var d := get_data(id)
		if d != null:
			total += float(d.bonuses.get(key, 0.0))
	return total

func _all_modifier_keys() -> Array:
	var keys := []
	for id in _owned:
		var d := get_data(id)
		if d != null:
			keys.append_array(d.modifiers.keys())
	return keys

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "equipment"

func get_save_data() -> Dictionary:
	var ids: Array[String] = []
	for id in _owned:
		ids.append(String(id))
	return {"owned": ids}

func load_save_data(data: Dictionary) -> void:
	reset()
	for id in data.get("owned", []):
		var sid := StringName(String(id))
		if not _owned.has(sid):
			_owned.append(sid)
	TechManager.notify_changed(_all_modifier_keys())
