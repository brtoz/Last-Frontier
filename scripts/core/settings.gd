extends Node
## Oyuncu ayarları (Aşama 7). `user://settings.cfg` dosyasında tutulur, kayıttan bağımsızdır.
## Ses düzeyleri AudioServer kanallarına uygulanır; kalite ve FPS sınırı okuyan sistemlere
## `EventBus.settings_changed` ile duyurulur.

const PATH := "user://settings.cfg"
## X1: eski ipucu dosyası (W'nin HintStore'u). Varsa açılışta bir kez `hints` bölümüne taşınır ve silinir.
const LEGACY_HINTS_PATH := "user://hints.cfg"
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"Ambience", &"UI"]
enum Quality { LOW, MEDIUM, HIGH }

## Kanal → 0..1 ses düzeyi.
var volumes := {&"Master": 1.0, &"Music": 0.7, &"SFX": 0.9, &"Ambience": 0.7, &"UI": 0.8}
var quality: Quality = Quality.HIGH
## 30 veya 60.
var fps_limit := 60
## X1: görülen ilk oyun ipuçları (kimlik → true). `[hints]` bölümünde saklanır.
var hints_seen: Dictionary = {}
## Aşama 8: arayüz dili ("tr" kaynak dil, "en"). Boşsa ilk açılışta cihaz dilinden seçilir.
var language := ""
## Yüklenen çeviri dosyaları (Y1 `en_ui.po`, Y2 `en_content.po`); yoksa atlanır.
const TRANSLATION_FILES: Array[String] = ["res://locale/en_ui.po", "res://locale/en_content.po"]
const LANGUAGES: Array[String] = ["tr", "en"]
## Testlerde ayrı dosya kullanmak için değiştirilebilir.
var path := PATH
var _translations_loaded := false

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

# --- İpuçları (X1, KARARLAR 44) ---
func is_hint_seen(id: StringName) -> bool:
	return bool(hints_seen.get(String(id), false))

func mark_hint_seen(id: StringName) -> void:
	if is_hint_seen(id):
		return
	hints_seen[String(id)] = true
	save_settings()

func reset_hints() -> void:
	hints_seen.clear()
	save_settings()

## Eski `hints.cfg` dosyasındaki görülenleri ayarlara ekler, kaydeder ve eski dosyayı siler.
## Dönüş: taşınan kayıt sayısı (dosya yoksa 0).
func migrate_legacy_hints(legacy_path := LEGACY_HINTS_PATH) -> int:
	if not FileAccess.file_exists(legacy_path):
		return 0
	var cf := ConfigFile.new()
	var n := 0
	if cf.load(legacy_path) == OK and cf.has_section("seen"):
		for key in cf.get_section_keys("seen"):
			if bool(cf.get_value("seen", key, false)):
				hints_seen[key] = true
				n += 1
	save_settings()
	DirAccess.remove_absolute(legacy_path)
	return n

# --- Dil (Aşama 8, KARARLAR 49) ---
## Cihaz dili Türkçe ise "tr", değilse "en".
static func default_language() -> String:
	return "tr" if OS.get_locale_language() == "tr" else "en"

func set_language(lang: String) -> void:
	language = lang if lang in LANGUAGES else "en"
	_apply_language()
	_changed()

func _load_translations() -> void:
	if _translations_loaded:
		return
	_translations_loaded = true
	for f in TRANSLATION_FILES:
		if ResourceLoader.exists(f):
			var t := load(f) as Translation
			if t != null:
				TranslationServer.add_translation(t)

func _apply_language() -> void:
	_load_translations()
	if language == "":
		language = default_language()
	TranslationServer.set_locale(language)

func apply() -> void:
	_apply_language()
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
	if language != "":
		cf.set_value("general", "language", language)
	# Okunamayan/başka sistemin yazdığı bölümleri korumak için önce mevcut dosyayı oku.
	var old := ConfigFile.new()
	if old.load(path) == OK:
		for sec in old.get_sections():
			if sec in ["audio", "video", "hints", "general"]:
				continue
			for key in old.get_section_keys(sec):
				cf.set_value(sec, key, old.get_value(sec, key))
	for key in hints_seen:
		cf.set_value("hints", key, true)
	cf.save(path)

func load_settings() -> void:
	_load_from_file()
	migrate_legacy_hints()

func _load_from_file() -> void:
	var cf := ConfigFile.new()
	hints_seen.clear()
	if cf.load(path) != OK:
		return
	if cf.has_section("hints"):
		for key in cf.get_section_keys("hints"):
			if bool(cf.get_value("hints", key, false)):
				hints_seen[key] = true
	for b in BUSES:
		volumes[b] = clampf(float(cf.get_value("audio", String(b), get_volume(b))), 0.0, 1.0)
	quality = clampi(int(cf.get_value("video", "quality", int(quality))), 0, 2) as Quality
	fps_limit = 30 if int(cf.get_value("video", "fps_limit", fps_limit)) <= 30 else 60
	var lang := String(cf.get_value("general", "language", language))
	language = lang if lang in LANGUAGES else ""
