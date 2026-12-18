class_name HintStore
extends RefCounted
## W. Menü: ilk oyun ipuçlarının "görüldü" kaydı. Oyun kaydından bağımsız, `user://hints.cfg` içinde tutulur
## (ipuçları oyuncu başına bir kez gösterilir; Ayarlar'dan sıfırlanabilir).

const PATH := "user://hints.cfg"
## Testlerde ayrı dosya kullanmak için değiştirilebilir.
static var path := PATH

static func is_seen(id: StringName) -> bool:
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return false
	return bool(cf.get_value("seen", String(id), false))

static func mark_seen(id: StringName) -> void:
	var cf := ConfigFile.new()
	cf.load(path)
	cf.set_value("seen", String(id), true)
	cf.save(path)

static func reset() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
