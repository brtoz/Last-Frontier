class_name QuestManager
extends Node
## Görev sistemi (GDD 11, 15.4). Sahne: scenes/systems/quest_manager.tscn, test_map → Systems/QuestManager.
## Grup `quest_manager`. Bulmak için: QuestManager.find(get_tree()).
##
## - Görev verisi `quest_dir` klasöründeki QuestData dosyalarından yüklenir (register() ile de eklenebilir).
## - Şartları sağlanan `auto_start` görevler kendiliğinden başlar (ana görevler ayrıca StoryState.chapter >= chapter).
## - Hedefler sırayla etkinleşir; etkin hedef EventBus olaylarıyla ve sistem durumuyla izlenir.
## - Görev biterken ödüller (kaynak, bayrak, bölüm, yeni görevler) uygulanır.
## - Görev başlarken/biterken diyalog EventBus.dialogue_requested ile istenir.
## - Belge arşivi: add_document(), documents(). Kayıt kimliği "quests".
## Sinyaller (EventBus): quest_started, quest_progressed, quest_completed, quest_failed, document_found.

const GROUP := &"quest_manager"
## Yeri hep yerleşimde olan ya da hiç olmayan hedefler: yarına bırakılmaz, yolu hesaplanmaz.
const HOME_TYPES: Array[StringName] = [QuestObjective.BUILD, QuestObjective.UPGRADE, QuestObjective.ROLE, QuestObjective.SURVIVE_NIGHTS,
	QuestObjective.COLLECT, QuestObjective.KILL, QuestObjective.RESEARCH, QuestObjective.DIALOGUE_CHOICE]
## Uzak hedef sabaha kaldı, lider hâlâ dışarıda.
const TEXT_GO_HOME := "Gece olmadan yerleşime dön"  # i18n
const TEXT_RECALL := "Yerleşim hasar aldı: önce eve dön"  # i18n
const TEXT_NIGHT_OUT := "Yerleşime dön: gece dışarısı tehlikeli"  # i18n
## Uzak hedef açık ama lider yaralı.
const TEXT_HEAL := "Yaralısın: önce Karargâh'ın yanında iyileş"  # i18n
const TEXT_HEAL_NEAR := "Yaralısın: yakındaki ilk yardımda iyileş"  # i18n
## Lider eve gece olmadan yetişemiyor ya da gece dışarıda: ilk yardım noktasında sabahı bekler.
const TEXT_SHELTER := "Yerleşime yetişemezsin: geceyi ilk yardım noktasında geçir"  # i18n
const TEXT_SHELTER_WAIT := "Sabahı ilk yardım noktasında bekle"  # i18n
## Gidiş dönüşü bir güne sığmayan hedefin metnine eklenir.
const TEXT_LATE := "%s. Dönüş geceye kalır, yolda gecelersin"  # i18n
## Bu kadar (px) yakınındaki lider ilk yardım noktasına varmış sayılır (noktanın iyileştirme yarıçapı).
const SHELTER_NEAR_PX := 60.0
const FINAL_FLAG := "final_gecesi_tamam"

## Görev verilerinin klasörü (boş: yalnızca register/quests ile eklenenler).
@export_dir var quest_dir := "res://data/quests"
## Belge verilerinin klasörü (arşivin kimlikten belgeyi bulabilmesi için).
@export_dir var document_dir := "res://data/quests/documents"
## Klasör dışından eklenecek görevler.
@export var quests: Array[QuestData] = []
## true: sahne açıldıktan (ve varsa kayıt yüklendikten) sonra hikâyeyi kendiliğinden başlatır.
## Testlerde false yapılıp begin() elle çağrılır.
@export var auto_begin := true
## Yeni oyunda StoryState.chapter 0 ise bu bölüme alınır (hikâye başlar).
@export var first_chapter := 1

var _registry: Dictionary = {}          # StringName -> QuestData
var _doc_registry: Dictionary = {}      # StringName -> DocumentData
## Etkin görevler başlama sırasıyla: [{"id": StringName, "objective": int, "progress": int}]
var _active: Array[Dictionary] = []
var _completed: Array[StringName] = []
var _failed: Array[StringName] = []
var _documents: Array[StringName] = []
var _begun := false
var _trip := DayTrip.new()
var _frames := 0

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	_load_dir(quest_dir, _register_quest_resource)
	_load_dir(document_dir, _register_document_resource)
	for q in quests:
		register(q)
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.survivor_rescued.connect(_on_survivor_rescued)
	EventBus.population_changed.connect(_on_population_changed)
	EventBus.building_completed.connect(_on_building_changed)
	EventBus.building_destroyed.connect(_on_building_changed)
	EventBus.region_entered.connect(_on_region_entered)
	EventBus.region_unlocked.connect(_on_region_unlocked)
	EventBus.document_found.connect(_on_document_found)
	EventBus.day_started.connect(_on_day_started)
	EventBus.story_flag_set.connect(_on_flag_set)
	EventBus.story_chapter_changed.connect(_on_chapter_changed)
	EventBus.zombie_died.connect(_on_zombie_died)
	EventBus.research_completed.connect(_on_research_completed)
	EventBus.building_upgraded.connect(_on_building_upgraded)
	EventBus.dialogue_finished.connect(_on_dialogue_finished)
	EventBus.player_died.connect(func() -> void: _trip.leader_fell(get_tree(), _player_x()))

func _process(_delta: float) -> void:
	if _begun or not auto_begin:
		return
	# Açılışta kayıt yüklemesi (SaveManager) birkaç kare sonra başlar; onu bekle.
	_frames += 1
	if _frames >= 5 and not SaveManager.is_loading():
		begin()

static func find(tree: SceneTree) -> QuestManager:
	return tree.get_first_node_in_group(GROUP) as QuestManager

# --- Kayıt defteri ---
func register(quest: QuestData) -> void:
	if quest == null or quest.id == &"":
		return
	_registry[quest.id] = quest
	if _begun:
		_try_auto_start()

func register_document(doc: DocumentData) -> void:
	if doc != null and doc.id != &"":
		_doc_registry[doc.id] = doc

func get_quest(quest_id: StringName) -> QuestData:
	return _registry.get(quest_id) as QuestData

func all_quests() -> Array[QuestData]:
	var out: Array[QuestData] = []
	for q in _registry.values():
		out.append(q)
	return out

func _register_quest_resource(res: Resource) -> void:
	if res is QuestData:
		register(res)

func _register_document_resource(res: Resource) -> void:
	if res is DocumentData:
		register_document(res)

func _load_dir(path: String, cb: Callable) -> void:
	if path == "" or not DirAccess.dir_exists_absolute(path):
		return
	var files := DirAccess.get_files_at(path)
	var seen := {}
	for f in files:
		# Dışa aktarılmış sürümde dosyalar ".remap" ekiyle listelenir.
		var fname := f.trim_suffix(".remap")
		if not (fname.ends_with(".tres") or fname.ends_with(".res")) or seen.has(fname):
			continue
		seen[fname] = true
		var res := load(path.path_join(fname))
		if res:
			cb.call(res)

# --- Başlatma ---
## Hikâyeyi başlatır: yeni oyunda bölümü ilk bölüme alır ve şartı sağlanan görevleri açar.
## Kayıt yüklenince de çağrılmış sayılır.
func begin() -> void:
	if _begun:
		return
	_begun = true
	if StoryState.chapter == 0 and first_chapter > 0:
		StoryState.set_chapter(first_chapter)
	_try_auto_start()

func has_begun() -> bool:
	return _begun

# --- Sözleşme API'si (docs/MIMARI.md → Hikâye sözleşmesi) ---
## Görevi başlatır. Zaten etkin/tamamlanmış/başarısızsa veya ön şartları sağlanmıyorsa false.
func start(quest_id: StringName) -> bool:
	var q := get_quest(quest_id)
	if q == null or not can_start(quest_id):
		return false
	_active.append({"id": quest_id, "objective": 0, "progress": 0})
	if q.is_main and q.chapter > StoryState.chapter:
		StoryState.set_chapter(q.chapter)
	if q.start_dialogue:
		EventBus.dialogue_requested.emit(q.start_dialogue)
	EventBus.quest_started.emit(quest_id)
	_enter_objective(quest_id)
	return true

## Ön şartlar (bayraklar, görevler) sağlanıyor ve görev daha önce başlamamış mı.
## Bölüm şartı yalnızca kendiliğinden başlatmada aranır.
func can_start(quest_id: StringName) -> bool:
	var q := get_quest(quest_id)
	if q == null or is_active(quest_id) or is_completed(quest_id) or is_failed(quest_id):
		return false
	if q.fail_flag != "" and StoryState.has_flag(StringName(q.fail_flag)):
		return false
	if not StoryState.has_all(Array(q.prerequisite_flags)):
		return false
	for pq in q.prerequisite_quests:
		if not is_completed(StringName(pq)):
			return false
	return true

func is_active(quest_id: StringName) -> bool:
	return _index_of(quest_id) >= 0

func is_completed(quest_id: StringName) -> bool:
	return _completed.has(quest_id)

func is_failed(quest_id: StringName) -> bool:
	return _failed.has(quest_id)

## Etkin görevlerin kimlikleri (başlama sırasıyla).
func active_quests() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in _active:
		out.append(e.id)
	return out

func completed_quests() -> Array[StringName]:
	return _completed.duplicate()

func failed_quests() -> Array[StringName]:
	return _failed.duplicate()

## Etkin görevin durumu: {"objective": sıra, "objective_count": n, "progress": p, "goal": g, "description": metin}.
## Tamamlanmış görevde objective = objective_count; etkin değilse {}.
func progress(quest_id: StringName) -> Dictionary:
	var q := get_quest(quest_id)
	if q == null:
		return {}
	if is_completed(quest_id):
		return {"objective": q.objectives.size(), "objective_count": q.objectives.size(), "progress": 1, "goal": 1, "description": ""}
	var i := _index_of(quest_id)
	if i < 0:
		return {}
	var e: Dictionary = _active[i]
	var obj := _objective(quest_id)
	return {
		"objective": int(e.objective),
		"objective_count": q.objectives.size(),
		"progress": int(e.progress),
		"goal": obj.goal() if obj else 1,
		"description": _description(obj),
	}

## Hedefin şu anki metni; ilk gece ve büyük sürü hazırlığında, dört asker hedefinde yapılan işe, engelde ödemeye göre
## değişir (`NightPrep`, `SoldierPrep`, `QuestTarget`).
func _description(obj: QuestObjective) -> String:
	if obj == null:
		return ""
	if is_inside_tree() and SoldierPrep.applies(obj):
		return SoldierPrep.text(get_tree(), obj)
	if is_inside_tree() and QuestTarget.is_being_cleared(get_tree(), obj):
		return _night_text() if DayNightManager.is_night() else UiStyle.tx(QuestTarget.TEXT_CLEARING)
	return NightPrep.text(get_tree(), obj) if is_inside_tree() and NightPrep.applies(obj) else obj.current_description()

## Görev satırının göstereceği durum: `progress()`, ama hedef uzaksa ve kalan gündüz gidiş dönüşe yetmiyorsa
## (`DayTrip`) metni yerleşime dönmeyi ya da geceye hazırlığı, lider yaralıysa iyileşmeyi söyler.
func guide(quest_id: StringName) -> Dictionary:
	var p := progress(quest_id)
	if p.is_empty():
		return p
	if is_healing(quest_id):
		p.goal = 1
		p.description = UiStyle.tx(TEXT_HEAL if DayTrip.is_home(get_tree(), _heal_x(quest_id)) else TEXT_HEAL_NEAR)
	elif is_sheltering(quest_id):
		p.goal = 1
		p.description = UiStyle.tx(TEXT_SHELTER_WAIT if absf(_shelter_x(quest_id) - _player_x()) <= SHELTER_NEAR_PX else TEXT_SHELTER)
	elif is_deferred(quest_id):
		p.goal = 1
		p.description = _deferred_text(quest_id)
	else:
		var source := _source(quest_id)
		if source != null:
			var o := _objective(quest_id)
			var r := RegionManager.region_at(source.global_position.x)
			var type := QuestTarget.missing_type(get_tree(), o)
			p.goal = 1
			p.description = UiStyle.tx(QuestTarget.TEXT_FIND) % [BuildingData.format_cost({type: QuestTarget.missing_goods(get_tree(), o)[type]}), tr(r.display_name) if r != null else ""]
		elif _is_trip(quest_id) and _trip.may_return_late(quest_id):
			p.description = UiStyle.tx(TEXT_LATE) % tr(p.description)
	return p

## Hedef yarın sabaha mı kaldı; ya da oraya götürülecek malzeme eksik ve dışarıda aranacak bir yeri yok mu
## (toplanınca hedef döner). Yeri olmayan hedefte: lider eve dönmeli ya da gündüz yapılacak hazırlık var.
func is_deferred(quest_id: StringName) -> bool:
	if _is_placeless(quest_id):
		return _trip.must_return(get_tree()) or (not DayNightManager.is_night() and DayTrip.is_home(get_tree(), _player_x()) \
				and not NightPrep.step(get_tree()).is_empty())
	if not _is_trip(quest_id):
		return false
	# Gecenin yıktığı (duvar, düşen silah) giderilmeden yerleşimden çıkılmaz; giderilince hedef aynı gün döner.
	if _is_held(quest_id):
		return true
	# Eksik malzemeyi aramak bir yolculuk değil, dönüş yolundaki duraktır: dönüş vakti gelince önünden geçilir.
	if _source(quest_id) != null and _trip.must_return(get_tree()):
		return true
	var is_missing := not QuestTarget.missing_goods(get_tree(), _objective(quest_id)).is_empty()
	return (is_missing and _source(quest_id) == null) or _trip.is_deferred(get_tree(), quest_id, int(_active[_index_of(quest_id)].objective), _trip_x(quest_id))

## Uzak hedef, gecenin yıktığı giderilene kadar bekliyor mu (`DayTrip.holds_for_repairs`).
func _is_held(quest_id: StringName) -> bool:
	return _is_trip(quest_id) and not DayTrip.is_home(get_tree(), _trip_x(quest_id)) and \
			_trip.holds_for_repairs(get_tree(), NightPrep.is_broken(get_tree()), NightPrep.is_stable(get_tree()), NightPrep.is_damaged(get_tree()))

## Hedef yarına kalmışken hazırlıkta harcanmayacak bedel. Yıkılan giderilirken hiçbir şey ayrılmaz: önce o gelir.
func _reserve(quest_id: StringName) -> Dictionary:
	return {} if _is_held(quest_id) else QuestTarget.reserve(get_tree(), _objective(quest_id))

## İyileşme yeri: Karargâh ya da yolda daha yakın olan ilk yardım noktası; hedefi yarına kalan lider geri çevrilmez.
func _heal_x(quest_id: StringName) -> float:
	return QuestTarget.heal_x(get_tree(), _player_x(), _is_homeward(quest_id))

## Satır lideri eve mi çağırıyor: hedefi yarına kalmış, yolu açılıyor ya da hedefin kendisi yerleşimde ("Yerleşime dön").
func _is_homeward(quest_id: StringName) -> bool:
	return is_deferred(quest_id) or QuestTarget.is_being_cleared(get_tree(), _objective(quest_id)) \
			or (_is_trip(quest_id) and DayTrip.is_home(get_tree(), _trip_x(quest_id)))

## Yaralı lider önce iyileşmeli mi: uzak hedefe çıkmadan ya da hedef yarına kalmışken, yolu açılırken geceye hazırlıktan.
func is_healing(quest_id: StringName) -> bool:
	var o := _objective(quest_id)
	if o == null or not is_inside_tree():
		return false
	if _is_homeward(quest_id):
		return _trip.needs_way_healing(get_tree(), QuestTarget.heal_x(get_tree(), _player_x(), true)) \
				or (not DayTrip.is_home(get_tree(), _trip_x(quest_id)) and _trip.needs_prep_healing(get_tree()))
	return _is_trip(quest_id) and _trip.needs_healing(get_tree(), quest_id, _trip_x(quest_id))

## Lider geceyi dışarıda, ilk yardım noktasında mı geçirmeli (`DayTrip.shelter_x`): eve çağrılmış ama gece olmadan
## yetişemiyor ya da gece dışarıda kalmış.
func is_sheltering(quest_id: StringName) -> bool:
	return not is_nan(_shelter_x(quest_id))

func _shelter_x(quest_id: StringName) -> float:
	if _objective(quest_id) == null or not is_inside_tree():
		return NAN
	return _trip.shelter_x(get_tree(), _is_homeward(quest_id), func(x: float, reach: float) -> float:
		return QuestTarget.shelter_x(get_tree(), x, reach, DayTrip.CONFIG.trip_home_px))

## Etkin hedef yerleşimin dışında olabilen bir yer mi.
func _is_trip(quest_id: StringName) -> bool:
	var o := _objective(quest_id)
	return o != null and is_inside_tree() and not HOME_TYPES.has(StringName(o.type)) and not SoldierPrep.applies(o) \
			and o.target != NightPrep.HORDE_FLAG and not QuestTarget.is_being_cleared(get_tree(), o)

## Yeri olmayan, gecenin getirdiği zombilerle biten hedef mi (zombi öldürmek, geceyi ya da finali atlatmak).
func _is_placeless(quest_id: StringName) -> bool:
	var o := _objective(quest_id)
	if o == null or not is_inside_tree() or NightPrep.applies(o):
		return false
	return StringName(o.type) == QuestObjective.KILL or o.target == FINAL_FLAG or (StringName(o.type) == QuestObjective.SURVIVE_NIGHTS and o.day_description == "")

## Hedefe götürülecek malzemenin dışarıda aranacağı yer (`QuestTarget.goods_source`), yoksa null.
func _source(quest_id: StringName) -> Interactable:
	return QuestTarget.goods_source(get_tree(), _objective(quest_id), _player_x())

func _trip_x(quest_id: StringName) -> float:
	var source := _source(quest_id)
	if source != null:
		return source.global_position.x
	return QuestTarget.trip_x(get_tree(), _objective(quest_id), _player_x(), int(_active[_index_of(quest_id)].progress))

func _player_x() -> float:
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	return player.global_position.x if player != null else 0.0

## Gece uzağa yollanmayan liderin satırı: dışarıdaysa eve, evdeyse duvarın arkasına.
func _night_text() -> String:
	return NightPrep.wait_text() if DayTrip.is_home(get_tree(), _player_x()) else UiStyle.tx(TEXT_NIGHT_OUT)

func _deferred_text(quest_id: StringName) -> String:
	var o := _objective(quest_id)
	if not DayTrip.is_home(get_tree(), _player_x()):
		return _night_text() if DayNightManager.is_night() else UiStyle.tx(TEXT_RECALL if _trip.is_recalled() else TEXT_GO_HOME)
	if DayNightManager.is_night():
		return _night_text()
	var reserve := _reserve(quest_id)
	var missing := QuestTarget.missing_goods(get_tree(), o)
	if not missing.is_empty() and not NightPrep.is_evening() and NightPrep.step(get_tree(), reserve).is_empty():
		return QuestTarget.missing_text(get_tree(), o)
	return NightPrep.step_text(get_tree(), reserve)

## Etkin görevlerin yerleşimden götürülmek üzere istediği miktar (Selim'in kampı) ve sonraki bölüm için saklattığı.
func reserved_goods(type: StringName) -> int:
	var out := 0
	for a: Dictionary in _active:
		out += QuestTarget.supply_cost(get_tree(), _objective(a.id)).get(type, 0)
		var q := get_quest(a.id)
		if q != null:
			out += int(q.keep_goods.get(String(type), 0))
	return out

## Etkin hedef (yoksa null).
func current_objective(quest_id: StringName) -> QuestObjective:
	return _objective(quest_id)

## Etkin bir görevin şu anki ya da sıradaki hedefi bu kişiyi kurtarmak mı. Bu kişiler nüfus sınırını aşar.
func wants_survivor(survivor_id: String) -> bool:
	for e in _active:
		var q := get_quest(e.id)
		for i in range(int(e.objective), q.objectives.size() if q != null else 0):
			var o := q.objectives[i]
			if StringName(o.type) == QuestObjective.RESCUE and o.target == survivor_id:
				return true
	return false

## Kayıtlı herhangi bir görev (etkin olsun olmasın) bu kişiyi adıyla kurtarmayı istiyor mu.
func names_survivor(survivor_id: String) -> bool:
	for q: QuestData in _registry.values():
		for o in q.objectives:
			if StringName(o.type) == QuestObjective.RESCUE and o.target == survivor_id:
				return true
	return false

## Ana görevin etkin hedefi bina kurmaksa o binanın kimliği (BuildingData.id), yoksa boş.
func main_build_target() -> String:
	var o := _objective(_main_active())
	return o.target if o != null and StringName(o.type) == QuestObjective.BUILD else ""

## Ana görevin şu an gösterdiği nesneler (`QuestTarget.nodes_for`). Liderin seçim önceliği buna bakar.
func main_targets() -> Array:
	var id := _main_active()
	var o := _objective(id)
	var out: Array = []  # türsüz: `has()` başka türden nesneyle de sorulur
	if o == null or not is_inside_tree():
		return out
	if is_healing(id) or is_sheltering(id):
		return out
	var waiting := QuestTarget.is_being_cleared(get_tree(), o)
	if waiting or is_deferred(id):
		if not DayNightManager.is_night():
			out.assign(NightPrep.step_places(get_tree(), {} if waiting else _reserve(id)))
	elif _source(id) != null:
		out.append(_source(id))
	else:
		out.assign(QuestTarget.nodes_for(get_tree(), o, int(progress(id).progress)))
	return out

## Bunların inşa noktaları: kurulacak boş nokta, yükseltilecek bina ya da hazırlıkta güçlendirilecek duvar. İnşa
## noktasındaki hedef işareti buna bakar. Yaralı lidere Karargâh'ın kendisi gösterilir: can yalnız dibinde dolar.
func main_build_sites() -> Array[BuildSite]:
	var out: Array[BuildSite] = []
	if is_healing(_main_active()):
		if not DayTrip.is_home(get_tree(), _heal_x(_main_active())):
			return out
		out.assign(get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES).filter(func(n: Node) -> bool:
			var s := n as BuildSite
			return s != null and s.state == BuildSite.State.BUILT and s.building_data != null and s.building_data.id == SettlementBounds.HQ_ID))
		return out
	out.assign(main_targets().filter(func(n: Node) -> bool: return n is BuildSite))
	return out

## Ana görev şu an bu binanın yükseltilmesini mi istiyor.
func wants_upgrade(building_id: String) -> bool:
	var o := _objective(_main_active())
	return o != null and StringName(o.type) == QuestObjective.UPGRADE and o.target == building_id

## İlk etkin ana görev (yoksa boş).
func _main_active() -> StringName:
	for e in _active:
		var q := get_quest(e.id)
		if q != null and q.is_main:
			return e.id
	return &""

## Etkin hedefin `from_x`'e en yakın yerinin x'i; hedefin yeri yoksa NAN (`QuestTarget`).
func target_x(quest_id: StringName, from_x: float) -> float:
	var o := _objective(quest_id)
	if o == null or not is_inside_tree():
		return NAN
	if is_healing(quest_id):
		return _heal_x(quest_id)
	if is_sheltering(quest_id):
		return _shelter_x(quest_id)
	if is_deferred(quest_id):
		return QuestTarget.home_x(get_tree(), from_x, _reserve(quest_id), DayTrip.is_home(get_tree(), _player_x()) and NightPrep.is_evening())
	var source := QuestTarget.goods_source(get_tree(), o, from_x)
	if source != null:
		return source.global_position.x
	return QuestTarget.x_for(get_tree(), o, from_x, int(progress(quest_id).progress))

## Etkin görevi başarısız sayar (quest_failed).
func fail(quest_id: StringName) -> void:
	var i := _index_of(quest_id)
	if i < 0:
		return
	_active.remove_at(i)
	_failed.append(quest_id)
	EventBus.quest_failed.emit(quest_id)

# --- Belgeler ---
## Belgeyi arşive ekler; ilk kez bulunduysa document_found yayar ve true döner.
func add_document(doc: DocumentData) -> bool:
	if doc == null or doc.id == &"":
		return false
	register_document(doc)
	if _documents.has(doc.id):
		return false
	_documents.append(doc.id)
	EventBus.document_found.emit(doc.id)
	return true

func has_document(document_id: StringName) -> bool:
	return _documents.has(document_id)

## Bulunan belgeler, bulunma sırasıyla (verisi bilinmeyen kimlikler atlanır).
func documents() -> Array[DocumentData]:
	var out: Array[DocumentData] = []
	for id in _documents:
		var d: DocumentData = _doc_registry.get(id)
		if d:
			out.append(d)
	return out

func document_ids() -> Array[StringName]:
	return _documents.duplicate()

func get_document(document_id: StringName) -> DocumentData:
	return _doc_registry.get(document_id) as DocumentData

# --- İç işleyiş ---
func _index_of(quest_id: StringName) -> int:
	for i in _active.size():
		if _active[i].id == quest_id:
			return i
	return -1

func _objective(quest_id: StringName) -> QuestObjective:
	var i := _index_of(quest_id)
	var q := get_quest(quest_id)
	if i < 0 or q == null:
		return null
	var oi: int = _active[i].objective
	if oi < 0 or oi >= q.objectives.size():
		return null
	return q.objectives[oi]

## Şartı sağlanan auto_start görevleri başlatır (ana görevler önce, sonra kimliğe göre).
func _try_auto_start() -> void:
	if not _begun:
		return
	var list := all_quests()
	list.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		if a.is_main != b.is_main:
			return a.is_main
		return String(a.id) < String(b.id))
	for q in list:
		if q.auto_start and (q.chapter <= 0 or not q.is_main or StoryState.chapter >= q.chapter) and can_start(q.id):
			start(q.id)

## Yeni etkin hedef: varsa diyaloğunu ister, durumunu yoklar.
func _enter_objective(quest_id: StringName, request_dialogue := true) -> void:
	var obj := _objective(quest_id)
	if obj == null:
		_check(quest_id)
		return
	if request_dialogue and obj.dialogue:
		EventBus.dialogue_requested.emit(obj.dialogue)
	_emit_progress(quest_id)
	_refresh(quest_id)

func _emit_progress(quest_id: StringName) -> void:
	var i := _index_of(quest_id)
	var obj := _objective(quest_id)
	if i >= 0 and obj:
		EventBus.quest_progressed.emit(quest_id, int(_active[i].progress), obj.goal())

## Durum tabanlı hedefi yeniden hesaplar (olay tabanlı hedeflerde yalnızca tamamlanmayı yoklar).
func _refresh(quest_id: StringName) -> void:
	var i := _index_of(quest_id)
	var obj := _objective(quest_id)
	if i < 0 or obj == null:
		return
	var value := _state_value(obj)
	if value >= 0:
		var old: int = _active[i].progress
		# Depo miktarı azalabilir; diğer durumlar geri gitmez (yıkılan bina ilerlemeyi silmez).
		var p: int = mini(value, obj.goal()) if StringName(obj.type) == QuestObjective.COLLECT else maxi(old, mini(value, obj.goal()))
		if p != old:
			_active[i].progress = p
			_emit_progress(quest_id)
	_check(quest_id)

func _add_progress(quest_id: StringName, n: int) -> void:
	var i := _index_of(quest_id)
	var obj := _objective(quest_id)
	if i < 0 or obj == null or n <= 0:
		return
	_active[i].progress = mini(int(_active[i].progress) + n, obj.goal())
	_emit_progress(quest_id)
	_check(quest_id)

## Etkin hedef tamamsa sıradakine geçer; hedef kalmadıysa görevi bitirir.
func _check(quest_id: StringName) -> void:
	var i := _index_of(quest_id)
	var q := get_quest(quest_id)
	if i < 0 or q == null:
		return
	var obj := _objective(quest_id)
	if obj != null and int(_active[i].progress) < obj.goal():
		return
	var next: int = int(_active[i].objective) + 1
	if obj == null or next >= q.objectives.size():
		_complete(quest_id)
		return
	_active[i].objective = next
	_active[i].progress = 0
	_enter_objective(quest_id)

func _complete(quest_id: StringName) -> void:
	var i := _index_of(quest_id)
	var q := get_quest(quest_id)
	if i < 0 or q == null:
		return
	_active.remove_at(i)
	_completed.append(quest_id)
	if q.complete_dialogue:
		EventBus.dialogue_requested.emit(q.complete_dialogue)
	_apply_rewards(q)
	EventBus.quest_completed.emit(quest_id)
	for sq in q.start_quests:
		start(StringName(sq))
	_try_auto_start()

## Ödüller: kaynak (kapasite doluysa fazlası kaybolur), bayraklar, bölüm.
func _apply_rewards(q: QuestData) -> void:
	var reward := q.current_reward()
	for type in reward:
		var amount := int(reward[type])
		if amount > 0:
			ResourceManager.add(StringName(type), amount)
	for f in q.reward_flags:
		StoryState.set_flag(StringName(f))
	if q.set_chapter > 0:
		StoryState.set_chapter(q.set_chapter)

## Durum tabanlı hedeflerin şu anki değeri; olay tabanlı hedeflerde -1.
func _state_value(obj: QuestObjective) -> int:
	match StringName(obj.type):
		QuestObjective.COLLECT:
			return ResourceManager.get_amount(StringName(obj.target))
		QuestObjective.BUILD:
			return Building.count_of(get_tree(), obj.target) if is_inside_tree() else 0
		QuestObjective.UPGRADE:
			return _max_building_level(obj.target)
		QuestObjective.REACH_REGION:
			var r := RegionManager.current_region
			return 1 if r != null and String(r.id) == obj.target else 0
		QuestObjective.UNLOCK_REGION:
			return 1 if RegionManager.is_unlocked(StringName(obj.target)) else 0
		QuestObjective.FIND_DOCUMENT:
			return 1 if has_document(StringName(obj.target)) else 0
		QuestObjective.FLAG:
			return 1 if StoryState.has_flag(StringName(obj.target)) else 0
		QuestObjective.RESCUE:
			if obj.target == "":
				return -1
			return 1 if _is_survivor_rescued(obj.target) else 0
		QuestObjective.RESEARCH:
			return 1 if _is_research_done(obj.target) else 0
		QuestObjective.ROLE:
			return _role_count(obj.target)
		QuestObjective.SURVIVE_NIGHTS:
			return maxi(DayNightManager.day - 1, 0) if obj.target == QuestObjective.TOTAL else -1
	return -1

func _role_count(role: String) -> int:
	if not is_inside_tree():
		return 0
	var n := 0
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		if u is Unit and u.is_alive() and u.role == StringName(role):
			n += 1
	return n

func _is_survivor_rescued(survivor_id: String) -> bool:
	if not is_inside_tree():
		return false
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um == null:
		return false
	var ids: Variant = um.get("rescued_ids")
	return ids is Array and (ids as Array).has(survivor_id)

## N'nin araştırma düğümü (grup "research_manager", is_completed(id)) varsa ondan okur.
func _is_research_done(research_id: String) -> bool:
	if not is_inside_tree():
		return false
	var rm := get_tree().get_first_node_in_group(&"research_manager")
	if rm != null and rm.has_method("is_completed"):
		return bool(rm.call("is_completed", StringName(research_id)))
	return false

func _max_building_level(building_id: String) -> int:
	if not is_inside_tree():
		return 0
	var best := 0
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if b is Building and not b.is_queued_for_deletion() and b.data != null and b.data.id == building_id:
			var lv: Variant = b.get("level")
			best = maxi(best, int(lv) if lv != null else 1)
	return best

## Etkin hedefi verilen türde olan görevler.
func _active_with(type: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for e in _active.duplicate():
		var obj := _objective(e.id)
		if obj != null and StringName(obj.type) == type:
			out.append(e.id)
	return out

# --- Olaylar ---
func _on_resource_changed(_type: StringName, _amount: int) -> void:
	for qid in _active_with(QuestObjective.COLLECT):
		_refresh(qid)

func _on_survivor_rescued(_unit: Node) -> void:
	for qid in _active_with(QuestObjective.RESCUE):
		var obj := _objective(qid)
		if obj.target == "":
			_add_progress(qid, 1)
		else:
			_refresh(qid)

func _on_building_changed(_b: Node) -> void:
	for qid in _active_with(QuestObjective.BUILD):
		_refresh(qid)

func _on_building_upgraded(building: Node, level: int) -> void:
	for qid in _active_with(QuestObjective.UPGRADE):
		var obj := _objective(qid)
		var i := _index_of(qid)
		if building is Building and building.data != null and building.data.id == obj.target and level > int(_active[i].progress):
			_active[i].progress = mini(level, obj.goal())
			_emit_progress(qid)
		_refresh(qid)

func _on_region_entered(region: Node) -> void:
	for qid in _active_with(QuestObjective.REACH_REGION):
		if region is Region and String(region.id) == _objective(qid).target:
			_add_progress(qid, 1)

func _on_region_unlocked(_region: Node) -> void:
	for qid in _active_with(QuestObjective.UNLOCK_REGION):
		_refresh(qid)

func _on_document_found(_document_id: StringName) -> void:
	for qid in _active_with(QuestObjective.FIND_DOCUMENT):
		_refresh(qid)

func _on_day_started(day: int) -> void:
	_trip.day_started(get_tree())
	for qid in _active_with(QuestObjective.SURVIVE_NIGHTS):
		if _objective(qid).target == QuestObjective.TOTAL:
			_add_progress(qid, day - 1 - int(progress(qid).progress))
		else:
			_add_progress(qid, 1)

func _on_population_changed(_counts: Dictionary) -> void:
	for qid in _active_with(QuestObjective.ROLE):
		_refresh(qid)

func _on_flag_set(flag: StringName) -> void:
	for e in _active.duplicate():
		var q := get_quest(e.id)
		if q != null and q.fail_flag != "" and StringName(q.fail_flag) == flag:
			fail(e.id)
	for qid in _active_with(QuestObjective.FLAG):
		_refresh(qid)
	_try_auto_start()

func _on_chapter_changed(_chapter: int) -> void:
	_try_auto_start()

func _on_zombie_died(zombie: Node) -> void:
	var type_id := ""
	var stats: Variant = zombie.get("stats") if zombie != null else null
	if stats is Resource:
		type_id = String((stats as Resource).get("id"))
	for qid in _active_with(QuestObjective.KILL):
		var obj := _objective(qid)
		if obj.target == "" or obj.target == type_id:
			_add_progress(qid, 1)

func _on_research_completed(research_id: StringName) -> void:
	for qid in _active_with(QuestObjective.RESEARCH):
		if _objective(qid).target == String(research_id):
			_add_progress(qid, 1)

func _on_dialogue_finished(dialogue_id: StringName, choice: int) -> void:
	for qid in _active_with(QuestObjective.DIALOGUE_CHOICE):
		var obj := _objective(qid)
		if obj.dialogue_id() != dialogue_id:
			continue
		if obj.choice_key != "" and choice >= 0:
			StoryState.set_choice(StringName(obj.choice_key), obj.choice_value(choice))
		if obj.choice < 0 or obj.choice == choice:
			_add_progress(qid, 1)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "quests"

func get_save_data() -> Dictionary:
	var active: Array = []
	for e in _active:
		active.append({"id": String(e.id), "objective": int(e.objective), "progress": int(e.progress)})
	return {
		"active": active,
		"completed": _to_strings(_completed),
		"failed": _to_strings(_failed),
		"documents": _to_strings(_documents),
		"trip": _trip.get_save_data(),
	}

func load_save_data(data: Dictionary) -> void:
	_active.clear()
	_completed.clear()
	_failed.clear()
	_documents.clear()
	for e in data.get("active", []):
		if e is Dictionary and _registry.has(StringName(String(e.get("id", "")))):
			_active.append({"id": StringName(String(e.id)), "objective": int(e.get("objective", 0)), "progress": int(e.get("progress", 0))})
	for id in data.get("completed", []):
		_completed.append(StringName(String(id)))
	for id in data.get("failed", []):
		_failed.append(StringName(String(id)))
	for id in data.get("documents", []):
		_documents.append(StringName(String(id)))
	_trip = DayTrip.new()
	var trip: Variant = data.get("trip", {})
	if trip is Dictionary:
		_trip.load_save_data(trip)
	NightPrep.reset()
	_begun = true
	# Bekleyen karar diyaloğu varsa yeniden iste; durum tabanlı hedefleri yokla; yeni görevleri aç.
	for e in _active.duplicate():
		var obj := _objective(e.id)
		if obj != null and obj.dialogue:
			EventBus.dialogue_requested.emit(obj.dialogue)
		_refresh(e.id)
	_try_auto_start()

static func _to_strings(list: Array) -> Array[String]:
	var out: Array[String] = []
	for x in list:
		out.append(String(x))
	return out
