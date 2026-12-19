class_name RecordingPickup
extends Interactable
## Haritadaki teyp (B2). Bölge sahnelerinde yalnız `StoryMarkers/<işaret>` altına konur.
## Alınınca kayıt bulunur (`StoryState` bayrağı `kayit_<id>`, kayda girer), altyazıyla çalar ve
## Görev ekranı → Belgeler'de dinlenebilir. Bulunan teyp gizlenir; durumunu bayraktan okur.

@export var recording: RecordingData

var found := false

func _ready() -> void:
	super._ready()
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: _sync())
	EventBus.load_completed.connect(func(_ok: bool) -> void: _sync())
	_sync.call_deferred()

func get_prompt() -> String:
	if recording and recording.title != "":
		return "%s: %s" % [tr(prompt), tr(recording.title)]
	return tr(prompt)

func can_interact(_actor: Node) -> bool:
	return not found and recording != null

func _on_interact(_actor: Node) -> void:
	CutsceneDirector.find_recording(self, recording)
	_sync()

func _sync() -> void:
	_set_found(recording != null and StoryState.has_flag(recording.found_flag()))

func _set_found(value: bool) -> void:
	found = value
	visible = not value
	set_deferred("monitorable", not value)
