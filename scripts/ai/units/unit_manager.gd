class_name UnitManager
extends Node
## Birlik yöneticisi (D). Sahne: scenes/systems/unit_manager.tscn → test_map `Systems/UnitManager`.
## `unit_manager` grubunda; E onu get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) ile bulur.
##
## Sözleşme (docs/MIMARI.md → Birlik yönetimi sözleşmesi):
##   get_counts() -> Dictionary, get_units(role) -> Array,
##   change_role(from, to) -> bool, can_change_role(from, to) -> bool
## Sinyaller (EventBus): unit_spawned, unit_died, unit_role_changed, population_changed, survivor_rescued.
## Ayrıca: başlangıç birliklerini doğurur, kurtarmayı yürütür, askerlere gece savunma noktası dağıtır,
## doktorlara hasta verir, yaralıların bakım noktasını (Hastane / merkez) bulur, açlığı uygular
## (`food_distributed`) ve `saveable` olarak birlikleri ve kurtarılmış hayatta kalanları kaydeder.
## Alt düğüm `RepairManager` hasarlı binalar için onarım işi ilan eder; `MoraleEvents` moral olaylarını
## `Settlement`'e bağlar (A1).
## A1: enfeksiyon zarı (`roll_infection`, `seed_infection`), gün doğumunda enfeksiyonun ilerlemesi ve
## gece savaşan askerlerin dinlenmesi, `get_infected()`.
## 1b: asker emri (`toggle_order`, `rally`, `hold_here`, `escorts`); emirli asker yan dağılımına girmez.
## Aşama 3: canı biten birliğin sonucu (`loss_of`), düşen silahlar (`drop_weapon`, `weapons`, `take_weapon`) ve kampa
## kaçış (`send_to_camp`); yerdeki silahlar birliklerle birlikte kaydedilir (KARARLAR 109).
## Aşama 4: gündüz, emirsiz askerlerin bir bölümü duvarın dışında toplanan yığınlara eşlik eder (`_update_guards`, KARARLAR 114).
## Aşama 2: Topla köylüleri de kısa süre peşe takar (`called`); bedeli ödenen işe `send_workers` köylü yollar.

const UNIT_SCENE := preload("res://scenes/units/unit.tscn")
const WEAPON_SCENE := preload("res://scenes/units/dropped_weapon.tscn")
const INFECTION_PATH := Unit.INFECTION_PATH
## Yönetilen roller (GDD 6). Sayılarda hepsi her zaman vardır.
const ROLES: Array[StringName] = [Const.ROLE_WORKER, Const.ROLE_SOLDIER, Const.ROLE_DOCTOR, Const.ROLE_ENGINEER]
## İzin verilen rol dönüşümleri: işçi ↔ asker serbest. İşçi → mühendis yalnız Mühendislik Atölyesi
## kuruluyken ve tek yönlü (KARARLAR 33: Kemal ölürse hikâye kilitlenmesin). Doktor ve mühendis başka
## role çevrilmez (uzmanlık kaybolmasın).
const ROLE_CHANGES := {
	Const.ROLE_WORKER: [Const.ROLE_SOLDIER, Const.ROLE_ENGINEER],
	Const.ROLE_SOLDIER: [Const.ROLE_WORKER],
}
## I'nin Hastanesi (`Hospital`, grup `hospitals`): doktor noktası `get_doctor_position()` / "DoctorPoint",
## yaralı yatağı `get_bed_position()` / "BedPoint". Bulunamazsa bina konumu.
const DOCTOR_POINT_METHODS: Array[StringName] = [&"get_doctor_position"]
const DOCTOR_POINT_NODES: Array[String] = ["DoctorPoint"]
const BED_POINT_METHODS: Array[StringName] = [&"get_bed_position", &"get_doctor_position"]
const BED_POINT_NODES: Array[String] = ["BedPoint", "DoctorPoint"]

@export var setup: UnitSetup
@export var unit_stats: UnitStats
@export var infection_config: InfectionConfig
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
## Sıradaki katılım numarası (açlıkta "en son katılanlar" seçimi için).
var _next_join := 0
## İlaçsız enfekte, bakım sırasında bu kadar (px) daha uzaktaymış gibi sayılır.
const SLOW_PATIENT_PX := 100000.0

## Gündüz eşlik: yığın → köylünün son görüldüğü an (`_guard_time`, oyun sn). `_guard_clock` >= 0 ise testin verdiği saat.
var _pile_seen := {}
var _guard_time := 0.0
var _guard_clock := -1.0

## Enfeksiyon zarı (testlerde `seed_infection` ile deterministik).
var _infection_rng := RandomNumberGenerator.new()
## Enfeksiyon ve dinlenme için son işlenen gün (aynı gün doğumu iki kez sayılmasın; yüklemede kurulur).
var _last_day := 1

func _ready() -> void:
	add_to_group(Const.GROUP_UNIT_MANAGER)
	add_to_group(Const.GROUP_SAVEABLE)
	if setup == null:
		setup = UnitSetup.new()
	if unit_stats == null:
		unit_stats = UnitStats.new()
	if infection_config == null and ResourceLoader.exists(INFECTION_PATH):
		infection_config = load(INFECTION_PATH) as InfectionConfig
	if infection_config == null:
		infection_config = InfectionConfig.new()
	_infection_rng.randomize()
	_last_day = DayNightManager.day
	if unit_container == null:
		unit_container = get_node_or_null("../../Units")
		if unit_container == null:
			unit_container = get_parent()
	EventBus.unit_spawned.connect(_on_population_event)
	EventBus.unit_died.connect(_on_population_event)
	EventBus.unit_fled.connect(_on_population_event)
	EventBus.unit_role_changed.connect(_on_role_changed)
	EventBus.night_started.connect(_on_phase_changed)
	EventBus.day_started.connect(_on_phase_changed)
	EventBus.building_completed.connect(_on_building_event)
	EventBus.building_destroyed.connect(_on_building_event)
	EventBus.unit_orders_changed.connect(_on_orders_changed)
	EventBus.unit_injured.connect(_on_injury_event)
	EventBus.unit_healed.connect(_on_injury_event)
	EventBus.unit_infected.connect(_on_injury_event)
	EventBus.unit_cured.connect(_on_injury_event)
	EventBus.day_started.connect(_on_day_started)
	EventBus.food_distributed.connect(_on_food_distributed)
	if spawn_start_units:
		_spawn_start_units.call_deferred()

func _process(delta: float) -> void:
	if _defense_dirty:
		_defense_dirty = false
		assign_defense()
	_solo_timer -= delta
	_guard_time += delta
	_care_threat_left -= delta
	if _solo_timer <= 0.0:
		_solo_timer = SOLO_REEVALUATE_SEC
		_update_solo_soldier()
		_update_intercepts()
		_update_guards()

# --- Sözleşme API'si ---
## Rol başına canlı birlik sayısı, ör. {&"worker": 2, &"soldier": 1, &"doctor": 0, &"engineer": 0}.
## Dört rol hep vardır; yaralılar kendi rollerinde sayılır.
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
	return role_change_block(from_role, to_role) == &""

## Rol değişimini engelleyen neden (tezgâh istemi buradan yazar):
##   &"" engel yok · &"invalid" izinsiz dönüşüm · &"building" gereken bina yok · &"barracks" ilk askerden
##   sonrası için Kışla gerekli · &"last_worker" geriye işçi kalmaz · &"no_unit" uygun birlik yok (yaralı ya da
##   enfekte işçi askıya çağrılmaz: iyileşene kadar gelemez, ödenen bedel bekler).
func role_change_block(from_role: StringName, to_role: StringName) -> StringName:
	if from_role == to_role or not ROLES.has(from_role) or not ROLES.has(to_role):
		return &"invalid"
	if not (ROLE_CHANGES.get(from_role, []) as Array).has(to_role):
		return &"invalid"
	if to_role == Const.ROLE_ENGINEER and not has_building(ENGINEER_TRAINING_BUILDING):
		return &"building"
	# Son işçi korunur: işçisi kalmayan yerleşim ne inşa edebilir ne kaynak toplayabilir.
	if from_role == Const.ROLE_WORKER and _count_expected(Const.ROLE_WORKER) == 1:
		return &"last_worker"
	if _pick_for_change(from_role, from_role == Const.ROLE_WORKER) == null:
		return &"no_unit"
	# A2: işçi askere Kışla kuruluyken çevrilir (Kışla noktası olmayan sahnede şart yok). Aşama 1a: yerleşimde
	# asker yokken kurulu Karargâh yeter.
	if to_role == Const.ROLE_SOLDIER and not Barracks.soldier_training_allowed(get_tree()) \
			and (_count_expected(Const.ROLE_SOLDIER) > 0 or SettlementBounds.headquarters(get_tree()) == null):
		return &"barracks"
	return &""

## Bu roldeki birlik sayısı; tezgâha yürüyenler varacakları rolde sayılır.
func _count_expected(role: StringName) -> int:
	var n := 0
	for u: Unit in get_units():
		if (u.pending_role if u.has_pending_role() else u.role) == role:
			n += 1
	return n

## Bu rolde sağ biri var mı (tezgâha yürüyen de sayılır).
func expects_role(role: StringName) -> bool:
	return _count_expected(role) > 0

## Mühendis yetiştirmek için gereken bina (BuildingData.id).
const ENGINEER_TRAINING_BUILDING := &"engineering_workshop"

## Bu kimlikte kurulu (yıkılmamış) bir bina var mı.
func has_building(building_id: StringName) -> bool:
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		var d = b.get("data")
		if d != null and StringName(d.id) == building_id:
			return true
	return false

## `from_role` rolündeki bir birliği `to_role` yapar. Olmadıysa false.
func change_role(from_role: StringName, to_role: StringName) -> bool:
	if not can_change_role(from_role, to_role):
		return false
	_pick_for_change(from_role, from_role == Const.ROLE_WORKER).set_role(to_role)
	return true

## Rol tezgâhı: `from_role` rolündeki bir birliği `x`'teki tezgâha çağırır; birlik varınca `to_role` olur.
func send_to_stand(from_role: StringName, to_role: StringName, x: float) -> Unit:
	if not can_change_role(from_role, to_role):
		return null
	var u := _pick_for_change(from_role, from_role == Const.ROLE_WORKER)
	u.summon_for_role(to_role, x)
	return u

# --- Doğurma ve kurtarma ---
## Yeni birlik doğurur. health < 0: tam can. announce: unit_spawned yayılsın mı.
func spawn_unit(role: StringName, pos: Vector2, health := -1.0, announce := true) -> Unit:
	var u := UNIT_SCENE.instantiate() as Unit
	u.stats = unit_stats
	u.role = role
	u.settlement_x = setup.settlement_x
	u.home_offset = _rng.randf_range(-setup.home_spread, setup.home_spread)
	u.manager = self
	u.infection = infection_config
	u.join_index = _next_join
	_next_join += 1
	unit_container.add_child(u, true)
	u.global_position = pos
	if health >= 0.0:
		u.silent = not announce
		u.health.set_health(health)
		u.silent = false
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
	var u := spawn_unit(survivor.role, Vector2(survivor.global_position.x, 0.0))
	u.returned = survivor.returning
	EventBus.survivor_rescued.emit(u)
	GainMarker.show_person(u)
	return u

## Keşifte bulunan kişiyi, yerleşimde yer yokken yerleşimin kampına yollar (KARARLAR 114): kişi yitmez, kampta kendi
## rolüyle bekler ve yer açılınca oradan işe alınır. Nüfus değişmez. Olmadıysa false.
func send_found_to_camp(survivor: Survivor) -> bool:
	if survivor == null or not survivor.can_send_to_camp():
		return false
	var camp := SurvivorCamp.refuge_for(get_tree(), survivor.global_position.x)
	survivor.set_rescued(true)
	var id := survivor.get_survivor_id()
	if not rescued_ids.has(id):
		rescued_ids.append(id)
	camp.take_found(survivor.role)
	EventBus.survivor_sent_to_camp.emit(survivor)
	return true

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

## Rol değişiminde seçilecek birlik: önce liderin peşindeki köylü, sonra işçiden işsiz olan, askerden önce savaşmayan, yaralı en son;
## eşitlikte merkeze en yakın.
## `fit_only`: yaralı ve enfekte sayılmaz.
func _pick_for_change(from_role: StringName, fit_only := false) -> Unit:
	var best: Unit = null
	var best_score := INF
	for u: Unit in get_units(from_role):
		if u.has_pending_role() or (fit_only and u.needs_care()):  # zaten bir tezgâha yürüyor
			continue
		var busy := u.job != null or u.state == Unit.State.FIGHTING
		var score := absf(u.global_position.x - setup.settlement_x) + (100000.0 if busy else 0.0) \
				+ (1000000.0 if u.needs_care() else 0.0) - (100000.0 if u.is_called() else 0.0)
		if score < best_score:
			best = u
			best_score = score
	return best

# --- Savunma dağılımı ---
## Askerleri iki yana dengeli dağıtır (sol: ceil(n/2), sağ: floor(n/2)). Her yanda önce sınırı vurabilen
## kulelerin DefendPoint'i (kule başına `tower_capacity`), sonra duvarın iç tarafı kullanılır. Dış duvar
## kurulunca yakın halkada kalan kule savunma noktası sayılmaz: askerler dış duvara gider.
## Emirli askere dokunulmaz; bir yanın hattını tutan mevzi o yanın askeri sayılır, emirsizler öbür yanı doldurur.
func assign_defense() -> void:
	var soldiers := _free_soldiers()
	if soldiers.is_empty():
		return
	var held := _held_sides()
	if soldiers.size() == 1 and held == Vector2i.ZERO:
		_apply_solo(soldiers[0], solo_side)
		return
	soldiers.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.x < b.global_position.x)
	var n_left := clampi(ceili((soldiers.size() + held.x + held.y) / 2.0) - held.x, 0, soldiers.size())
	var left := soldiers.slice(0, n_left)
	var right := soldiers.slice(n_left)
	right.reverse()  # en sağdaki en dış noktaya
	_assign_side(left, -1.0)
	_assign_side(right, 1.0)

## Tek asker (KARARLAR #8): gece merkezde bekler, zombi yaklaşan yana geçer; o yanın duvarının
## iç tarafına kadar gidebilir. Gündüz ve zombi yokken merkez. Yalnız emirsiz askere uygulanır; bir yanı
## mevzideki asker tutuyorsa tek emirsiz asker öbür yanda durur (`assign_defense`).
func _update_solo_soldier() -> void:
	var soldiers := _free_soldiers()
	if soldiers.size() != 1 or _held_sides() != Vector2i.ZERO:
		solo_side = 0.0
		return
	var side := threatened_side() if DayNightManager.is_night() else 0.0
	if side != solo_side:
		solo_side = side
		_apply_solo(soldiers[0], side)

## Tek askerin savunacağı yan (-1 sol, +1 sağ): duvarına en yakın zombi olan yan. Seçilen yanın dışında zombi
## kaldıkça değişmez (iki duvar arasında gidip gelmesin). İki yanın dışı da boşsa 0. Gündüz dolaşanlar ve
## sınırın içine girmiş zombiler (`_update_intercepts`) sayılmaz.
func threatened_side() -> float:
	var best := INF
	var side := 0.0
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		if not _is_attacker(z):
			continue
		var x := (z as Node2D).global_position.x
		var s := signf(x - setup.settlement_x)
		var dist := (x - SettlementBounds.edge_x(get_tree(), s)) * s
		if s == 0.0 or dist < 0.0:
			continue
		if s == solo_side:
			return s
		if dist < best:
			best = dist
			side = s
	return side

## Yerleşime saldıran canlı zombi mi (gündüz dolaşma noktalarındakiler değil).
func _is_attacker(z: Node) -> bool:
	return Targeting.is_alive(z) and not (z is Zombie and (z as Zombie).roam_enabled)

## Duvarı aşan her zombiye, o an dövüşmeyen en yakın asker gönderilir (Karargâh'ı dövmesin). Liderin
## peşindekiler gitmez; mevzideki yalnız kendi bölgesine (`_guards`), emirsiz boş asker yoksa gider.
func _update_intercepts() -> void:
	var soldiers := _fit_soldiers().filter(func(u: Unit) -> bool: return not u.escort) if DayNightManager.is_night() else []
	for u: Unit in get_units(Const.ROLE_SOLDIER):
		if not soldiers.has(u) or not Targeting.is_alive(u.intercept):
			u.intercept = null
	if soldiers.is_empty():
		return
	var chased := soldiers.map(func(u: Unit) -> Variant: return u.intercept)
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		if not _is_attacker(z) or chased.has(z):
			continue
		var x := (z as Node2D).global_position.x
		if not SettlementBounds.contains(get_tree(), x):
			continue
		var best: Unit = null
		var best_score := INF
		for u: Unit in soldiers:
			if u.intercept != null or u.state == Unit.State.FIGHTING or not _guards(u, x):
				continue
			var score := absf(u.global_position.x - x) + (100000.0 if u.is_holding() else 0.0)
			if score < best_score:
				best = u
				best_score = score
		if best != null:
			best.intercept = z

## İçerideki `x` bu askerin bölgesinde mi: emirsiz asker her yere bakar, mevzideki kendi çevresine ve
## mevzisinden Karargâh'a kadar olan araya (Karargâh'ın dibi dahil).
func _guards(u: Unit, x: float) -> bool:
	if not u.is_holding():
		return true
	var post := u.hold_goal()
	var hq := SettlementBounds.hq_x(get_tree())
	return absf(x - post) <= unit_stats.detect_range \
			or (x >= minf(post, hq) - setup.hold_hq_margin and x <= maxf(post, hq) + setup.hold_hq_margin)

# --- Gündüz eşlik (KARARLAR 114) ---
## Köylülerin o an çalıştığı, duvarın dışındaki ve yerleşimin bölgesindeki iş yerleri: çoğunlukla toplanan yığın, ayrıca
## dışarıdaki inşaat (son köylü ayrıldıktan `day_guard_linger` oyun saniyesi sonrasına kadar). Duvar ilerleyip yeri içeri
## alınca yer hemen listeden düşer. Başka bölgedeki iş (yol engeli) sayılmaz: asker oradaki gündüz gruplarını temizlemesin.
func worked_piles() -> Array[Node2D]:
	var now := _guard_time if _guard_clock < 0.0 else _guard_clock
	var home := RegionManager.region_at(SettlementBounds.CENTER_X)
	for u: Unit in get_units():
		if u.job == null or u.role == Const.ROLE_SOLDIER or not is_instance_valid(u.job.target):
			continue
		var t := u.job.target as Node2D
		if t != null and RegionManager.region_at(t.global_position.x) == home:
			_pile_seen[t] = now
	var out: Array[Node2D] = []
	for k: Variant in _pile_seen.keys():
		if not is_instance_valid(k) or now - float(_pile_seen[k]) > setup.day_guard_linger \
				or SettlementBounds.contains(get_tree(), (k as Node2D).global_position.x, unit_stats.outside_margin):
			_pile_seen.erase(k)
		else:
			out.append(k as Node2D)
	return out

## Gündüz eşlik eden askerler.
func guards() -> Array:
	return get_units(Const.ROLE_SOLDIER).filter(func(u: Unit) -> bool: return u.ward != null and is_instance_valid(u.ward))

## Boştaki askerleri duvarın dışında çalışılan yerlere dağıtır: yer başına bir asker, emirsiz sağlam askerlerin en çok
## `day_guard_share` kadarı. Gece, emir, yara, dinlenme ve rol çağrısı eşliği bitirir; dönüş vaktini asker kendi gözetir
## (`Unit.guard_goal`).
func _update_guards() -> void:
	var night := DayNightManager.is_night()
	var piles: Array[Node2D] = []
	if night:
		_pile_seen.clear()
	elif setup.day_guard_share > 0.0:
		piles = worked_piles()
	var free := [] if piles.is_empty() else _free_soldiers().filter(func(u: Unit) -> bool:
		return not u.has_pending_role() and u.rest_left <= 0.0)
	var taken: Array[Node2D] = []
	var limit := ceili(free.size() * setup.day_guard_share)
	var n := 0
	for u: Unit in get_units():
		if u.ward == null:
			continue
		if n >= limit or not free.has(u) or not piles.has(u.ward) or taken.has(u.ward):
			u.ward = null
		else:
			taken.append(u.ward)
			n += 1
	for pile in piles:
		if n >= limit:
			return
		if taken.has(pile):
			continue
		var best: Unit = null
		for u: Unit in free:
			if u.ward == null and (best == null or absf(u.global_position.x - pile.global_position.x) < absf(best.global_position.x - pile.global_position.x)):
				best = u
		if best == null:
			return
		best.ward = pile
		n += 1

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
		if not _tower_covers(t, front):
			continue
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

## Kuledeki asker sınırın hemen dışındaki zombiyi vurabilir mi.
func _tower_covers(t: Watchtower, front: float) -> bool:
	return absf(front - t.get_defend_position().x) + setup.wall_inset <= unit_stats.attack_range * t.range_multiplier()

## Bir yandaki (side: -1 sol, +1 sağ) savunma hattı: ortak yerleşim sınırının (`SettlementBounds`) iç tarafı.
func wall_inner_x(side: float) -> float:
	return SettlementBounds.edge_x(get_tree(), side) - side * setup.wall_inset

## O yandaki kuleler, merkezden dışa doğru sıralı.
func _towers_on_side(side: float) -> Array[Watchtower]:
	var out: Array[Watchtower] = []
	for t in Watchtower.all(get_tree()):
		if signf(t.get_defend_position().x - setup.settlement_x) == side:
			out.append(t)
	out.sort_custom(func(a: Watchtower, b: Watchtower) -> bool:
		return absf(a.get_defend_position().x) < absf(b.get_defend_position().x))
	return out

## Savaşabilen (yaralı ya da enfekte olmayan) askerler.
func _fit_soldiers() -> Array:
	return get_units(Const.ROLE_SOLDIER).filter(func(u: Unit) -> bool: return not u.needs_care())

## Emirsiz, savaşabilen askerler (yan dağılımı bunlara uygulanır).
func _free_soldiers() -> Array:
	return _fit_soldiers().filter(func(u: Unit) -> bool: return not u.has_order())

## Mevzisi (gece duvarın içine çekilen yeri) sol (x) ve sağ (y) savunma hattını menzilinde tutan asker sayısı.
func _held_sides() -> Vector2i:
	var out := Vector2i.ZERO
	for u: Unit in _fit_soldiers():
		if u.is_holding():
			out.x += int(absf(u.hold_goal() - wall_inner_x(-1.0)) <= unit_stats.attack_range)
			out.y += int(absf(u.hold_goal() - wall_inner_x(1.0)) <= unit_stats.attack_range)
	return out

# --- Yaralılar ve doktorlar ---
## Yaralı canlı birlikler.
func get_injured() -> Array:
	return get_units().filter(func(u: Unit) -> bool: return u.injured)

## Bugün aç olan canlı birlikler.
func get_hungry() -> Array:
	return get_units().filter(func(u: Unit) -> bool: return u.hungry)

## Doktora bakılmayan en yakın hastayı verir ve ona atar (yoksa null); ilaçsız enfekte, başka hasta yoksa gelir.
## Doktor kendine bakamaz.
func claim_patient(doctor: Unit) -> Unit:
	var best: Unit = null
	var best_d := INF
	if not is_inside_tree():
		return null
	# T: get_injured() ile aynı sıra ve süzgeç, ama ara dizi ve lambda olmadan (doktor her karede çağırır).
	for n in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		var u := n as Unit
		if u == null or not u.needs_care() or not u.is_alive():
			continue
		if u == doctor or is_instance_valid(u.caretaker):
			continue
		var d := absf(u.global_position.x - doctor.global_position.x)
		if not doctor.cures_quickly(u):
			d += SLOW_PATIENT_PX
		if d < best_d:
			best = u
			best_d = d
	if best != null:
		best.caretaker = doctor
	return best

## Yaralıların çekildiği (Hastane yatağı), doktorların beklediği (doktor noktası) x;
## Hastane yoksa birliğin merkezdeki yeri.
func care_x(unit: Unit) -> float:
	var h := _safe_hospital_x(unit)
	if not is_nan(h):
		return h
	return setup.settlement_x + (unit.home_offset if unit != null else 0.0)

## Birliğin gidebileceği, yakınında zombi olmayan bir Hastane var mı.
func has_safe_hospital(unit: Unit) -> bool:
	return not is_nan(_safe_hospital_x(unit))

## Hastanedeki bakım noktası; Hastane yoksa, yakınında zombi varsa ya da gece sınırın dışında kaldıysa (dış
## duvar yıkıldı) NAN.
func _safe_hospital_x(unit: Unit) -> float:
	var h := hospital_x(unit != null and unit.needs_care())
	if is_nan(h) or _care_point_threatened(h):
		return NAN
	if DayNightManager.is_night() and not SettlementBounds.contains(get_tree(), h, unit_stats.outside_margin):
		return NAN
	return h

## Bakım noktasının `care_danger_radius` içinde canlı zombi var mı (yarım saniyede bir hesaplanır).
var _care_threat_x := NAN
var _care_threat := false
var _care_threat_left := 0.0

func _care_point_threatened(x: float) -> bool:
	if setup.care_danger_radius <= 0.0 or not is_inside_tree():
		return false
	if _care_threat_left > 0.0 and absf(x - _care_threat_x) < 1.0:
		return _care_threat
	_care_threat_x = x
	_care_threat_left = SOLO_REEVALUATE_SEC
	_care_threat = TargetIndex.nearest_in_groups(get_tree(), Unit.ZOMBIE_GROUPS,
			Vector2(x, 0.0), setup.care_danger_radius) != null
	return _care_threat

## Merkeze en yakın Hastanenin doktor noktası (`bed`: yatak noktası) x'i; Hastane yoksa NAN.
## I'nin Hastanesi `setup.hospital_group` grubundan, yoksa `setup.hospital_id` kimlikli binalardan bulunur.
func hospital_x(bed := false) -> float:
	if not is_inside_tree():
		return NAN
	var found: Array = get_tree().get_nodes_in_group(setup.hospital_group)
	if found.is_empty():
		for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
			var d: Variant = b.get("data")
			if d is BuildingData and (d as BuildingData).id == setup.hospital_id:
				found.append(b)
	var best := NAN
	for h in found:
		var n := h as Node2D
		if n == null or n.is_queued_for_deletion():
			continue
		var x := _hospital_point(n, bed)
		if is_nan(best) or absf(x - setup.settlement_x) < absf(best - setup.settlement_x):
			best = x
	return best

func _hospital_point(h: Node2D, bed: bool) -> float:
	for m in (BED_POINT_METHODS if bed else DOCTOR_POINT_METHODS):
		if h.has_method(m):
			var p: Variant = h.call(m)
			if p is Vector2:
				return (p as Vector2).x
	for nm in (BED_POINT_NODES if bed else DOCTOR_POINT_NODES):
		var n := h.get_node_or_null(nm) as Node2D
		if n != null:
			return n.global_position.x
	return h.global_position.x

## Yerleşimde kurulu bir Hastane var mı (enfeksiyon tedavisini hızlandırır).
func has_hospital() -> bool:
	return not is_nan(hospital_x())

# --- Enfeksiyon (A1, KARARLAR 57) ---
## Enfekte canlı birlikler.
func get_infected() -> Array:
	return get_units().filter(func(u: Unit) -> bool: return u.infected)

## `chance` olasılıkla true (enfeksiyon zarı).
func roll_infection(chance: float) -> bool:
	return chance > 0.0 and _infection_rng.randf() < chance

## Zarı tohumlar (testler; aynı tohum aynı sonuçları verir).
func seed_infection(seed_value: int) -> void:
	_infection_rng.seed = seed_value

## Gün doğumu: enfeksiyon bir gün ilerler (ölüm / uyarı), mevzi emri biter, gece savaşan askerler dinlenir.
## Kayıt yüklemesinde ve aynı gün için tekrar yayılan day_started sayılmaz.
func _on_day_started(day: int) -> void:
	if day <= _last_day or SaveManager.is_loading():
		return
	var steps := day - _last_day
	_last_day = day
	var deaths_left := infection_config.max_deaths_per_dawn
	for u: Unit in get_units():
		if u.is_holding():
			u.clear_orders()
		for i in steps:
			if u.advance_infection_day(deaths_left > 0):
				deaths_left -= 1
		if u.is_alive():
			u.on_day_started()

# --- Kademeli kayıp (KARARLAR 109) ---
## Canı biten birliğe ne olur: &"disarm" asker silahını düşürüp köylü olur · &"flee" kampa kaçar · &"death" ölür.
## Hikâye karakterleri her zaman, herkes final gecesinde gerçekten ölür. Kampı olmayan sahnede kaçacak yer yoktur.
func loss_of(u: Unit) -> StringName:
	var wm := get_tree().get_first_node_in_group(WaveManager.GROUP) as WaveManager
	if DayNightManager.is_night() and WaveManager.is_final_due() and (wm == null or wm.is_final):
		return &"death"
	var director := StoryDirector.find(get_tree())
	if director != null and director.is_character(u):
		return &"death"
	if u.role == Const.ROLE_SOLDIER:
		return &"disarm"
	return &"flee" if SurvivorCamp.refuge_for(get_tree(), u.global_position.x) != null else &"death"

## Kişiyi `role` rolüyle yerleşimin bölgesindeki kampın sırasına yazar; kampın x'ini verir.
func send_to_camp(u: Unit, role: StringName) -> float:
	var camp := SurvivorCamp.refuge_for(get_tree(), u.global_position.x)
	camp.take_in(role)
	return camp.global_position.x

## `x`'te düşen silahı yere koyar. Dışarıda düşen de duvarın içinde durur (asker sürükleyip getirir): silah
## uzakta kalıp yitmez. Dolu yerden merkeze doğru kayar.
func drop_weapon(x: float) -> DroppedWeapon:
	return _place_weapon(_free_ground(clamp_inside(x)))

func _place_weapon(x: float) -> DroppedWeapon:
	var w := WEAPON_SCENE.instantiate() as DroppedWeapon
	w.position = Vector2(x, 0.0)
	unit_container.add_child(w, true)
	return w

## Merkeze doğru, başka nesneye `weapon_gap`'ten yakın olmayan ilk yer; yoksa en boş yer.
func _free_ground(x: float) -> float:
	var taken: Array[float] = []
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if n is Node2D and (n as Node2D).is_visible_in_tree() and not n.is_queued_for_deletion():
			taken.append((n as Node2D).global_position.x)
	var dir := -1.0 if x > setup.settlement_x else 1.0
	var best := x
	var best_gap := -1.0
	for i in 80:
		var c := x + dir * i * 5.0
		var gap := setup.weapon_gap
		for t: float in taken:
			gap = minf(gap, absf(t - c))
		if gap > best_gap:
			best = c
			best_gap = gap
		if gap >= setup.weapon_gap:
			break
	return best

## Yerde duran, kimsenin almaya gitmediği silahlar.
func weapons() -> Array[DroppedWeapon]:
	var out: Array[DroppedWeapon] = []
	for n in get_tree().get_nodes_in_group(DroppedWeapon.GROUP) if is_inside_tree() else []:
		var w := n as DroppedWeapon
		if w != null and not w.is_taken() and not w.is_queued_for_deletion():
			out.append(w)
	return out

## Yerdeki silahın verilmesini engelleyen neden (`role_change_block` gibi). Kışla aranmaz: o silahın askeri vardı.
func weapon_block() -> StringName:
	if _count_expected(Const.ROLE_WORKER) == 1:
		return &"last_worker"
	return &"no_unit" if _pick_for_change(Const.ROLE_WORKER, true) == null else &""

## Bir köylüyü yerdeki silaha çağırır (bedelsiz); varınca asker olur. Olmadıysa false.
func take_weapon(w: DroppedWeapon) -> bool:
	if w == null or w.is_taken() or weapon_block() != &"":
		return false
	var u := _pick_for_change(Const.ROLE_WORKER, true)
	u.summon_for_role(Const.ROLE_SOLDIER, w.global_position.x)
	w.take(u)
	return true

## Tek dokunuşta kaç silah verilir (`take_weapons`): dokunulan silah ve, köylü sayısı `UnitSetup.weapon_batch_workers`'ın
## üstünde kaldıkça, sağlam köylüsü olan öteki silahlar. Dokunulan silah verilemiyorsa 0.
func weapon_batch() -> int:
	if weapon_block() != &"":
		return 0
	var fit := get_units(Const.ROLE_WORKER).filter(func(u: Unit) -> bool: return not u.has_pending_role() and not u.needs_care()).size()
	var spare := _count_expected(Const.ROLE_WORKER) - 1 - setup.weapon_batch_workers
	return 1 + maxi(mini(mini(weapons().size(), fit) - 1, spare), 0)

## Dokunulan silahı ve yerdeki öteki silahları (yakından uzağa) birer sağlam köylüye verir (`weapon_batch` kadar).
## Kaç silah verildiğini döndürür. Kurallar `take_weapon`'ınkidir: bedelsiz, yalnız sağlam köylü, son işçi kalır.
func take_weapons(w: DroppedWeapon) -> int:
	var left := weapon_batch()
	if w == null or left == 0 or not take_weapon(w):
		return 0
	var others := weapons()
	others.sort_custom(func(a: DroppedWeapon, b: DroppedWeapon) -> bool:
		return absf(a.global_position.x - w.global_position.x) < absf(b.global_position.x - w.global_position.x))
	var given := 1
	for o in others:
		if given >= left or not take_weapon(o):
			break
		given += 1
	return given

# --- Emir: Topla / Burada tut / Bırak (KARARLAR 89, 96) ---
## Tek düğme: peşinde kimse yoksa yakındakileri toplar; asker varsa liderin durduğu yerde (`x`) mevzilendirir
## (peşindeki köylüler işine döner), yalnız köylü varsa onları bırakır.
## Verilen emir: &"rally", &"hold", &"release" ya da yakında çağrılacak kimse yoksa &"".
func toggle_order(x: float) -> StringName:
	if not escorts().is_empty():
		hold_here(x)
		release_called()
		return &"hold"
	if not called().is_empty():
		release_called()
		return &"release"
	return &"rally" if rally(x) + call_villagers(x) > 0 else &""

## Emir düğmesinin işe yaradığı an: asker varken her zaman; asker yokken Karargâh kurulduktan sonra gündüz.
func can_order() -> bool:
	if not get_units(Const.ROLE_SOLDIER).is_empty():
		return true
	return not DayNightManager.is_night() and SettlementBounds.headquarters(get_tree()) != null \
			and not (get_units(Const.ROLE_WORKER).is_empty() and get_units(Const.ROLE_ENGINEER).is_empty())

## `rally_radius` içindeki boş ya da gelir işindeki (toplama, üretim) köylüleri `villager_follow_sec` süreyle
## liderin peşine takar. İnşaat, onarım gibi ödenmiş işte çalışan yerinde kalır. Sayısını verir.
func call_villagers(x: float) -> int:
	var n := 0
	for u: Unit in get_units():
		if absf(u.global_position.x - x) <= setup.rally_radius and u.can_be_sent(x) \
				and (u.job == null or Unit.INCOME_JOBS.has(u.job.type)):
			u.call_to_leader(setup.villager_follow_sec)
			n += 1
	return n

## Liderin peşindeki köylüler (katılım sırasıyla).
func called() -> Array:
	var out := get_units().filter(func(u: Unit) -> bool: return u.is_called())
	out.sort_custom(func(a: Unit, b: Unit) -> bool: return a.join_index < b.join_index)
	return out

func release_called() -> void:
	for u: Unit in called():
		u.end_call()

## Bedeli yeni ödenen işe köylü yollar (`job` sahibinin çağırdığı kısa yol; yönetici yoksa bir şey olmaz).
static func staff(tree: SceneTree, job: Job) -> void:
	var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if um != null:
		um.send_workers(job)

## Liderin peşindeki köylüler (yer oldukça, yakından uzağa) işe girer; giren olmazsa en yakın boş köylü, o da
## yoksa gelir işindeki en yakın köylü gelir. Kalan yerler eskisi gibi kendiliğinden dolar. Giren sayısını verir.
func send_workers(job: Job) -> int:
	if job == null or not is_instance_valid(job.target):
		return 0
	var x := job.target.global_position.x
	var able := get_units().filter(func(u: Unit) -> bool: return u.can_be_sent(x) and job.accepts(u))
	able.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.global_position.x - x) < absf(b.global_position.x - x))
	var n := 0
	for u: Unit in able:
		if u.is_called() and u.start_job(job, true):
			n += 1
	if n > 0:
		return n
	for idle: bool in [true, false]:
		for u: Unit in able:
			if u.is_called() or (u.job != null if idle else (u.job == null or not Unit.INCOME_JOBS.has(u.job.type))):
				continue
			if u.start_job(job):
				return 1
	return 0

## `rally_radius` içindeki savaşabilen askerleri (en yakın `max_escorts`) liderin peşine takar. Sayısını verir.
## Gündüz eşliğe çıkmış asker (KARARLAR 114) uzakta da olsa çağrıyı duyar: eşlik, "Topla"nın topladığı askeri azaltmaz.
func rally(x: float) -> int:
	var near := _fit_soldiers().filter(func(u: Unit) -> bool:
		return not u.has_pending_role() and (absf(u.global_position.x - x) <= setup.rally_radius or u.is_guarding()))
	near.sort_custom(func(a: Unit, b: Unit) -> bool:
		return absf(a.global_position.x - x) < absf(b.global_position.x - x))
	var n := 0
	for u: Unit in near:
		if set_escort(u, true):
			n += 1
	return n

## Liderin peşindekiler `x`'te mevzilenir. Yakındaki kule (yer varsa), sonra savunma hattı (duvarın içi)
## yeğlenir; ikisi de uzaksa tam orası. Emir gün doğunca biter.
func hold_here(x: float) -> void:
	var side := -1.0 if x < setup.settlement_x else 1.0
	var front := wall_inner_x(side)
	var at_wall := absf(front - x) <= setup.hold_snap
	var points: Array[Vector2] = []  # x: konum, y: kapasite
	for t in _towers_on_side(side):
		var tx := t.get_defend_position().x
		if absf(tx - x) <= setup.hold_snap and (not at_wall or _tower_covers(t, front)):
			points.append(Vector2(tx, setup.tower_capacity))
	points.append(Vector2(front if at_wall else x, INF))
	var idx := 0
	var slot := 0
	for u: Unit in escorts():
		while slot >= points[idx].y or _is_held(points[idx].x - side * slot * setup.defend_spacing):
			slot += 1
			if slot >= points[idx].y:
				idx += 1
				slot = 0
		u.escort = false
		u.hold_x = points[idx].x - side * slot * setup.defend_spacing
	EventBus.unit_orders_changed.emit()

## `x`'te mevzilenmiş asker var mı.
func _is_held(x: float) -> bool:
	return _fit_soldiers().any(func(u: Unit) -> bool: return absf(u.hold_x - x) < setup.defend_spacing * 0.5)

## Sınırın içindeki en yakın x (savunma hattının içi).
func clamp_inside(x: float) -> float:
	return clampf(x, wall_inner_x(-1.0), wall_inner_x(1.0))

## Askeri liderin peşine takar ya da bırakır. Yalnız asker; en çok `setup.max_escorts` asker. Olmadıysa false.
func set_escort(unit: Unit, on: bool) -> bool:
	if unit == null or not unit.is_alive():
		return false
	if on and (unit.role != Const.ROLE_SOLDIER or (not unit.escort and escorts().size() >= setup.max_escorts)):
		return false
	unit.escort = on
	if on:
		unit.hold_x = NAN
		unit.rest_left = 0.0
	EventBus.unit_orders_changed.emit()
	return true

## Liderin peşindeki canlı askerler (katılım sırasıyla).
func escorts() -> Array:
	var out := get_units(Const.ROLE_SOLDIER).filter(func(u: Unit) -> bool: return u.escort)
	out.sort_custom(func(a: Unit, b: Unit) -> bool: return a.join_index < b.join_index)
	return out

func _refresh_escorts() -> void:
	var list := escorts() + called()
	for i in list.size():
		(list[i] as Unit).escort_slot = i

func _on_orders_changed() -> void:
	_refresh_escorts()
	_defense_dirty = true

# --- Açlık (KARARLAR #19) ---
## Gün doğumunda I yayar: `hungry` kadar birlik o gün aç kalır (en son katılanlar). Diğerleri doyar.
func _on_food_distributed(_fed: int, hungry: int) -> void:
	apply_hunger(hungry)

func apply_hunger(hungry: int) -> void:
	var units := get_units()
	units.sort_custom(func(a: Unit, b: Unit) -> bool: return a.join_index > b.join_index)
	for i in units.size():
		(units[i] as Unit).set_hungry(i < hungry)

# --- Olaylar ---
func _on_population_event(_unit: Node) -> void:
	_defense_dirty = true
	_refresh_escorts()
	EventBus.population_changed.emit(get_counts())

func _on_role_changed(unit: Node, _role: StringName) -> void:
	_on_population_event(unit)

func _on_phase_changed(_day: int) -> void:
	_defense_dirty = true

func _on_building_event(_b: Node) -> void:
	_defense_dirty = true

func _on_injury_event(_u: Node) -> void:
	_defense_dirty = true

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "unit_manager"

func get_save_data() -> Dictionary:
	var units: Array = []
	var list := get_units()
	list.sort_custom(func(a: Unit, b: Unit) -> bool: return a.join_index < b.join_index)
	for u: Unit in list:
		units.append({
			# Tezgâha yürüyen birlik kayıtta yeni rolüyle yazılır (bedeli ödendi).
			"role": String(u.pending_role if u.has_pending_role() else u.role),
			"x": u.global_position.x,
			"y": u.global_position.y,
			"health": u.health.health,
			"injured": u.injured,
			"medicated": u.medicated,
			"hungry": u.hungry,
			"infected": u.infected,
			"infected_days": u.infected_days,
			"cure_medicated": u.cure_medicated,
			"cure_progress": u.cure_progress,
			"escort": u.escort,
			"hold": u.is_holding(),
			"hold_x": u.hold_x if u.is_holding() else 0.0,
			"cargo_type": String(u.cargo_type),
			"cargo_amount": u.cargo_amount,
		})
	return {"units": units, "rescued": rescued_ids.duplicate(),
			"weapons": weapons().map(func(w: DroppedWeapon) -> float: return w.global_position.x)}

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
		var u := spawn_unit(role, pos, hp, false)
		var injured := bool(d.get("injured", hp <= u.health.max_health * unit_stats.injury_ratio))
		u.set_injured(injured, false)
		u.medicated = injured and bool(d.get("medicated", false))
		u.set_hungry(bool(d.get("hungry", false)))
		# A1: eski kayıtta enfeksiyon/eşlik alanları yoksa varsayılan (enfekte değil, eşlik kapalı).
		if bool(d.get("infected", false)):
			u.set_infected(true, false)
			u.infected_days = int(d.get("infected_days", 0))
			u.cure_medicated = bool(d.get("cure_medicated", false))
			u.cure_progress = float(d.get("cure_progress", 0.0))
		# Emir kayda girer (eski kayıtta mevzi yoktur; "Eşlik" açık asker liderin peşinde başlar).
		if role == Const.ROLE_SOLDIER and not u.needs_care():
			u.escort = bool(d.get("escort", false))
			if bool(d.get("hold", false)) and not u.escort:
				u.hold_x = float(d.get("hold_x", 0.0))
		var cargo := StringName(String(d.get("cargo_type", "")))
		if Const.ALL_RESOURCES.has(cargo):
			u.set_cargo(cargo, int(d.get("cargo_amount", 0)))
	# Kademeli kayıptan önceki kayıtta yerde silah yoktur.
	for n in get_tree().get_nodes_in_group(DroppedWeapon.GROUP):
		n.free()
	for x in data.get("weapons", []):
		_place_weapon(float(x))
	# Fazla eşlikçi (elle düzenlenmiş kayıt) sınıra indirilir.
	var esc := escorts()
	for i in range(setup.max_escorts, esc.size()):
		(esc[i] as Unit).escort = false
	EventBus.unit_orders_changed.emit()
	_last_day = DayNightManager.day
	_defense_dirty = true
	EventBus.population_changed.emit(get_counts())
