class_name HudUnlocks
extends Node
## HUD'un sonradan açılan göstergeleri (KARARLAR 94): mermi stoğu, ilaç, yakıt, moral ve hava. Her biri ilk kez
## anlam kazanınca bu kayıt için açılır ve bir daha kapanmaz; ilk günler sade kalsın diye `from_day`'den önce
## gösterilmez, moral ile hava ondan sonraki sabahlara yayılır (`LATER_DAYS`). Hud'un çocuğudur, kayıt kimliği `hud`.

## Açılan göstergeler değişti (ya da `from_day` geldi).
signal changed

const MORALE := &"morale"
const WEATHER := &"weather"
const KEYS: Array[StringName] = [Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL, MORALE, WEATHER]
## Kaynağı anlamlı kılan binalar.
const BUILDINGS := {&"hospital": Const.RES_MEDICINE, &"medicine_depot": Const.RES_MEDICINE, &"generator": Const.RES_FUEL}
## Hepsi aynı sabah belirmesin: bu göstergeler `from_day`'den şu kadar gün sonra çıkabilir.
const LATER_DAYS := {WEATHER: 1, MORALE: 2}
const VEHICLE_FLAG := &"arac_onarildi"

## Göstergelerin ekrana çıkabildiği ilk gün. Öncesinde anlam kazanan gösterge o sabah belirir.
@export var from_day := 4

var _open := {}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: scan())
	EventBus.unit_role_changed.connect(func(_u: Node, _r: StringName) -> void: scan())
	EventBus.unit_infected.connect(func(_u: Node) -> void: unlock(Const.RES_MEDICINE))
	EventBus.building_completed.connect(func(_b: Node) -> void: scan())
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: scan())
	EventBus.morale_changed.connect(func(_v: float, _t: StringName) -> void: scan())
	EventBus.weather_changed.connect(func(_k: StringName) -> void: scan())
	EventBus.weather_forecast_changed.connect(func(_k: StringName) -> void: scan())
	EventBus.load_completed.connect(func(_ok: bool) -> void: scan())
	EventBus.day_started.connect(func(_d: int) -> void: changed.emit())
	scan()

## Gösterge şimdi ekranda durmalı mı.
func is_shown(key: StringName) -> bool:
	return is_open(key) and DayNightManager.day >= from_day + int(LATER_DAYS.get(key, 0))

## Gösterge bu kayıtta anlam kazandı mı.
func is_open(key: StringName) -> bool:
	return _open.has(key)

func unlock(key: StringName) -> void:
	if _open.has(key):
		return
	_open[key] = true
	changed.emit()

## Şu anki duruma bakıp anlam kazanmış göstergeleri açar.
func scan() -> void:
	if not is_inside_tree():
		return
	if Settlement.morale_tier() != Settlement.TIER_NORMAL:
		unlock(MORALE)
	if Weather.current != Weather.CLEAR or Weather.forecast != Weather.CLEAR:
		unlock(WEATHER)
	if StoryState.has_flag(VEHICLE_FLAG):
		unlock(Const.RES_FUEL)
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		var data: BuildingData = (b as Building).data if b is Building else null
		if data != null and BUILDINGS.has(data.id):
			unlock(BUILDINGS[data.id])
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	var counts: Dictionary = um.get_counts() if um != null and um.has_method("get_counts") else {}
	if int(counts.get(Const.ROLE_SOLDIER, 0)) > 0:
		unlock(Const.RES_AMMO)
	if int(counts.get(Const.ROLE_DOCTOR, 0)) > 0:  # yarayı da ilaçla iyileştirir
		unlock(Const.RES_MEDICINE)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "hud"

func get_save_data() -> Dictionary:
	return {"open": _open.keys().map(func(k: StringName) -> String: return String(k))}

func load_save_data(data: Dictionary) -> void:
	_open.clear()
	for k: Variant in data.get("open", []):
		if KEYS.has(StringName(str(k))):
			_open[StringName(str(k))] = true
	changed.emit()

## 1.2.0 ve öncesinin kaydında bu bilgi yok: o oyunda bütün göstergeler zaten görünüyordu.
func on_missing_from_save() -> void:
	for k in KEYS:
		unlock(k)
