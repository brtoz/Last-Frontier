class_name StoryDirector
extends Node
## Hikâye yönetmeni (Q). Sahne: scenes/systems/story_director.tscn, test_map → Systems/StoryDirector.
## Grup `story_director`, kayıt kimliği `story_director`.
## Görev verisiyle (data/quests) anlatılamayan hikâye mantığı:
## - Dr. Leyla kurtarılınca `leyla_katildi`; Kemal/Leyla ölürse `kemal_oldu` / `leyla_oldu`.
## - Karar 1 (Selim): `help` → `karar1_yardim` (yardım görevi açılır); `force` → `karar1_zorla` +
##   `anahtar_kart` hemen + o gece Sanayi yönünden (sağ) ek saldırı.
## - Karar 2: `broadcast` → `karar2_yayin` + `final_gecesi`; `final_gecesi_tamam` gelince "Yeni Şafak".
##   `surrender` → `karar2_teslim` ve hemen "Kapalı Kapılar" (son savunma yok).
## - Bölüm geçişlerinde Ece'nin telsiz yayını (data/dialogues/telsiz_bolumN.tres, konuşan "Telsiz").
## - Yan görev / bölüm bayrakları: `dort_asker` (4 asker), `besinci_gece` (5. gece atlatıldı),
##   `kayipsiz_gece`, `brute_duvarsiz`, `duvar_onarildi` (yalnız ilgili yan görev etkinken).
## - Final: EventBus.story_ending_reached(ending_id, title, epilogue). Sonsöz: kurtarılan sayısı
##   (GameState.stats.rescued), Karar 1, Kemal ve Leyla'nın durumu (EpilogueData).

const GROUP := &"story_director"

const ENDING_NEW_DAWN := &"yeni_safak"
const ENDING_CLOSED_DOORS := &"kapali_kapilar"

const QUEST_CHOICE_1 := &"bolum7_buyuk_topluluk"
const QUEST_CHOICE_2 := &"bolum10_son_sinir"
const QUEST_NO_LOSS_NIGHT := &"yan_kayipsiz_gece"
const QUEST_BRUTE := &"yan_brute"
const QUEST_WALL_REPAIR := &"yan_duvar_onarimi"

const SPECIAL_CHARACTERS: Array[String] = ["kemal", "leyla"]
## Bildirimlerde yazılan adları (ölüm bildirimi rol yerine adı söyler).
const CHARACTER_NAMES := {&"kemal": "Usta Kemal", &"leyla": "Dr. Leyla"}  # i18n
const NOTES_SPEAKER := "Leyla'nın Notları"  # i18n
const FLAG_NOTES_INTRO := &"leyla_notlari_anildi"

@export var epilogue: EpilogueData
## Karar 2 = surrender: finalden önce istenen diyalog.
@export var surrender_dialogue: DialogueData
## Telsiz yayınlarının klasörü; dosya adı `broadcast_prefix` + bölüm + ".tres".
@export_dir var broadcast_dir := "res://data/dialogues"
@export var broadcast_prefix := "telsiz_bolum"
## Bölüm 3 hedefi: bu kadar asker olunca `dort_asker`.
@export var soldiers_needed := 4
## Bölüm 3 hedefi: bu gecenin sabahı gelince `besinci_gece` (büyük sürü gecesi).
@export var big_night := 5
## Karar 1 = force: o gece sağdan (Sanayi) gelen ek saldırı.
@export var force_attack: Dictionary = {"walker": 6, "runner": 4, "brute": 1}
## Ek saldırı 1 = sağ doğum noktası (Sanayi tarafı).
@export var force_attack_side := 1
## Ek saldırı, gece doğum penceresinin bu oranında başlar.
@export var force_attack_delay := 0.35

## Leyla'nın Notları (X2, KARARLAR 45): Leyla öldüyse (`leyla_oldu`) onun konuştuğu diyalogların bu
## klasördeki aynı adlı not sürümü kullanılır (konuşan `NOTES_SPEAKER`, metin "Notta: ..." diliyle).
@export_dir var notes_dir := "res://data/dialogues/notlar"
## İlk not diyaloğunda Ece'nin Leyla'nın ölümüne değinen satırı (bir kez; bayrak `leyla_notlari_anildi`).
@export_multiline var notes_intro := "Leyla artık aramızda değil. Ama notları bizimle; aradığımız cevaplar onlarda."  # i18n
@export var notes_intro_speaker := "Ece"

## Oynatılmış telsiz yayınlarının bölümleri.
var played_broadcasts: Array[int] = []
## Ulaşılan final (boş: henüz yok).
var ending_id: StringName = &""
var last_epilogue := ""

var _tracked: Dictionary = {}          # survivor_id -> Unit
## Ölen karakterler: birliğin düğüm kimliği → survivor_id (kayda girmez; yalnız ölüm anındaki bildirim için).
var _fallen: Dictionary = {}
var _night_running := false
var _night_building_lost := false
var _night_wall_lost := false
var _damaged_walls: Dictionary = {}     # instance_id -> true
var _poll := 0.0
## Karar 1 = force ek saldırısı sırada mı (WaveManager'da bekliyor ya da bu geceye eklendi).
var _force_queued := false
## Not sürümüne çevrilmiş diyaloglar: DialogueData → özgün satırlar (bitince geri konur).
var _swapped: Dictionary = {}

func _enter_tree() -> void:
	# QuestManager'dan önce bağlan: bölüm geçişinde telsiz yayını yeni bölümün ilk diyaloğundan önce gelsin
	# (QuestManager bağlantısını _ready'de yapar; _enter_tree kardeşlerin _ready'sinden önce çalışır).
	if not EventBus.story_chapter_changed.is_connected(_on_chapter_changed):
		EventBus.story_chapter_changed.connect(_on_chapter_changed)
	# Leyla'nın Notları: diyalog kutusundan (R/X1, _ready'de bağlanır) önce bağlan ki satırlar kutu
	# okumadan değişsin.
	if not EventBus.dialogue_requested.is_connected(_on_dialogue_requested):
		EventBus.dialogue_requested.connect(_on_dialogue_requested)
	if not EventBus.dialogue_finished.is_connected(_on_dialogue_finished):
		EventBus.dialogue_finished.connect(_on_dialogue_finished)

func _exit_tree() -> void:
	if EventBus.story_chapter_changed.is_connected(_on_chapter_changed):
		EventBus.story_chapter_changed.disconnect(_on_chapter_changed)
	if EventBus.dialogue_requested.is_connected(_on_dialogue_requested):
		EventBus.dialogue_requested.disconnect(_on_dialogue_requested)
	if EventBus.dialogue_finished.is_connected(_on_dialogue_finished):
		EventBus.dialogue_finished.disconnect(_on_dialogue_finished)
	restore_dialogues()

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	if epilogue == null:
		epilogue = load("res://data/story/epilogue.tres") as EpilogueData
	if surrender_dialogue == null and ResourceLoader.exists("res://data/dialogues/final_teslim.tres"):
		surrender_dialogue = load("res://data/dialogues/final_teslim.tres") as DialogueData
	EventBus.survivor_rescued.connect(_on_survivor_rescued)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.population_changed.connect(_on_population_changed)
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.story_flag_set.connect(_on_flag_set)
	EventBus.night_started.connect(_on_night_started)
	EventBus.day_started.connect(_on_day_started)
	EventBus.building_destroyed.connect(_on_building_destroyed)
	EventBus.zombie_died.connect(_on_zombie_died)
	EventBus.load_completed.connect(func(_ok: bool) -> void: _sync_state())
	_sync_state.call_deferred()

static func find(tree: SceneTree) -> StoryDirector:
	return tree.get_first_node_in_group(GROUP) as StoryDirector

func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.5
	if _quest_active(QUEST_WALL_REPAIR):
		_check_walls()

# --- Karakterler ---
## "alive" (kurtarıldı, yaşıyor), "dead" (kurtarıldı, öldü), "missing" (hiç kurtarılmadı).
func character_status(survivor_id: String) -> StringName:
	if StoryState.has_flag(StringName(survivor_id + "_oldu")):
		return &"dead"
	if _rescued_ids().has(survivor_id):
		return &"alive"
	return &"missing"

## Kurtarılmış bir hikâye karakteri mi (Kemal, Leyla): onlarda kademeli kayıp yoktur, gerçekten ölürler.
func is_character(unit: Node) -> bool:
	return _tracked.values().has(unit)

## Hikâye karakterinin adı (çevrilmiş); sıradan birlikte boş. Ölen karakter de adıyla anılır: ölüm bildirimi bu
## düğümden önce ya da sonra işlenebilir.
func character_name(unit: Node) -> String:
	if unit == null:
		return ""
	var id := StringName(String(_tracked.find_key(unit)) if _tracked.values().has(unit) else String(_fallen.get(unit.get_instance_id(), "")))
	return tr(CHARACTER_NAMES[id]) if CHARACTER_NAMES.has(id) else ""

func tracked_unit(survivor_id: String) -> Node:
	var u: Variant = _tracked.get(survivor_id)
	return u if u != null and is_instance_valid(u) else null

func _on_survivor_rescued(unit: Node) -> void:
	var ids := _rescued_ids()
	if ids.is_empty():
		return
	var id: String = ids.back()
	if SPECIAL_CHARACTERS.has(id) and not _tracked.has(id):
		_tracked[id] = unit
	if id == "leyla":
		StoryState.set_flag(&"leyla_katildi")

func _on_unit_died(unit: Node) -> void:
	for id in _tracked.keys():
		if _tracked[id] == unit:
			_tracked.erase(id)
			_fallen[unit.get_instance_id()] = id
			StoryState.set_flag(StringName(String(id) + "_oldu"))

func _on_population_changed(counts: Dictionary) -> void:
	if int(counts.get(Const.ROLE_SOLDIER, 0)) >= soldiers_needed:
		StoryState.set_flag(&"dort_asker")

## Açılışta ve kayıt yüklenince durumdan türeyen bayrakları tamamlar.
func _sync_state() -> void:
	update_fog_block()
	if _rescued_ids().has("leyla"):
		StoryState.set_flag(&"leyla_katildi")
	if DayNightManager.day > big_night:
		StoryState.set_flag(&"besinci_gece")
	var um := _unit_manager()
	if um != null and um.has_method("get_counts"):
		_on_population_changed(um.call("get_counts"))
	if is_inside_tree():
		_queue_force_attack()

# --- Kararlar ve final ---
func _on_quest_completed(quest_id: StringName) -> void:
	if quest_id == QUEST_CHOICE_1:
		apply_choice_1(StoryState.get_choice(&"choice_1"))
	elif quest_id == QUEST_CHOICE_2:
		apply_choice_2(StoryState.get_choice(&"choice_2"))

## Karar 1 sonucunu uygular (seçim yoksa "help").
func apply_choice_1(value: StringName) -> void:
	if value == &"force":
		StoryState.set_flag(&"karar1_zorla")
		StoryState.set_flag(&"anahtar_kart")
		StoryState.set_flag(&"sanayi_saldirisi")
		_queue_force_attack()
	else:
		if not StoryState.has_choice(&"choice_1"):
			StoryState.set_choice(&"choice_1", &"help")
		StoryState.set_flag(&"karar1_yardim")

## Karar 2 sonucunu uygular (seçim yoksa "broadcast").
func apply_choice_2(value: StringName) -> void:
	if value == &"surrender":
		StoryState.set_flag(&"karar2_teslim")
		if surrender_dialogue and ending_id == &"":
			EventBus.dialogue_requested.emit(surrender_dialogue)
		reach_ending(ENDING_CLOSED_DOORS)
	else:
		if not StoryState.has_choice(&"choice_2"):
			StoryState.set_choice(&"choice_2", &"broadcast")
		StoryState.set_flag(&"karar2_yayin")
		StoryState.set_flag(&"final_gecesi")

func _on_flag_set(flag: StringName) -> void:
	update_fog_block()
	if flag == &"final_gecesi_tamam" and StoryState.has_flag(&"karar2_yayin"):
		reach_ending(ENDING_NEW_DAWN)

## A4 (KARARLAR 58): final ve Denek 0 gecesinde sis olmaz. Bayrak konduğu anda (gece gelmeden)
## `Weather.block_fog` kurulur; bugünkü/yarınki sis açığa çevrilir. Gece temizlenince kalkar.
static func story_blocks_fog() -> bool:
	return (StoryState.has_flag(&"final_gecesi") and not StoryState.has_flag(&"final_gecesi_tamam")) \
		or (StoryState.has_flag(&"denek0_gecesi") and not StoryState.has_flag(&"denek0_olduruldu"))

func update_fog_block() -> void:
	Weather.block_fog = story_blocks_fog()
	if not Weather.block_fog:
		return
	if Weather.current == Weather.FOG:
		Weather.set_current(Weather.CLEAR)
	if Weather.forecast == Weather.FOG:
		Weather.set_forecast(Weather.CLEAR)

## Finali yayar (bir kez).
func reach_ending(id: StringName) -> void:
	if ending_id != &"" or StoryState.has_flag(&"final_ulasildi"):
		return
	ending_id = id
	last_epilogue = epilogue_text(id)
	StoryState.set_flag(&"final_ulasildi")
	EventBus.story_ending_reached.emit(id, ending_title(id), last_epilogue)

func ending_title(id: StringName) -> String:
	if epilogue == null:
		return String(id)
	return tr(epilogue.title_yeni_safak if id == ENDING_NEW_DAWN else epilogue.title_kapali_kapilar)

## Sonsöz metni: o anki duruma göre birleştirilir.
func epilogue_text(id: StringName) -> String:
	if epilogue == null:
		return ""
	var e := epilogue
	var new_dawn := id == ENDING_NEW_DAWN
	var parts: Array[String] = []
	parts.append(e.intro_yeni_safak if new_dawn else e.intro_kapali_kapilar)
	var rescued := int(GameState.stats.get("rescued", 0))
	var rescued_text := e.rescued_mid
	if rescued < e.rescued_few_below:
		rescued_text = e.rescued_few
	elif rescued >= e.rescued_many_from:
		rescued_text = e.rescued_many
	parts.append(tr(rescued_text).replace("%d", str(rescued)))
	var force := StoryState.get_choice(&"choice_1") == &"force"
	if force:
		parts.append(e.choice1_force_yeni_safak if new_dawn else e.choice1_force_kapali_kapilar)
	else:
		parts.append(e.choice1_help_yeni_safak if new_dawn else e.choice1_help_kapali_kapilar)
	match character_status("kemal"):
		&"alive": parts.append(e.kemal_alive)
		&"dead": parts.append(e.kemal_dead)
		_: parts.append(e.kemal_missing)
	match character_status("leyla"):
		&"alive": parts.append(e.leyla_alive_yeni_safak if new_dawn else e.leyla_alive_kapali_kapilar)
		&"dead": parts.append(e.leyla_dead)
		_: parts.append(e.leyla_missing)
	parts.append(e.outro_yeni_safak if new_dawn else e.outro_kapali_kapilar)
	var clean: Array[String] = []
	for p in parts:
		# Y1: her paragraf ekrana basılırken çevrilir (anahtar .tres'teki Türkçe metin).
		if p.strip_edges() != "":
			clean.append(tr(p.strip_edges()))
	return "\n\n".join(clean)

# --- Leyla'nın Notları (X2, KARARLAR 45) ---
## Diyaloğun not sürümü (yoksa null).
func notes_dialogue(dialogue_id: StringName) -> DialogueData:
	if dialogue_id == &"":
		return null
	var path := notes_dir.path_join("%s.tres" % dialogue_id)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as DialogueData

## Leyla öldüyse diyaloğun gösterilecek satırları: not sürümü (ilk seferde Ece'nin değinmesiyle);
## değilse ya da not sürümü yoksa `d`nin özgün satırları. Saf değil: ilk değinme bayrağını koyar.
func lines_for(d: DialogueData) -> Array[Dictionary]:
	var original: Array[Dictionary] = _swapped.get(d, d.lines)
	if not StoryState.has_flag(&"leyla_oldu"):
		return original
	var notes := notes_dialogue(d.id)
	if notes == null:
		return original
	var out: Array[Dictionary] = []
	var intro_done := StoryState.has_flag(FLAG_NOTES_INTRO)
	for l in notes.lines:
		if not intro_done and String(l.get("speaker", "")) == NOTES_SPEAKER:
			out.append({"speaker": notes_intro_speaker, "text": notes_intro})
			intro_done = true
			StoryState.set_flag(FLAG_NOTES_INTRO)
		out.append(l.duplicate())
	return out

func _on_dialogue_requested(res: Resource) -> void:
	var d := res as DialogueData
	if d == null:
		return
	var original: Array[Dictionary] = _swapped.get(d, d.lines)
	var lines := lines_for(d)
	if lines == original:
		if _swapped.has(d):
			d.lines = original
			_swapped.erase(d)
		return
	_swapped[d] = original
	d.lines = lines

func _on_dialogue_finished(dialogue_id: StringName, _choice: int) -> void:
	for d in _swapped.keys():
		if (d as DialogueData).id == dialogue_id:
			(d as DialogueData).lines = _swapped[d]
			_swapped.erase(d)

## Not sürümüne çevrilmiş diyalogların özgün satırlarını geri koyar (paylaşılan kaynaklar).
func restore_dialogues() -> void:
	for d in _swapped.keys():
		if is_instance_valid(d):
			(d as DialogueData).lines = _swapped[d]
	_swapped.clear()

# --- Telsiz yayınları ---
func _on_chapter_changed(chapter: int) -> void:
	play_broadcast(chapter)

## Bölümün telsiz yayınını bir kez ister. Oynatıldıysa ya da yoksa false.
func play_broadcast(chapter: int) -> bool:
	if played_broadcasts.has(chapter):
		return false
	var d := broadcast(chapter)
	if d == null:
		return false
	played_broadcasts.append(chapter)
	EventBus.dialogue_requested.emit(d)
	return true

func broadcast(chapter: int) -> DialogueData:
	var path := broadcast_dir.path_join("%s%d.tres" % [broadcast_prefix, chapter])
	if not ResourceLoader.exists(path):
		return null
	return load(path) as DialogueData

# --- Gece olayları ---
func _on_night_started(_day: int) -> void:
	_night_running = true
	_night_building_lost = false
	_night_wall_lost = false
	if StoryState.has_flag(&"sanayi_saldirisi") and not StoryState.has_flag(&"sanayi_saldirisi_yapildi"):
		# Gündüz sıraya alındıysa WaveManager bu gecenin planına zaten kattı (wave_started sayısında).
		# Alınmadıysa (WaveManager sonradan geldi) kare sonunda bu gecenin dalgasına eklenir.
		_apply_force_attack.call_deferred()

func _apply_force_attack() -> void:
	if StoryState.has_flag(&"sanayi_saldirisi_yapildi"):
		return
	if _add_force_attack():
		StoryState.set_flag(&"sanayi_saldirisi_yapildi")

## Karar 1 = force ek saldırısı: `WaveManager.add_extra` (X2, resmî API). Gece başlamadan çağrılırsa
## bir sonraki dalgaya eklenir (sayıya girer); gece içinde çağrılırsa bu gecenin dalgasına.
func _add_force_attack() -> bool:
	if _force_queued:
		return true
	var wm := _wave_manager()
	if wm == null or wm.get("config") == null:
		return false
	wm.add_extra(force_attack, force_attack_side, force_attack_delay)
	_force_queued = true
	return true

## Gündüz (karar anında ya da yüklemede) ek saldırıyı sıradaki geceye alır.
func _queue_force_attack() -> void:
	if not StoryState.has_flag(&"sanayi_saldirisi") or StoryState.has_flag(&"sanayi_saldirisi_yapildi"):
		return
	if DayNightManager.is_night():
		return
	_add_force_attack()

func _on_day_started(day: int) -> void:
	update_fog_block()
	if day > big_night:
		StoryState.set_flag(&"besinci_gece")
	if _night_running and not _night_building_lost and _quest_active(QUEST_NO_LOSS_NIGHT):
		StoryState.set_flag(&"kayipsiz_gece")
	_night_running = false

func _on_building_destroyed(building: Node) -> void:
	if not _night_running:
		return
	_night_building_lost = true
	if _is_wall(building):
		_night_wall_lost = true

func _on_zombie_died(zombie: Node) -> void:
	if not _night_running or _night_wall_lost or not _quest_active(QUEST_BRUTE):
		return
	var stats: Variant = zombie.get("stats") if zombie != null else null
	if stats is Resource and String((stats as Resource).get("id")) == "brute":
		StoryState.set_flag(&"brute_duvarsiz")

func _check_walls() -> void:
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if not _is_wall(b) or b.is_queued_for_deletion():
			continue
		var hc := HealthComponent.of(b)
		if hc == null:
			continue
		var key := b.get_instance_id()
		if hc.health < hc.max_health - 0.01:
			_damaged_walls[key] = true
		elif _damaged_walls.has(key):
			StoryState.set_flag(&"duvar_onarildi")
			_damaged_walls.clear()
			return

# --- Yardımcılar ---
func _is_wall(b: Node) -> bool:
	return b is Building and (b as Building).data != null and (b as Building).data.id == "wall"

func _quest_active(quest_id: StringName) -> bool:
	if not is_inside_tree():
		return false
	var qm := QuestManager.find(get_tree())
	return qm != null and qm.is_active(quest_id)

func _unit_manager() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)

func _wave_manager() -> WaveManager:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group(&"wave_manager"):
		if n is WaveManager:
			return n
	var parent := get_parent()
	if parent:
		for c in parent.get_children():
			if c is WaveManager:
				return c
	return null

func _rescued_ids() -> Array:
	var um := _unit_manager()
	if um == null:
		return []
	var ids: Variant = um.get("rescued_ids")
	return ids if ids is Array else []

## Birliklerin katılma sırasına göre sıralı listesi (kayıtta özel karakterleri bulmak için).
func _sorted_units() -> Array:
	var um := _unit_manager()
	if um == null or not um.has_method("get_units"):
		return []
	var list: Array = um.call("get_units")
	list.sort_custom(func(a: Node, b: Node) -> bool: return int(a.get("join_index")) < int(b.get("join_index")))
	return list

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "story_director"

func get_save_data() -> Dictionary:
	var tracked := {}
	var units := _sorted_units()
	for id in _tracked:
		var u: Variant = _tracked[id]
		if u != null and is_instance_valid(u):
			var rank := units.find(u)
			if rank >= 0:
				tracked[String(id)] = rank
	return {"broadcasts": played_broadcasts.duplicate(), "ending": String(ending_id), "tracked": tracked}

## UnitManager'dan sonra yüklenmeli (LOAD_ORDER'da yoksa sona düşer, doğru).
func load_save_data(data: Dictionary) -> void:
	played_broadcasts.clear()
	for c in data.get("broadcasts", []):
		played_broadcasts.append(int(c))
	ending_id = StringName(String(data.get("ending", "")))
	_tracked.clear()
	var units := _sorted_units()
	var tracked: Variant = data.get("tracked", {})
	if tracked is Dictionary:
		for id in tracked:
			var rank := int(tracked[id])
			if rank >= 0 and rank < units.size():
				_tracked[String(id)] = units[rank]
	_sync_state()
