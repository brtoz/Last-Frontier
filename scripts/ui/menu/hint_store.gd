class_name HintStore
extends RefCounted
## W. Menü: ilk oyun ipuçlarının "görüldü" kaydı. X1 (KARARLAR 44): kayıt artık `Settings`
## (`user://settings.cfg`, `[hints]` bölümü) üzerinden tutulur; eski `user://hints.cfg` açılışta bir kez
## taşınır (`Settings.migrate_legacy_hints`). Oyun kaydından bağımsızdır; Ayarlar'dan sıfırlanabilir.
## `path` varsayılandan farklıysa (testlerin yalıtımı) o dosya doğrudan kullanılır.

const PATH := "user://hints.cfg"
## Testlerde ayrı dosya kullanmak için değiştirilebilir (Settings'e dokunulmaz).
static var path := PATH

static func _isolated() -> bool:
	return path != PATH

static func is_seen(id: StringName) -> bool:
	if not _isolated():
		return Settings.is_hint_seen(id)
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return false
	return bool(cf.get_value("seen", String(id), false))

static func mark_seen(id: StringName) -> void:
	if not _isolated():
		Settings.mark_hint_seen(id)
		return
	var cf := ConfigFile.new()
	cf.load(path)
	cf.set_value("seen", String(id), true)
	cf.save(path)

static func reset() -> void:
	if not _isolated():
		Settings.reset_hints()
		return
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
