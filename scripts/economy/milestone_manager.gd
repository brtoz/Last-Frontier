class_name MilestoneManager
extends Node
## Kilometre taşı bonusları (KARARLAR 115). Karargâh `MilestoneSet.hq_levels` seviyelerine çıkınca ve dış duvar
## halkası tamamlanınca birer seçim hakkı doğar (`from_day`'den önce ulaşılan taşın hakkı o günün sabahında); Karargâh'ın yanındaki panoda (`MilestonePoint`) önerilen üç
## bonustan biri seçilir. Seçim oyunu durdurmaz, beklerken hiçbir şeyi kilitlemez ve kayda girer.
## Seçilen bonusların etkileri `TechManager` çarpan kaynağı olarak okunur (araştırma çarpanlarıyla çarpılır).
## Taşlar olaydan değil durumdan bulunur: bu sistemden önceki kayıt yüklenince ulaşılmış taşların hakkı da doğar.
## Kayıt kimliği `milestones`.

const GROUP := &"milestone_manager"
const DATA_PATH := "res://data/milestones/bonuses.tres"
const OUTER := &"outer"
const WALL_ID := &"wall"
## Durum bu aralıkla (sn) da denetlenir: olay yaymayan yollar (yükleme, anında kurulum) kaçmasın.
const SCAN_SEC := 1.0

@export var data: MilestoneSet

## Ulaşılan taşlar, seçim bekleyen taşlar (ilk beklenen öndedir), seçilen bonuslar ve şimdiki öneri.
var _reached: Array[StringName] = []
var _pending: Array[StringName] = []
var _taken: Array[StringName] = []
var _offer: Array[StringName] = []
var _scan_left := 0.0

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	if data == null:
		data = load(DATA_PATH) as MilestoneSet if ResourceLoader.exists(DATA_PATH) else MilestoneSet.new()
	TechManager.register_source(self)
	EventBus.building_completed.connect(func(_b: Node) -> void: scan.call_deferred())
	EventBus.building_upgraded.connect(func(_b: Node, _l: int) -> void: scan.call_deferred())

static func find(tree: SceneTree) -> MilestoneManager:
	return tree.get_first_node_in_group(GROUP) as MilestoneManager if tree != null else null

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = SCAN_SEC
		scan()

static func hq_milestone(level: int) -> StringName:
	return StringName("hq%d" % level)

## Ulaşılmış ama kaydedilmemiş taşları bulur; her biri bir seçim hakkı doğurur.
func scan() -> void:
	if not is_inside_tree() or SaveManager.is_loading() or DayNightManager.day < data.from_day:
		return
	var hq := Headquarters.current_level(get_tree())
	for lv in data.hq_levels:
		if hq >= lv:
			_reach(hq_milestone(lv))
	if data.outer_ring and is_outer_ring_built(get_tree()):
		_reach(OUTER)

func _reach(milestone: StringName) -> void:
	if _reached.has(milestone):
		return
	_reached.append(milestone)
	if _next_offer().is_empty():
		return
	_pending.append(milestone)
	if _offer.is_empty():
		_offer = _next_offer()
	EventBus.milestone_reached.emit(milestone)

## İki yanda da Karargâh'tan en uzaktaki duvar noktası kurulu mu (her yanda en az iki duvar noktası olmalı).
static func is_outer_ring_built(tree: SceneTree) -> bool:
	var hq := SettlementBounds.headquarters(tree)
	if hq == null:
		return false
	var hq_x := hq.global_position.x
	var far: Array[BuildSite] = [null, null]
	var count := [0, 0]
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.building_data == null or s.building_data.id != WALL_ID:
			continue
		var i := 0 if s.global_position.x < hq_x else 1
		count[i] += 1
		if far[i] == null or absf(s.global_position.x - hq_x) > absf(far[i].global_position.x - hq_x):
			far[i] = s
	return count[0] >= 2 and count[1] >= 2 and far[0].state == BuildSite.State.BUILT and far[1].state == BuildSite.State.BUILT

## Henüz seçilmemiş ilk `offer_count` bonus.
func _next_offer() -> Array[StringName]:
	var out: Array[StringName] = []
	for b in data.bonuses:
		if b != null and not _taken.has(b.id) and out.size() < data.offer_count:
			out.append(b.id)
	return out

# --- Sorgular ---
func has_pending() -> bool:
	return not _pending.is_empty() and not _offer.is_empty()

func pending_count() -> int:
	return _pending.size() if has_pending() else 0

## Seçim bekleyen ilk taş (yoksa &"").
func pending_milestone() -> StringName:
	return _pending[0] if has_pending() else &""

## Şimdi önerilen bonuslar (seçim beklemiyorsa boş).
func offer() -> Array[MilestoneBonus]:
	var out: Array[MilestoneBonus] = []
	if has_pending():
		for id in _offer:
			var b := data.find(id)
			if b != null:
				out.append(b)
	return out

func taken() -> Array[StringName]:
	return _taken.duplicate()

func reached() -> Array[StringName]:
	return _reached.duplicate()

## TechManager çarpan kaynağı: seçilen bonusların çarpımı.
func source_modifier(key: StringName) -> float:
	var m := 1.0
	for id in _taken:
		var b := data.find(id)
		if b != null:
			m *= float(b.effects.get(key, 1.0))
	return m

# --- Seçim ---
## Önerilen bonuslardan birini seçer. Öneride yoksa ya da seçim beklemiyorsa false.
func choose(id: StringName) -> bool:
	if not has_pending() or not _offer.has(id) or data.find(id) == null:
		return false
	_taken.append(id)
	_pending.pop_front()
	_offer = _next_offer() if not _pending.is_empty() else ([] as Array[StringName])
	TechManager.notify_changed(data.find(id).effects.keys())
	EventBus.milestone_bonus_chosen.emit(id)
	SaveManager.request_autosave(true)
	return true

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "milestones"

func get_save_data() -> Dictionary:
	var s := func(list: Array[StringName]) -> Array: return list.map(func(v: StringName) -> String: return String(v))
	return {"reached": s.call(_reached), "pending": s.call(_pending), "taken": s.call(_taken), "offer": s.call(_offer)}

func load_save_data(d: Dictionary) -> void:
	var before := _effect_keys()
	_reached = _names(d.get("reached", []))
	_pending = _names(d.get("pending", []))
	_taken.clear()
	for id in _names(d.get("taken", [])):
		if data.find(id) != null and not _taken.has(id):
			_taken.append(id)
	_offer.clear()
	for id in _names(d.get("offer", [])):
		if data.find(id) != null and not _taken.has(id):
			_offer.append(id)
	# Veri değiştiyse (bonus silindi) öneri yeniden kurulur; önerilecek bonus kalmadıysa bekleyen hak düşer.
	if not _pending.is_empty() and _offer.is_empty():
		_offer = _next_offer()
	if _offer.is_empty():
		_pending.clear()
	var keys := _effect_keys()
	for k in before:
		if not keys.has(k):
			keys.append(k)
	TechManager.notify_changed(keys)

func _effect_keys() -> Array:
	var out: Array = []
	for id in _taken:
		for k in data.find(id).effects:
			if not out.has(k):
				out.append(k)
	return out

static func _names(list: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if list is Array:
		for v: Variant in list:
			out.append(StringName(String(v)))
	return out
