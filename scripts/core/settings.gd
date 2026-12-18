extends Node
## Oyuncu ayarları (Aşama 7). `user://settings.cfg` dosyasında tutulur, kayıttan bağımsızdır.
## Ses düzeyleri AudioServer kanallarına uygulanır; kalite ve FPS sınırı okuyan sistemlere
## `EventBus.settings_changed` ile duyurulur.

const PATH := "user://settings.cfg"
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"Ambience", &"UI"]
enum Quality { LOW, MEDIUM, HIGH }

## Kanal → 0..1 ses düzeyi.
var volumes := {&"Master": 1.0, &"Music": 0.7, &"SFX": 0.9, &"Ambience": 0.7, &"UI": 0.8}
var quality: Quality = Quality.HIGH
## 30 veya 60.
var fps_limit := 60

func _ready() -> void:
	load_settings()
	apply()

func set_volume(bus: StringName, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_bus(bus)
	_changed()

func get_volume(bus: StringName) -> float:
	return float(volumes.get(bus, 1.0))

func set_quality(q: int) -> void:
	quality = clampi(q, Quality.LOW, Quality.HIGH) as Quality
	_changed()

func set_fps_limit(fps: int) -> void:
	fps_limit = 30 if fps <= 30 else 60
	Engine.max_fps = fps_limit
	_changed()

func apply() -> void:
	for b in BUSES:
		_apply_bus(b)
	Engine.max_fps = fps_limit

func _apply_bus(bus: StringName) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var v := get_volume(bus)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))

func _changed() -> void:
	save_settings()
	EventBus.settings_changed.emit()

func save_settings() -> void:
	var cf := ConfigFile.new()
	for b in BUSES:
		cf.set_value("audio", String(b), get_volume(b))
	cf.set_value("video", "quality", int(quality))
	cf.set_value("video", "fps_limit", fps_limit)
	cf.save(PATH)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for b in BUSES:
		volumes[b] = clampf(float(cf.get_value("audio", String(b), get_volume(b))), 0.0, 1.0)
	quality = clampi(int(cf.get_value("video", "quality", int(quality))), 0, 2) as Quality
	fps_limit = 30 if int(cf.get_value("video", "fps_limit", fps_limit)) <= 30 else 60
