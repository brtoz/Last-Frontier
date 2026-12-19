class_name CutsceneLibrary
extends Resource
## Ara sahne ve ses kaydı listesi (B2). Veri: `data/story/cutscenes/library.tres`.
## Sıra tekrar izleme listesinin sırasıdır. Dışa aktarılan oyunda klasör listesi güvenilmez (`.remap`),
## bu yüzden dosyalar burada açıkça sayılır.
## - Hangi sahnenin bu kayıtta gösterildiği: StoryState bayrağı `ara_sahne_<id>` (kayda girer).
## - Tekrar izlenebilenler (bir kez görülenler): `Settings.path` dosyasında `[cutscenes]` bölümü
##   (kayıttan bağımsız; yeni oyunda da açık kalır). `Settings` bilinmeyen bölümleri korur.
## - Bulunan ses kayıtları: StoryState bayrağı `kayit_<id>`.

const PATH := "res://data/story/cutscenes/library.tres"
const SETTINGS_SECTION := "cutscenes"

## Tekrar izleme listesinin başlığı (ana menü düğmesi de bu metni kullanır).
@export var title := ""
## Liste boşken gösterilen metin.
@export var description := ""
@export var cutscenes: Array[CutsceneData] = []
@export var recordings: Array[RecordingData] = []

static var _cached: CutsceneLibrary

static func get_default() -> CutsceneLibrary:
	if _cached == null and ResourceLoader.exists(PATH):
		_cached = load(PATH) as CutsceneLibrary
	return _cached

func get_cutscene(id: StringName) -> CutsceneData:
	for c in cutscenes:
		if c != null and c.id == id:
			return c
	return null

func get_recording(id: StringName) -> RecordingData:
	for r in recordings:
		if r != null and r.id == id:
			return r
	return null

# --- Tekrar izleme kilidi (Settings dosyası) ---
static func is_unlocked(id: StringName) -> bool:
	var cf := ConfigFile.new()
	if cf.load(Settings.path) != OK:
		return false
	return bool(cf.get_value(SETTINGS_SECTION, String(id), false))

static func unlock(id: StringName) -> void:
	if is_unlocked(id):
		return
	var cf := ConfigFile.new()
	cf.load(Settings.path)  # yoksa boş başlar; Settings'in bölümleri korunur
	cf.set_value(SETTINGS_SECTION, String(id), true)
	cf.save(Settings.path)

## Tekrar izlenebilen sahneler, liste sırasıyla.
func unlocked() -> Array[CutsceneData]:
	var out: Array[CutsceneData] = []
	for c in cutscenes:
		if c != null and is_unlocked(c.id):
			out.append(c)
	return out

# --- Ses kayıtları ---
## Bu kayıtta bulunan ses kayıtları, liste sırasıyla.
func found_recordings() -> Array[RecordingData]:
	var out: Array[RecordingData] = []
	for r in recordings:
		if r != null and StoryState.has_flag(r.found_flag()):
			out.append(r)
	return out
