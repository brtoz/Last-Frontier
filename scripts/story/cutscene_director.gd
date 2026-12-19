class_name CutsceneDirector
extends Node
## Ara sahne ve ses kaydı tetikleri (B2). Sahne: scenes/story/cutscene_director.tscn,
## test_map → Systems/CutsceneDirector. Grup `cutscene_director`.
## - Ara sahneler (`CutsceneLibrary.cutscenes`): bölüm (yeni oyunda 0 → 1), StoryState bayrağı ya da final.
##   Her sahne bir kayıtta bir kez gösterilir (`ara_sahne_<id>` bayrağı); ilk gösterimde tekrar izleme
##   listesine açılır (Settings dosyası, `CutsceneLibrary.unlock`).
## - Final sahneleri `story_ending_reached` ile, açık diyalog bitince oynar; final ekranı (EndingScreen)
##   ara sahne bitene kadar bekler.
## - Ses kayıtları: `found_on_flag` bayrağı gelince bulunur ve çalar; haritadaki teyp `find_recording` çağırır.
## Ekransız (headless) çalışmada sahneler kendiliğinden oynamaz (testler/ç sim oyunu durdurmasın);
## `autoplay_headless = true` bunu açar.

const GROUP := &"cutscene_director"

static var autoplay_headless := false

@export var library: CutsceneLibrary

var player: CutscenePlayer
var recordings: RecordingPlayer
## Sırada bekleyen sahneler (biri oynarken gelen tetikler).
var _queue: Array[CutsceneData] = []

func _enter_tree() -> void:
	# Final ekranından (EndingScreen, _ready'de bağlanır) önce bağlan: sahne önce başlasın ki ekran beklesin.
	_connect(EventBus.story_ending_reached, _on_ending)
	_connect(EventBus.story_chapter_changed, _on_chapter_changed)
	_connect(EventBus.story_flag_set, _on_flag_set)

func _exit_tree() -> void:
	for pair in [[EventBus.story_ending_reached, _on_ending], [EventBus.story_chapter_changed, _on_chapter_changed],
			[EventBus.story_flag_set, _on_flag_set]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])

func _connect(sig: Signal, c: Callable) -> void:
	if not sig.is_connected(c):
		sig.connect(c)

func _ready() -> void:
	add_to_group(GROUP)
	if library == null:
		library = CutsceneLibrary.get_default()
	_ensure_players()

func _ensure_players() -> void:
	if player == null:
		player = (load("res://scenes/story/cutscene_player.tscn") as PackedScene).instantiate() as CutscenePlayer
		add_child(player)
		player.finished.connect(_on_cutscene_finished)
	if recordings == null:
		recordings = RecordingPlayer.ensure(get_tree(), self) if is_inside_tree() else null

static func find(tree: SceneTree) -> CutsceneDirector:
	return tree.get_first_node_in_group(GROUP) as CutsceneDirector

static func can_autoplay() -> bool:
	return autoplay_headless or DisplayServer.get_name() != "headless"

# --- Ara sahneler ---
## Bu kayıtta gösterildi mi.
static func was_shown(d: CutsceneData) -> bool:
	return d != null and StoryState.has_flag(d.seen_flag())

## Sahneyi bir kez gösterir (gösterildiyse ya da ekransızsa false). Biri oynarken sıraya girer.
func trigger(d: CutsceneData) -> bool:
	if d == null or was_shown(d) or not can_autoplay() or _queue.has(d):
		return false
	_ensure_players()
	# Bayrak hemen konur: kayıt sahne ortasında alınsa da sahne tekrar oynamaz.
	StoryState.set_flag(d.seen_flag())
	CutsceneLibrary.unlock(d.id)
	if player.is_playing():
		_queue.append(d)
		return true
	return player.play(d)

func is_playing() -> bool:
	return player != null and player.is_playing()

func _on_cutscene_finished(_id: StringName) -> void:
	if not _queue.is_empty():
		player.play(_queue.pop_front())

func _on_chapter_changed(chapter: int) -> void:
	if library == null or SaveManager.is_loading():
		return
	for d in library.cutscenes:
		if d != null and d.trigger_chapter > 0 and d.trigger_chapter == chapter:
			trigger(d)

func _on_flag_set(flag: StringName) -> void:
	if library == null:
		return
	for d in library.cutscenes:
		if d != null and d.trigger_flag != &"" and d.trigger_flag == flag:
			trigger(d)
	for r in library.recordings:
		if r != null and r.found_on_flag != &"" and r.found_on_flag == flag:
			find_recording(self, r)

func _on_ending(ending_id: StringName, _title: String, _epilogue: String) -> void:
	if library == null:
		return
	for d in library.cutscenes:
		if d != null and d.trigger_ending == ending_id:
			var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
			if box != null and box.is_busy():
				# Önce açık diyalog (ör. teslim konuşması) bitsin; final ekranı da bunu bekler.
				box.idle.connect(trigger.bind(d), CONNECT_ONE_SHOT)
			else:
				trigger(d)

# --- Ses kayıtları ---
## Kaydı bulunmuş sayar (bayrak `kayit_<id>`) ve altyazıyla çalar. İlk bulunuşta true.
static func find_recording(from: Node, rec: RecordingData) -> bool:
	if rec == null or StoryState.has_flag(rec.found_flag()):
		return false
	StoryState.set_flag(rec.found_flag())
	if from != null and from.is_inside_tree():
		RecordingPlayer.ensure(from.get_tree()).play(rec)
	return true

## Bulunan kaydı (arşivden) yeniden çalar.
static func play_recording(tree: SceneTree, rec: RecordingData) -> void:
	if rec != null:
		RecordingPlayer.ensure(tree).play(rec)
