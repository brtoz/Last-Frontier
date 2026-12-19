extends Node
## Hava (autoload, Aşama 9, KARARLAR 58). Her gün doğumunda yarının havası zarla belirlenir;
## bugünün havası dünkü tahmindir (bir gün önceden uyarı). `TechManager` çarpan kaynağıdır.
## Görsel/ses (A4) ve HUD (B1) `weather_changed` / `weather_forecast_changed` dinler.
## Final ve Denek 0 gecesinde sis olmaz: hikâye tarafı `block_fog` ile engeller (A4 bağlar).
## Kayıt kimliği `weather`.

const CONFIG_PATH := "res://data/weather/weather.tres"
const CLEAR := &"clear"
const RAIN := &"rain"
const FOG := &"fog"

var config: WeatherConfig
var current: StringName = CLEAR
var forecast: StringName = CLEAR
## true: sis zarı atılmaz ve mevcut sis gece etkisini vermez (ör. final gecesi).
var block_fog := false
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	if ResourceLoader.exists(CONFIG_PATH):
		config = load(CONFIG_PATH) as WeatherConfig
	if config == null:
		config = WeatherConfig.new()
	_rng.randomize()
	EventBus.day_started.connect(_on_day_started)
	EventBus.night_started.connect(func(_d: int) -> void: _notify())
	TechManager.register_source(self)

func reset() -> void:
	current = CLEAR
	forecast = CLEAR
	block_fog = false

## Testler ve hikâye için: bugünün havasını doğrudan koyar.
func set_current(kind: StringName) -> void:
	current = kind
	EventBus.weather_changed.emit(current)
	_notify()

func set_forecast(kind: StringName) -> void:
	forecast = kind
	EventBus.weather_forecast_changed.emit(forecast)

func seed_rng(s: int) -> void:
	_rng.seed = s

## Verilen gün için zar atar.
func roll(for_day: int) -> StringName:
	if for_day < config.start_day:
		return CLEAR
	var r := _rng.randf()
	if r < config.rain_chance:
		return RAIN
	if not block_fog and r < config.rain_chance + config.fog_chance:
		return FOG
	return CLEAR

func _on_day_started(day: int) -> void:
	set_current(forecast if day >= config.start_day else CLEAR)
	set_forecast(roll(day + 1))

## TechManager çarpan kaynağı.
func source_modifier(key: StringName) -> float:
	if current == RAIN:
		return float(config.rain_modifiers.get(key, 1.0))
	if current == FOG and not block_fog and DayNightManager.is_night():
		return float(config.fog_night_modifiers.get(key, 1.0))
	return 1.0

func _notify() -> void:
	TechManager.notify_changed(config.rain_modifiers.keys() + config.fog_night_modifiers.keys())

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "weather"

func get_save_data() -> Dictionary:
	return {"current": String(current), "forecast": String(forecast)}

func load_save_data(data: Dictionary) -> void:
	current = StringName(String(data.get("current", "clear")))
	forecast = StringName(String(data.get("forecast", "clear")))
	EventBus.weather_changed.emit(current)
	EventBus.weather_forecast_changed.emit(forecast)
	_notify()
