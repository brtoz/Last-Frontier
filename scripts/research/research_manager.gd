class_name ResearchManager
extends Node
## Araştırma yöneticisi (GDD 10, KARARLAR #26). Sahne: scenes/systems/research_manager.tscn,
## `Systems` altında; gruplar `research_manager` ve `saveable` (kimlik "research").
##
## Akış: `start(id)` maliyeti öder ve Araştırma Masası'nda (ResearchDesk) `Job.Type.RESEARCH` işi açar.
## İşçi ya da mühendis gündüz çalışır (mühendis `UnitStats.engineer_research_mult` kat hızlı; gece işçiler
## işi bırakır). İş bitince etkiler `TechManager`'a yazılır ve `EventBus.research_completed` yayılır.
## Aynı anda tek araştırma. Masa yıkılırsa ilerleme korunur; masa yeniden kurulunca iş yeniden açılır.
## Bakımlı araştırmalar (`ResearchData.upkeep`, ör. jeneratör yakıtı) her gün doğumunda ödenir;
## ödenemezse o gün etkileri durur (`is_suspended`).
## Kayıt: tamamlananlar, aktif araştırma ve ilerlemesi; yüklenince `TechManager.clear()` + etkiler yeniden.
##
## Arayüz (R) API'si: `all_research()`, `branches()`, `research_in_branch(b)`, `get_research(id)`,
## `status(id)`, `block_reason(id)`, `can_start(id)`, `start(id)`, `cancel()`, `active()`,
## `active_progress()`, `is_done(id)`, `available()`, `has_desk()`. Masanın yanındaki balon (`ResearchBalloon`,
## KARARLAR 110): `choices()`, `pick(id)`, `desk_choice()`. Yerel sinyal `progressed(id, ratio)`.

signal progressed(research_id: StringName, ratio: float)

const GROUP := &"research_manager"
## `preload` değil: BuildingData → ResearchManager → research_tree → bina verisi döngüsünü kırar (Aşama 8).
const DEFAULT_TREE_PATH := "res://data/research/research_tree.tres"

enum Status { LOCKED, AVAILABLE, ACTIVE, DONE }

@export var tree: ResearchTree
## İşin masada açık olup olmadığını denetleme aralığı (sn).
@export var sync_interval := 0.5

var _completed: Array[StringName] = []
var _suspended: Array[StringName] = []
var _active: StringName = &""
var _work_done := 0.0
var _job: Job = null
## En son bakım ödenen gün (gün 1'de bakım yok; kayıt yüklenince day_started yeniden yayılır).
var last_upkeep_day := 1
var _sync_left := 0.0
## Araştırma balonunda seçilen araştırma; lider masadan ayrılınca silinir, kayda girmez.
var _picked: StringName = &""

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	if tree == null:
		tree = load(DEFAULT_TREE_PATH) as ResearchTree
	EventBus.day_started.connect(_on_day_started)
	EventBus.building_destroyed.connect(_on_building_destroyed)

func _exit_tree() -> void:
	_drop_job()

func _process(delta: float) -> void:
	_sync_left -= delta
	if _sync_left <= 0.0:
		_sync_left = sync_interval
		sync_job()

# --- Statik yardımcılar (binalar ve diğer sistemler için) ---
static func find(scene_tree: SceneTree) -> ResearchManager:
	return scene_tree.get_first_node_in_group(GROUP) as ResearchManager if scene_tree else null

## Araştırma tamamlandı mı (yönetici yoksa false).
static func is_research_done(scene_tree: SceneTree, id: StringName) -> bool:
	var rm := find(scene_tree)
	return rm != null and rm.is_done(id)

## Araştırmanın görünen adı (bulunamazsa kimlik).
static func title_of(scene_tree: SceneTree, id: StringName) -> String:
	var rm := find(scene_tree)
	var r := rm.get_research(id) if rm else null
	return TranslationServer.translate(r.title) if r else String(id)

# --- Sorgular ---
func all_research() -> Array[ResearchData]:
	var out: Array[ResearchData] = []
	for r in tree.researches:
		if r != null:
			out.append(r)
	return out

## Dal kimlikleri (ekran sırası). Görünen ad: ResearchTree.branch_title(b).
func branches() -> Array[StringName]:
	var out: Array[StringName] = []
	for b in ResearchTree.BRANCHES:
		out.append(b)
	return out

func research_in_branch(branch: StringName) -> Array[ResearchData]:
	return tree.in_branch(branch)

func get_research(id: StringName) -> ResearchData:
	return tree.find(id)

func is_done(id: StringName) -> bool:
	return _completed.has(id)

func completed() -> Array[StringName]:
	return _completed.duplicate()

## Bakımı ödenmediği için etkisi duran araştırma mı.
func is_suspended(id: StringName) -> bool:
	return _suspended.has(id)

## Aktif araştırmanın kimliği (yoksa &"").
func active() -> StringName:
	return _active

func active_data() -> ResearchData:
	return get_research(_active) if _active != &"" else null

## Aktif araştırmanın ilerlemesi (0..1; aktif yoksa 0).
func active_progress() -> float:
	var r := active_data()
	return clampf(_work_done / r.work_required, 0.0, 1.0) if r and r.work_required > 0.0 else 0.0

## Masada şu an açık olan iş (arayüz/test için; yoksa null).
func current_job() -> Job:
	return _job

func prerequisites_met(id: StringName) -> bool:
	var r := get_research(id)
	if r == null:
		return false
	for p in r.prerequisites:
		if not is_done(p):
			return false
	return true

func flags_met(id: StringName) -> bool:
	var r := get_research(id)
	return r != null and StoryState.has_all(r.required_flags)

## Açık araştırmalar: tamamlanmamış, aktif değil, ön şart ve bayrak şartı sağlanmış (maliyete bakmaz).
func available() -> Array[ResearchData]:
	var out: Array[ResearchData] = []
	for r in all_research():
		if status(r.id) == Status.AVAILABLE:
			out.append(r)
	return out

## Görev satırının (`NightPrep`) masada başlattıracağı araştırma: `ResearchTree.guide_order`'daki ilk açık araştırma. Araştırma sürerken, masa
## yokken, kaynak yetmezken ve `guide_from_day`'den önce null.
func suggested() -> ResearchData:
	if _active != &"" or DayNightManager.day < tree.guide_from_day or not has_desk():
		return null
	for id in tree.guide_order:
		if status(id) == Status.AVAILABLE:
			return get_research(id) if can_start(id) else null
	return null

## Masanın yanındaki balonda önerilenler (en çok `limit`): önce `guide_order` sırasıyla, sonra ağaç sırasıyla açık
## araştırmalar. Kaynağa ve güne bakmaz. Araştırma sürerken ve masa yokken boş.
func choices(limit := 3) -> Array[ResearchData]:
	var out: Array[ResearchData] = []
	if _active != &"" or not has_desk():
		return out
	for id in tree.guide_order:
		if status(id) == Status.AVAILABLE:
			out.append(get_research(id))
	for r in available():
		if not out.has(r):
			out.append(r)
	# Etkin bir görevin istediği araştırma (ya da ona giden açık ön şart) balonda görünür olsun (KARARLAR 116): öneri
	# sırasında geride kalıyorsa son kartın yerini alır. Sıranın başına geçmez: masada varsayılan ödeme değişmez.
	var wanted := quest_wanted()
	if wanted != null and limit > 0 and out.find(wanted) >= limit:
		out.erase(wanted)
		out.insert(limit - 1, wanted)
	return out.slice(0, limit)

## Etkin görevlerin şimdiki hedefinin istediği araştırma açıksa o, değilse ön şart zincirindeki ilk açık araştırma; yoksa null.
func quest_wanted() -> ResearchData:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	if qm == null:
		return null
	for qid in qm.active_quests():
		var o := qm.current_objective(qid)
		if o == null or StringName(o.type) != QuestObjective.RESEARCH:
			continue
		var open := _first_open(StringName(o.target), 0)
		if open != null:
			return open
	return null

func _first_open(id: StringName, depth: int) -> ResearchData:
	var r := get_research(id)
	if r == null or depth > 8 or is_done(id):
		return null
	if status(id) == Status.AVAILABLE:
		return r
	for p in r.prerequisites:
		var open := _first_open(p, depth + 1)
		if open != null:
			return open
	return null

## Balondaki seçim; `&""` seçimi kaldırır.
func pick(id: StringName) -> void:
	_picked = id

## Masanın önünde ödenecek araştırma: balonda seçilen, seçim yoksa önerilerin karşılanabilen ilki (yoksa ilki).
func desk_choice() -> ResearchData:
	if _active != &"" or not has_desk():
		return null
	if _picked != &"" and status(_picked) == Status.AVAILABLE:
		return get_research(_picked)
	var list := choices()
	for r in list:
		if can_start(r.id):
			return r
	return null if list.is_empty() else list[0]

func status(id: StringName) -> Status:
	if is_done(id):
		return Status.DONE
	if id == _active:
		return Status.ACTIVE
	if prerequisites_met(id) and flags_met(id):
		return Status.AVAILABLE
	return Status.LOCKED

## Yapılmış bir Araştırma Masası var mı.
func has_desk() -> bool:
	return _desk() != null

## Başlatılamıyorsa nedeni (arayüz metni), başlatılabiliyorsa "".
func block_reason(id: StringName) -> String:
	var r := get_research(id)
	if r == null:
		return tr("Bilinmeyen araştırma")
	if is_done(id):
		return tr("Tamamlandı")
	if _active != &"":
		return tr("Sürüyor") if id == _active else tr("Başka araştırma sürüyor: %s") % tr(active_data().title)
	for p in r.prerequisites:
		if not is_done(p):
			return tr("Önce: %s") % title_of(get_tree(), p)
	if not flags_met(id):
		return tr("Henüz keşfedilmedi")
	if not has_desk():
		return tr("Araştırma Masası gerekli")
	var missing := _missing(r.cost)
	if not missing.is_empty():
		return tr("%s eksik") % BuildingData.format_cost(missing)
	return ""

func can_start(id: StringName) -> bool:
	return block_reason(id) == ""

# --- Komutlar ---
## Araştırmayı başlatır: maliyeti öder, masada RESEARCH işi açar. Olmadıysa false.
func start(id: StringName) -> bool:
	if not can_start(id):
		return false
	var r := get_research(id)
	if not ResourceManager.spend(r.cost):
		return false
	_active = id
	_picked = &""
	_work_done = 0.0
	sync_job()
	EventBus.research_started.emit(id)
	return true

## Aktif araştırmayı iptal eder; maliyet iade edilir, ilerleme silinir (KARARLAR #6 gibi). Olmadıysa false.
func cancel() -> bool:
	var r := active_data()
	if r == null:
		return false
	_drop_job()
	_active = &""
	_work_done = 0.0
	for type in r.cost:
		ResourceManager.add(StringName(type), int(r.cost[type]))
	return true

# --- İş ---
## Aktif araştırma varsa ve masa duruyorsa iş açık olsun; masa yoksa iş kapansın (ilerleme korunur).
func sync_job() -> void:
	if _active == &"":
		_drop_job()
		return
	var desk := _desk()
	if desk == null:
		_drop_job()
		return
	if _job != null and is_instance_valid(_job.target) and not _job.is_done:
		return
	_drop_job()
	var r := active_data()
	if r == null:
		_active = &""
		return
	_job = Job.new(Job.Type.RESEARCH, desk.work_target(), r.work_required)
	_job.work_done = clampf(_work_done, 0.0, _job.work_required)
	_job.progressed.connect(_on_job_progressed)
	_job.completed.connect(_on_job_completed)
	JobBoard.post(_job)

func _desk() -> ResearchDesk:
	if not is_inside_tree():
		return null
	for d in ResearchDesk.all(get_tree()):
		return d
	return null

func _drop_job() -> void:
	if _job == null:
		return
	var j := _job
	_job = null
	if j.progressed.is_connected(_on_job_progressed):
		j.progressed.disconnect(_on_job_progressed)
		j.completed.disconnect(_on_job_completed)
	if not j.is_done:
		JobBoard.cancel(j)

func _on_job_progressed(j: Job, ratio: float) -> void:
	_work_done = j.work_done
	progressed.emit(_active, ratio)

func _on_job_completed(_j: Job) -> void:
	_job = null
	_complete(_active)

func _on_building_destroyed(b: Node) -> void:
	if b is ResearchDesk:
		_drop_job.call_deferred()

func _complete(id: StringName) -> void:
	if id == &"" or is_done(id):
		return
	_active = &""
	_work_done = 0.0
	_completed.append(id)
	_apply_effects(get_research(id))
	EventBus.research_completed.emit(id)

# --- Etkiler ---
func _apply_effects(r: ResearchData) -> void:
	if r == null or _suspended.has(r.id):
		return
	for key in r.effects:
		TechManager.add(StringName(key), float(r.effects[key]))

## TechManager'ı tamamlanan (ve bakımı ödenmiş) araştırmalardan baştan kurar.
func rebuild_effects() -> void:
	TechManager.clear()
	for id in _completed:
		_apply_effects(get_research(id))

func _on_day_started(day: int) -> void:
	pay_upkeep(day)

## Gün doğumu bakımı: bakımlı her araştırma için kaynak harcanır; ödenemeyenin etkisi o gün durur.
func pay_upkeep(day: int) -> void:
	if day <= last_upkeep_day:
		return
	last_upkeep_day = day
	var changed := false
	for id in _completed:
		var r := get_research(id)
		if r == null or r.upkeep.is_empty():
			continue
		var paid := ResourceManager.spend(r.upkeep)
		if paid == _suspended.has(id):
			changed = true
			if paid:
				_suspended.erase(id)
			else:
				_suspended.append(id)
	if changed:
		rebuild_effects()

func _missing(c: Dictionary) -> Dictionary:
	var out := {}
	for type in c:
		var lack := int(c[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "research"

func get_save_data() -> Dictionary:
	var d := {
		"completed": _to_strings(_completed),
		"suspended": _to_strings(_suspended),
		"last_upkeep_day": last_upkeep_day,
	}
	if _active != &"":
		d["active"] = String(_active)
		d["work_done"] = _work_done
	return d

func load_save_data(data: Dictionary) -> void:
	_drop_job()
	_completed.clear()
	_suspended.clear()
	for id in data.get("completed", []):
		if get_research(StringName(id)) != null and not _completed.has(StringName(id)):
			_completed.append(StringName(id))
	for id in data.get("suspended", []):
		if _completed.has(StringName(id)):
			_suspended.append(StringName(id))
	last_upkeep_day = int(data.get("last_upkeep_day", last_upkeep_day))
	_active = StringName(data.get("active", ""))
	if _active != &"" and (get_research(_active) == null or is_done(_active)):
		_active = &""
	_work_done = float(data.get("work_done", 0.0)) if _active != &"" else 0.0
	rebuild_effects()
	sync_job()

func _to_strings(a: Array[StringName]) -> Array:
	var out := []
	for s in a:
		out.append(String(s))
	return out
