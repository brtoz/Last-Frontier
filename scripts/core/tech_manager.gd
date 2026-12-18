extends Node
## Teknoloji etki kaydı (autoload, Aşama 6). Araştırma sistemi (N) tamamlanan araştırmaların
## etkilerini buraya yazar; diğer sistemler kendi denge değerlerini çarpanla okur:
##   var hp := base_hp * TechManager.modifier(&"wall_health")
## Bilinmeyen anahtar 1.0 döner (etki yok). Kayıt N'nin araştırma düğümündedir: yüklenince etkileri
## `clear()` + `add()` ile yeniden kurar. Anahtar listesi: `docs/MIMARI.md` → Teknoloji sözleşmesi.

var _mods: Dictionary = {}

func reset() -> void:
	clear()

func clear() -> void:
	var keys := _mods.keys()
	_mods.clear()
	for k in keys:
		EventBus.tech_modifier_changed.emit(k, 1.0)

## Anahtarın çarpanı (varsayılan 1.0).
func modifier(key: StringName) -> float:
	return float(_mods.get(key, 1.0))

## Çarpanı çarparak ekler (iki araştırma +%20 ve +%10 → 1.2 × 1.1).
func add(key: StringName, multiplier: float) -> void:
	_mods[key] = modifier(key) * multiplier
	EventBus.tech_modifier_changed.emit(key, modifier(key))

## Çarpanı doğrudan koyar.
func set_modifier(key: StringName, value: float) -> void:
	_mods[key] = value
	EventBus.tech_modifier_changed.emit(key, value)

func all() -> Dictionary:
	return _mods.duplicate()
