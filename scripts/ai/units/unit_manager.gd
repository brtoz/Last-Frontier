class_name UnitManager
extends Node
## Birlik yöneticisi (D). Sahne: scenes/systems/unit_manager.tscn → test_map `Systems/UnitManager`.
## `unit_manager` grubunda; E onu get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) ile bulur.
##
## Sözleşme (docs/MIMARI.md → Birlik yönetimi sözleşmesi):
##   get_counts() -> Dictionary, get_units(role) -> Array,
##   change_role(from, to) -> bool, can_change_role(from, to) -> bool
## Sinyaller (EventBus): unit_spawned, unit_died, unit_role_changed, population_changed, survivor_rescued.
## Ayrıca: başlangıç birliklerini doğurur, kurtarmayı yürütür, askerlere gece savunma noktası dağıtır
## ve `saveable` olarak birlikleri ve kurtarılmış hayatta kalanları kaydeder.

const UNIT_SCENE := preload("res://scenes/units/unit.tscn")
## MVP'de yönetilebilen roller (doktor/mühendis MVP sonrası).
const ROLES: Array[StringName] = [Const.ROLE_WORKER, Const.ROLE_SOLDIER]

@export var setup: UnitSetup
@export var unit_stats: UnitStats
## false: başlangıç birlikleri doğmaz (testler için).
@export var spawn_start_units := true

## Birliklerin ekleneceği düğüm. Boşsa ../../Units, o da yoksa üst düğüm.
var unit_container: Node = null
## Kurtarılmış hayatta kalanların kimlikleri (Survivor.get_survivor_id()).
var rescued_ids: Array[String] = []

var _rng := RandomNumberGenerator.new()
var _defense_dirty := true
## Tek asker kararı (KARARLAR #8): kaç saniyede bir saldırılan yan yeniden seçilir.
const SOLO_REEVALUATE_SEC := 0.5
var _solo_timer := 0.0
## Tek askerin şu an savunduğu yan: 0 merkez, -1 sol, +1 sağ.
var solo_side := 0.0
## Kayıt yüklendiyse başlangıç birlikleri doğmaz.
var _loaded := false

func _ready() -> void:
	add_to_group(Const.GROUP_UNIT_MANAGER)
	add_to_group(Const.GROUP_SAVEABLE)
	if setup == null:
		setup = UnitSetup.new()
	if unit_stats == null:
		unit_stats = UnitStats.new()
	if unit_container == null:
		unit_container = get_node_or_null("../../Units")
		if unit_container == null:
			unit_container = get_parent()
	EventBus.unit_spawned.connect(_on_population_event)
	EventBus.unit_died.connect(_on_population_event)
	EventBus.unit_role_changed.connect(_on_role_changed)
	EventBus.night_started.connect(_on_phase_changed)
	EventBus.day_started.connect(_on_phase_changed)
	EventBus.building_completed.connect(_on_building_event)
	EventBus.building_destroyed.connect(_on_building_event)
	if spawn_start_units:
		_spawn_start_units.call_deferred()

func _process(delta: float) -> void:
	if _defense_dirty:
		_defense_dirty = false
		assign_defense()
	_solo_timer -= delta
	if _solo_timer <= 0.0:
		_solo_timer = SOLO_REEVALUATE_SEC
		_update_solo_soldier()

# --- Sözleşme API'si ---
## Rol başına canlı birlik sayısı, ör. {&"worker": 2, &"soldier": 1}. MVP rolleri hep vardır.
func get_counts() -> Dictionary:
	var counts := {}
	for r in ROLES:
		counts[r] = 0
	for u in get_units():
		counts[u.role] = int(counts.get(u.role, 0)) + 1
	return counts

## Canlı birlikler; `role` boşsa hepsi.
func get_units(role: StringName = &"") -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		var u := n as Unit
		if u != null and u.is_alive() and (role == &"" or u.role == role):
			out.append(u)
	return out

func can_change_role(from_role: StringName, to_role: StringName) -> bool:
	if from_role == to_role or not ROLES.has(from_role) or not ROLES.has(to_role):
		return false
	return _pick_for_change(from_role) != null

## `from_role` rolündeki bir birliği `to_role` yapar. Olmadıysa false.
func change_role(from_role: StringName, to_role: StringName) -> bool:
	if not can_change_role(from_role, to_role):
		return false
	_pick_for_change(from_role).set_role(to_role)
	return true

# --- Doğurma ve kurtarma ---
## Yeni birlik doğurur. health < 0: tam can. announce: unit_spawned yayılsın mı.
func spawn_unit(role: StringName, pos: Vector2, health := -1.0, announce := true) -> Unit:
	var u := UNIT_SCENE.instantiate() as Unit
	u.stats = unit_stats
	u.role = role
	u.settlement_x = setup.settlement_x
	u.home_offset = _rng.randf_range(-setup.home_spread, setup.home_spread)
	unit_container.add_child(u, true)
	u.global_position = pos
	if health >= 0.0:
		u.health.set_health(health)
	if announce:
		EventBus.unit_spawned.emit(u)
	return u

## Hayatta kalanı işçi olarak yerleşime katar. Zaten kurtarıldıysa null.
func rescue(survivor: Survivor) -> Unit:
	if survivor == null or survivor.rescued:
		return null
	survivor.set_rescued(true)
	var id := survivor.get_survivor_id()
	if not rescued_ids.has(id):
		rescued_ids.append(id)
	var u := spawn_unit(Const.ROLE_WORKER, Vector2(survivor.global_position.x, 0.0))
	EventBus.survivor_rescued.emit(u)
	return u

func _spawn_start_units() -> void:
	if _loaded:
		return
	var roles: Array[StringName] = []
	for i in setup.start_workers:
		roles.append(Const.ROLE_WORKER)
	for i in setup.start_soldiers:
		roles.append(Const.ROLE_SOLDIER)
	var n := roles.size()
	for i in n:
		var x := setup.settlement_x + (float(i) - float(n - 1) * 0.5) * setup.start_spacing
		spawn_unit(roles[i], Vector2(x, 0.0))

## Rol değişiminde seçilecek birlik: işçiden önce işsiz olan, askerden önce savaşmayan;
## eşitlikte merkeze en yakın.
func _pick_for_change(from_role: StringName) -> Unit:
	var best: Unit = null
	var best_score := INF
	for u: Unit in get_units(from_role):
		var busy := u.job != null or u.state == Unit.State.FIGHTING
		var score := absf(u.global_position.x - setup.settlement_x) + (100000.0 if busy else 0.0)
		if score < best_score:
			best = u
			best_score = score
	return best

# --- Savunma dağılımı ---
## Askerleri iki yana dengeli dağıtır (sol: ceil(n/2), sağ: floor(n/2)). Her yanda önce o yandaki
## kulelerin DefendPoint'i (kule başına `tower_capacity`), sonra duvarın iç tarafı kullanılır.
func assign_defense() -> void:
	var soldiers := get_units(Const.ROLE_SOLDIER)
	if soldiers.is_empty():
		return
	if soldiers.size() == 1:
		_apply_solo(soldiers[0], solo_side)
		return
	soldiers.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.x < b.global_position.x)
	var n_left := ceili(soldiers.size() / 2.0)
	var left := soldiers.slice(0, n_left)
	var right := soldiers.slice(n_left)
	right.reverse()  # en sağdaki en dış noktaya
	_assign_side(left, -1.0)
	_assign_side(right, 1.0)

## Tek asker (KARARLAR #8): gece merkezde bekler, zombi yaklaşan yana geçer; o yanın duvarının
## iç tarafına kadar gidebilir. Gündüz ve zombi yokken merkez.
func _update_solo_soldier() -> void:
	var soldiers := get_units(Const.ROLE_SOLDIER)
	if soldiers.size() != 1:
		solo_side = 0.0
		return
	var side := threatened_side() if DayNightManager.is_night() else 0.0
	if side != solo_side:
		solo_side = side
		_apply_solo(soldiers[0], side)

## Merkeze en yakın canlı zombinin yanı (-1 sol, +1 sağ); zombi yoksa 0.
func threatened_side() -> float:
	var best := INF
	var side := 0.0
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		if not Targeting.is_alive(z):
			continue
		var dx: float = (z as Node2D).global_position.x - setup.settlement_x
		if absf(dx) < best:
			best = absf(dx)
			side = signf(dx)
	return side

func _apply_solo(u: Unit, side: float) -> void:
	if side == 0.0:
		u.defend_x = setup.settlement_x
		u.front_x = NAN
	else:
		u.defend_x = wall_inner_x(side)
		u.front_x = u.defend_x

func _assign_side(soldiers: Array, side: float) -> void:
	var front := wall_inner_x(side)
	var points: Array[Vector2] = []  # x: konum, y: kapasite
	for t in _towers_on_side(side):
		points.append(Vector2(t.get_defend_position().x, setup.tower_capacity))
	points.append(Vector2(front, INF))
	var idx := 0
	var used := 0
	for u: Unit in soldiers:
		while used >= points[idx].y:
			idx += 1
			used = 0
		u.defend_x = points[idx].x - side * used * setup.defend_spacing
		u.front_x = front
		used += 1

## Bir yandaki (side: -1 sol, +1 sağ) savunma hattı: en dıştaki duvarın iç tarafı. Duvar yoksa o yandaki
## duvar inşa noktası, o da yoksa merkezden `fallback_defend_offset` uzaklık.
func wall_inner_x(side: float) -> float:
	var wall_x := NAN
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		var bld := b as Building
		if bld == null or bld.is_queued_for_deletion() or bld.data == null or bld.data.id != setup.wall_id:
			continue
		wall_x = _outer(wall_x, bld.global_position.x, side)
	if is_nan(wall_x):
		for s in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
			var site := s as BuildSite
			if site and site.building_data and site.building_data.id == setup.wall_id:
				wall_x = _outer(wall_x, site.global_position.x, side)
	if is_nan(wall_x):
		return setup.settlement_x + side * setup.fallback_defend_offset
	return wall_x - side * setup.wall_inset

## x, `side` yanındaysa ve şimdikinden daha dıştaysa onu döndürür.
func _outer(current: float, x: float, side: float) -> float:
	if signf(x - setup.settlement_x) != side:
		return current
	if is_nan(current) or (x - current) * side > 0.0:
		return x
	return current

## O yandaki kuleler, merkezden dışa doğru sıralı.
func _towers_on_side(side: float) -> Array[Watchtower]:
	var out: Array[Watchtower] = []
	for t in Watchtower.all(get_tree()):
		if signf(t.get_defend_position().x - setup.settlement_x) == side:
			out.append(t)
	out.sort_custom(func(a: Watchtower, b: Watchtower) -> bool:
		return absf(a.get_defend_position().x) < absf(b.get_defend_position().x))
	return out

# --- Olaylar ---
func _on_population_event(_unit: Node) -> void:
	_defense_dirty = true
	EventBus.population_changed.emit(get_counts())

func _on_role_changed(unit: Node, _role: StringName) -> void:
	_on_population_event(unit)

func _on_phase_changed(_day: int) -> void:
	_defense_dirty = true

func _on_building_event(_b: Node) -> void:
	_defense_dirty = true

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "unit_manager"

func get_save_data() -> Dictionary:
	var units: Array = []
	for u: Unit in get_units():
		units.append({
			"role": String(u.role),
			"x": u.global_position.x,
			"y": u.global_position.y,
			"health": u.health.health,
		})
	return {"units": units, "rescued": rescued_ids.duplicate()}

## Var olan birlikleri sinyalsiz kaldırır, kayıttakileri doğurur. Birden çok kez çağrılabilir.
func load_save_data(data: Dictionary) -> void:
	_loaded = true
	for u: Unit in get_units():
		u.remove_silently()
	rescued_ids.clear()
	for id in data.get("rescued", []):
		rescued_ids.append(String(id))
	for s in Survivor.all(get_tree()):
		s.set_rescued(rescued_ids.has(s.get_survivor_id()))
	for d in data.get("units", []):
		var role := StringName(String(d.get("role", Const.ROLE_WORKER)))
		if not ROLES.has(role):
			role = Const.ROLE_WORKER
		var hp := float(d.get("health", unit_stats.max_health))
		if hp <= 0.0:
			continue
		var pos := Vector2(float(d.get("x", setup.settlement_x)), float(d.get("y", 0.0)))
		spawn_unit(role, pos, hp, false)
	_defense_dirty = true
	EventBus.population_changed.emit(get_counts())
