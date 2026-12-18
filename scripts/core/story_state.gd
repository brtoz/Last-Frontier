extends Node
## Hikâye durumu (autoload, Aşama 6). Bayraklar, mevcut ana bölüm ve oyuncu kararları.
## Görev sistemi (M), bölgeler (P) ve hikâye içeriği (Q) bunu okur/yazar; kayda girer ("story").
## Bayrak adları serbest metindir; kullanılan bayraklar `docs/MIMARI.md` → Hikâye sözleşmesinde listelenir.

## Ana hikâye bölümü (docs/HIKAYE.md, 1-10). 0: başlamadı.
var chapter := 0
var _flags: Dictionary = {}
var _choices: Dictionary = {}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)

func reset() -> void:
	chapter = 0
	_flags.clear()
	_choices.clear()

# --- Bayraklar ---
func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)

## Bayrağı koyar; ilk kez konduğunda `story_flag_set` yayılır.
func set_flag(flag: StringName) -> void:
	if flag == &"" or _flags.has(flag):
		return
	_flags[flag] = true
	EventBus.story_flag_set.emit(flag)

func clear_flag(flag: StringName) -> void:
	_flags.erase(flag)

## Listedeki bayrakların hepsi var mı (boş liste: true).
func has_all(flags: Array) -> bool:
	for f in flags:
		if not _flags.has(StringName(f)):
			return false
	return true

func flags() -> Array[StringName]:
	var out: Array[StringName] = []
	for f in _flags:
		out.append(f)
	return out

# --- Bölüm ---
func set_chapter(value: int) -> void:
	if value == chapter:
		return
	chapter = value
	EventBus.story_chapter_changed.emit(chapter)

# --- Kararlar ---
## Karar kaydı (ör. &"choice_1" → &"help", &"choice_2" → &"broadcast"). Değiştirilebilir.
func set_choice(key: StringName, value: StringName) -> void:
	_choices[key] = value
	EventBus.story_choice_made.emit(key, value)

func get_choice(key: StringName) -> StringName:
	return StringName(_choices.get(key, &""))

func has_choice(key: StringName) -> bool:
	return _choices.has(key)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "story"

func get_save_data() -> Dictionary:
	var choices := {}
	for k in _choices:
		choices[String(k)] = String(_choices[k])
	var fl: Array[String] = []
	for f in _flags:
		fl.append(String(f))
	return {"chapter": chapter, "flags": fl, "choices": choices}

func load_save_data(data: Dictionary) -> void:
	reset()
	chapter = int(data.get("chapter", 0))
	for f in data.get("flags", []):
		_flags[StringName(String(f))] = true
	var c: Variant = data.get("choices", {})
	if c is Dictionary:
		for k in c:
			_choices[StringName(String(k))] = StringName(String(c[k]))
