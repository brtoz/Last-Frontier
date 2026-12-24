class_name MoraleEvents
extends Node
## Moral olaylarını `Settlement.add_morale(delta, reason)`'a bağlayan tek düğüm (A1, KARARLAR 56).
## Sahne: scenes/systems/unit_manager.tscn → `UnitManager/MoraleEvents`.
##
## Olaylar (miktarlar `data/units/morale_events.tres`):
##   birlik ölümü (`unit_died`), kampa kaçış (`unit_fled`), aç kalınan gün (`food_distributed`, hungry > 0), kayıpsız gece
##   (gün doğumunda, o gece ölen ya da kaçan yoksa), kurtarma (`survivor_rescued`; geri çağrılan sayılmaz), görev (`quest_completed`),
##   yağmurlu gün (`weather_changed` ile `rain`). Düşüren olaylar `loss_from_day`'den önce sayılmaz.
## Gün başına bir kez sayılan olaylar (aç gün, yağmur, kayıpsız gece) gün numarasıyla korunur; kayıt
## yüklenirken yayılan sinyaller sayılmaz. Kayıt kimliği `morale_events` (gece durumu ve son sayılan günler).

const CONFIG_PATH := "res://data/units/morale_events.tres"
const RAIN := &"rain"

@export var config: MoraleEventsConfig

## Şu an sayılan bir gece var mı (night_started görüldü, henüz gün doğmadı).
var night_active := false
## Bu gece ölen ya da kampa kaçan birlik sayısı.
var night_deaths := 0
## Son sayılan günler (aynı gün iki kez sayılmasın).
var last_hungry_day := 0
var last_rain_day := 0
var last_night_day := 0

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	if config == null and ResourceLoader.exists(CONFIG_PATH):
		config = load(CONFIG_PATH) as MoraleEventsConfig
	if config == null:
		config = MoraleEventsConfig.new()
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.unit_fled.connect(_on_unit_fled)
	EventBus.food_distributed.connect(_on_food_distributed)
	EventBus.night_started.connect(_on_night_started)
	EventBus.day_started.connect(_on_day_started)
	EventBus.survivor_rescued.connect(_on_survivor_rescued)
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.weather_changed.connect(_on_weather_changed)

func _loading() -> bool:
	return SaveManager.is_loading()

func _add(delta: float, reason: String) -> void:
	if delta < 0.0 and DayNightManager.day < config.loss_from_day:
		return
	if delta != 0.0:
		Settlement.add_morale(delta, reason)

func _on_unit_died(_unit: Node) -> void:
	if _loading():
		return
	if night_active:
		night_deaths += 1
	_add(config.unit_died, config.reason_unit_died)

func _on_unit_fled(_unit: Node) -> void:
	if _loading():
		return
	if night_active:
		night_deaths += 1
	_add(config.unit_fled, config.reason_unit_fled)

func _on_food_distributed(_fed: int, hungry: int) -> void:
	if hungry <= 0 or _loading() or DayNightManager.day <= last_hungry_day:
		return
	last_hungry_day = DayNightManager.day
	_add(config.hungry_day, config.reason_hungry_day)

func _on_night_started(_day: int) -> void:
	if _loading():
		return
	night_active = true
	night_deaths = 0

## Gece sonu: o gece ölen ya da kaçan yoksa kayıpsız gece.
func _on_day_started(day: int) -> void:
	if _loading() or not night_active:
		return
	night_active = false
	if day <= last_night_day:
		return
	last_night_day = day
	if night_deaths == 0:
		_add(config.lossless_night, config.reason_lossless_night)
	night_deaths = 0

func _on_survivor_rescued(unit: Node) -> void:
	if not _loading() and not (unit is Unit and (unit as Unit).returned):
		_add(config.survivor_rescued, config.reason_survivor_rescued)

func _on_quest_completed(_quest_id: StringName) -> void:
	if not _loading():
		_add(config.quest_completed, config.reason_quest_completed)

func _on_weather_changed(kind: StringName) -> void:
	if kind != RAIN or _loading() or DayNightManager.day <= last_rain_day:
		return
	last_rain_day = DayNightManager.day
	_add(config.rainy_day, config.reason_rainy_day)

## Testler ve yeni oyun için.
func reset() -> void:
	night_active = false
	night_deaths = 0
	last_hungry_day = 0
	last_rain_day = 0
	last_night_day = 0

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "morale_events"

func get_save_data() -> Dictionary:
	return {
		"night_active": night_active,
		"night_deaths": night_deaths,
		"last_hungry_day": last_hungry_day,
		"last_rain_day": last_rain_day,
		"last_night_day": last_night_day,
	}

## Eski kayıtta bu kimlik yoksa çağrılmaz; alanlar eksikse varsayılan değer kullanılır.
func load_save_data(data: Dictionary) -> void:
	night_active = bool(data.get("night_active", DayNightManager.is_night()))
	night_deaths = int(data.get("night_deaths", 0))
	last_hungry_day = int(data.get("last_hungry_day", 0))
	last_rain_day = int(data.get("last_rain_day", 0))
	last_night_day = int(data.get("last_night_day", 0))
