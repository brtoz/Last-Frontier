extends Node
## Teknoloji etki kaydı (autoload, Aşama 6). Araştırma sistemi (N) tamamlanan araştırmaların
## etkilerini buraya yazar; diğer sistemler kendi denge değerlerini çarpanla okur:
##   var hp := base_hp * TechManager.modifier(&"wall_health")
## Bilinmeyen anahtar 1.0 döner (etki yok). Kayıt N'nin araştırma düğümündedir: yüklenince etkileri
## `clear()` + `add()` ile yeniden kurar. Anahtar listesi: `docs/MIMARI.md` → Teknoloji sözleşmesi.

var _mods: Dictionary = {}
## Ek çarpan kaynakları (Aşama 9): Settlement (moral), Weather (hava), Equipment (ekipman).
## Her kaynak `source_modifier(key) -> float` sağlar; `modifier()` hepsini araştırma çarpanıyla çarpar.
## Kaynaklar kendi durumlarını kaydeder; `clear()` yalnızca araştırma çarpanlarını siler.
var _sources: Array[Object] = []

func reset() -> void:
	clear()

func clear() -> void:
	var keys := _mods.keys()
	_mods.clear()
	for k in keys:
		EventBus.tech_modifier_changed.emit(k, modifier(k))

## Anahtarın toplam çarpanı (araştırma × moral × hava × ekipman; varsayılan 1.0).
func modifier(key: StringName) -> float:
	var m := research_modifier(key)
	for src in _sources:
		if is_instance_valid(src):
			m *= float(src.call(&"source_modifier", key))
	return m

## Yalnızca araştırmadan gelen çarpan.
func research_modifier(key: StringName) -> float:
	return float(_mods.get(key, 1.0))

## Çarpan kaynağı kaydeder (`source_modifier(key) -> float` olmalı).
func register_source(src: Object) -> void:
	# Sahne yeniden yüklenince silinen kaynaklar (sahnedeki yöneticiler) listede birikmesin.
	var alive: Array[Object] = []
	for s in _sources:
		if is_instance_valid(s):
			alive.append(s)
	_sources = alive
	if src != null and not _sources.has(src) and src.has_method(&"source_modifier"):
		_sources.append(src)

## Bir kaynak çarpanını değiştirdiğinde çağırır; okuyanlar `tech_modifier_changed` ile güncellenir.
func notify_changed(keys: Array) -> void:
	for k in keys:
		EventBus.tech_modifier_changed.emit(StringName(k), modifier(StringName(k)))

## Çarpanı çarparak ekler (iki araştırma +%20 ve +%10 → 1.2 × 1.1).
func add(key: StringName, multiplier: float) -> void:
	_mods[key] = research_modifier(key) * multiplier
	EventBus.tech_modifier_changed.emit(key, modifier(key))

## Çarpanı doğrudan koyar.
func set_modifier(key: StringName, value: float) -> void:
	_mods[key] = value
	EventBus.tech_modifier_changed.emit(key, value)

func all() -> Dictionary:
	return _mods.duplicate()
