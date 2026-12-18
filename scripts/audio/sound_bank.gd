class_name SoundBank
extends Resource
## Ses tablosu (Aşama 7): kimlik → SoundEntry. Veri: data/audio/sound_bank.tres.
## music: durum (day, night, story, final, menu) → kimlik; ambience: bölge id → kimlik.
@export var entries: Dictionary = {}
@export var music: Dictionary = {}
@export var ambience: Dictionary = {}

func get_entry(id: StringName) -> SoundEntry:
	return entries.get(id) as SoundEntry

func has_sound(id: StringName) -> bool:
	var e := get_entry(id)
	return e != null and not e.streams.is_empty()
