extends Node
## D. Birlikler testleri. Çalıştır: tools/test.sh
## Zemin, iş hedefleri, duvar/kule ve zombiler test içinde kurulur; test haritasına hile eklenmez.

const UM_SCENE := preload("res://scenes/systems/unit_manager.tscn")
const SURVIVOR_SCENE := preload("res://scenes/units/survivor.tscn")
const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const TOWER_SCENE := preload("res://scenes/buildings/watchtower.tscn")
const WALL_SCENE := preload("res://scenes/buildings/wall.tscn")
const WALL_DATA := preload("res://data/buildings/wall.tres")
const WALKER := preload("res://data/zombies/walker.tres")

const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER

var failures := 0
var _ground: StaticBody2D

## J ile sayılar dört rolü içerir (doktor ve mühendis 0).
func _cnt(w: int, s: int) -> Dictionary:
	return {W: w, S: s, Const.ROLE_DOCTOR: 0, Const.ROLE_ENGINEER: 0}

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (birlik): ", msg)

func run() -> int:
	DayNightManager.running = false
	DayNightManager.reset()
	DayNightManager.running = false
	JobBoard.reset()
	# J: askerler atış başına mühimmat harcar; menzilli atış testleri için mühimmat bol olsun.
	ResourceManager.reset()
	ResourceManager.add(Const.RES_AMMO, 1000)
	await get_tree().process_frame
	await get_tree().process_frame
	_ground = _make_ground()
	await _test_start_units()
	await _test_worker_job()
	await _test_worker_night()
	await _test_soldier_attack()
	await _test_roles_and_counts()
	await _test_rescue()
	await _test_death()
	await _test_defense()
	await _test_save_load()
	_ground.queue_free()
	JobBoard.reset()
	DayNightManager.reset()
	ResourceManager.reset()
	return failures

# --- Yardımcılar ---
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	# Yük altında bir karede birden çok fizik adımı atılır; `_process`te yapılan atamalar da işlensin.
	for i in 2:
		await get_tree().process_frame

func _make_ground() -> StaticBody2D:
	var ground := StaticBody2D.new()
	ground.collision_layer = Const.layer_bit(Const.LAYER_WORLD)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8000, 64)
	cs.shape = rect
	cs.position = Vector2(0, 32)
	ground.add_child(cs)
	add_child(ground)
	return ground

## Hızlı birlikli, başlangıç birliği doğurmayan yönetici.
func _make_manager(spawn_start := false) -> UnitManager:
	var um := UM_SCENE.instantiate() as UnitManager
	um.spawn_start_units = spawn_start
	um.unit_container = self
	var st := (um.unit_stats as UnitStats).duplicate() as UnitStats
	st.move_speed = 240.0
	um.unit_stats = st
	var setup := (um.setup as UnitSetup).duplicate() as UnitSetup
	setup.home_spread = 0.0
	um.setup = setup
	add_child(um)
	return um

func _free_manager(um: UnitManager) -> void:
	for u: Unit in um.get_units():
		u.remove_silently()
	um.queue_free()
	await _frames(2)

func _make_target(x: float) -> Node2D:
	var t := Node2D.new()
	t.position = Vector2(x, 0)
	add_child(t)
	return t

func _make_zombie(x: float, hp: float) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var st := WALKER.duplicate() as ZombieStats
	st.max_health = hp
	st.move_speed = 0.0  # yerinde dursun
	z.stats = st
	z.settlement_x = x
	z.spawn_x = x
	z.position = Vector2(x, 0)
	add_child(z)
	return z

func _set_night(night: bool) -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT if night else DayNightManager.Phase.DAY

# --- Testler ---
func _test_start_units() -> void:
	var um := _make_manager(true)
	await _frames(2)
	var c := um.get_counts()
	check(c[W] == um.setup.start_workers and c[S] == um.setup.start_soldiers,
			"başlangıç birlikleri veriden: %s" % [c])
	check(um.is_in_group(Const.GROUP_UNIT_MANAGER), "unit_manager grubunda")
	check(get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) == um, "E yöneticiyi gruptan bulur")
	var u := um.get_units()[0] as Unit
	check(u.is_in_group(Const.GROUP_UNITS), "birlik units grubunda")
	check(HealthComponent.of(u) != null, "birlikte HealthComponent var")
	check(u.collision_layer == Const.layer_bit(Const.LAYER_UNITS), "birlik katman 3")
	check(u.collision_mask == Const.layer_bit(Const.LAYER_WORLD) | Const.layer_bit(Const.LAYER_OBSTACLES), "birlik maskesi world + obstacles (duvardan geçer)")
	await _free_manager(um)

func _test_worker_job() -> void:
	_set_night(false)
	var um := _make_manager()
	var worker := um.spawn_unit(W, Vector2(0, 0))
	var target := _make_target(120.0)
	var job := Job.new(Job.Type.BUILD, target, 1.5)
	var done := [false]
	job.completed.connect(func(_j: Job) -> void: done[0] = true)
	JobBoard.post(job)
	await _frames(3)
	check(job.worker == worker, "işçi işi aldı")
	check(worker.state == Unit.State.MOVING, "işçi hedefe yürüyor")
	await _frames(60)
	check(worker.state == Unit.State.WORKING or done[0], "işçi hedefte çalışıyor")
	check(absf(worker.global_position.x - 120.0) <= um.unit_stats.work_reach + 1.0, "işçi hedefe vardı")
	await _frames(100)
	check(done[0] and job.is_done, "işçi işi bitirdi")
	check(worker.job == null, "bitince işçinin işi yok")
	check(JobBoard.open_jobs().is_empty(), "biten iş panodan kalktı")
	await _frames(40)
	check(absf(worker.global_position.x - um.setup.settlement_x) <= 8.0, "iş yokken merkeze döndü")
	check(worker.state == Unit.State.IDLE, "merkezde bekliyor (IDLE)")
	target.queue_free()
	await _free_manager(um)

func _test_worker_night() -> void:
	_set_night(false)
	var um := _make_manager()
	var worker := um.spawn_unit(W, Vector2(0, 0))
	var target := _make_target(200.0)
	var job := Job.new(Job.Type.BUILD, target, 1000.0)
	JobBoard.post(job)
	await _frames(80)
	check(job.worker == worker and worker.state == Unit.State.WORKING, "gündüz işte")
	var progress := job.work_done
	check(progress > 0.0, "iş ilerledi")
	_set_night(true)
	await _frames(2)
	check(job.worker == null and worker.job == null, "gece işi bıraktı (release)")
	check(JobBoard.open_jobs().has(job), "bırakılan iş panoda açık")
	await _frames(60)
	check(absf(worker.global_position.x) <= 8.0, "gece merkeze döndü")
	check(is_equal_approx(job.work_done, progress), "gece iş ilerlemedi")
	_set_night(false)
	await _frames(30)
	check(job.worker == worker, "gündüz işe geri döndü")
	JobBoard.cancel(job)
	await _frames(2)
	check(worker.job == null, "iptal edilen iş bırakıldı")
	target.queue_free()
	await _free_manager(um)

func _test_soldier_attack() -> void:
	_set_night(false)
	var um := _make_manager()
	var soldier := um.spawn_unit(S, Vector2(0, 0))
	var far := _make_zombie(400.0, 1000.0)
	await _frames(10)
	check(HealthComponent.of(far).health == 1000.0, "menzil dışındaki zombiye saldırmaz")
	far.queue_free()
	var z := _make_zombie(soldier.global_position.x + um.unit_stats.attack_range - 20.0, 1000.0)
	await _frames(3)
	var hc := HealthComponent.of(z)
	check(hc.health < 1000.0, "menzildeki zombiye saldırdı")
	check(soldier.state == Unit.State.FIGHTING and soldier.target == z, "asker FIGHTING, hedef zombi")
	var died := [false]
	var on_died := func(n: Node) -> void: died[0] = died[0] or n == z
	EventBus.zombie_died.connect(on_died)
	hc.set_health(um.unit_stats.damage)
	soldier.attack.reset_cooldown()
	await _frames(3)
	check(died[0], "asker zombiyi öldürdü")
	EventBus.zombie_died.disconnect(on_died)
	# Gece: algı menzilindeki zombiyi menzile almak için ilerler.
	_set_night(true)
	var z2 := _make_zombie(soldier.global_position.x - um.unit_stats.attack_range - 60.0, 1000.0)
	soldier.defend_x = soldier.global_position.x
	soldier.front_x = soldier.global_position.x - 400.0
	soldier.attack.reset_cooldown()
	await _frames(30)
	check(HealthComponent.of(z2).health < 1000.0, "gece algıladığı zombiye ilerleyip saldırdı")
	_set_night(false)
	z2.queue_free()
	await _free_manager(um)

func _test_roles_and_counts() -> void:
	var um := _make_manager()
	var pops: Array = []
	var roles: Array = []
	var on_pop := func(c: Dictionary) -> void: pops.append(c)
	var on_role := func(u: Node, r: StringName) -> void: roles.append([u, r])
	EventBus.population_changed.connect(on_pop)
	EventBus.unit_role_changed.connect(on_role)
	var w1 := um.spawn_unit(W, Vector2(0, 0))
	um.spawn_unit(W, Vector2(10, 0))
	um.spawn_unit(S, Vector2(-10, 0))
	check(um.get_counts() == _cnt(2, 1), "sayılar 2 işçi + 1 asker")
	check(um.get_units().size() == 3 and um.get_units(W).size() == 2, "get_units")
	check(pops.size() == 3 and pops[-1] == _cnt(2, 1), "her doğumda population_changed")
	check(um.can_change_role(W, S), "işçi→asker yapılabilir")
	check(not um.can_change_role(W, W), "aynı role değişim yok")
	check(not um.can_change_role(W, Const.ROLE_DOCTOR), "işçi doktora çevrilemez (J: yalnız kurtarılarak gelir)")
	# İşi olan işçi en son seçilir; seçilen işçi işini bırakır.
	var target := _make_target(300.0)
	var job := Job.new(Job.Type.BUILD, target, 1000.0)
	JobBoard.post(job)
	await _frames(3)
	var busy := job.worker as Unit
	check(busy != null, "bir işçi işi aldı")
	check(um.change_role(W, S), "change_role true")
	check(um.get_counts() == _cnt(1, 2), "değişimden sonra 1 işçi + 2 asker")
	check(roles.size() == 1 and roles[0][1] == S and roles[0][0] != busy, "işsiz işçi seçildi, unit_role_changed")
	check(pops[-1] == _cnt(1, 2), "rol değişiminde population_changed")
	var changed := roles[0][0] as Unit
	check(changed.attack.enabled and changed.role == S, "asker olunca saldırı açık")
	check(um.role_change_block(W, S) == &"last_worker" and not um.change_role(W, S), "son işçi askere çevrilmez")
	check(busy.role == W and busy.job == job, "son işçi işinin başında kalır")
	um.spawn_unit(W, Vector2(5000, 0), -1.0, false).set_injured(true, false)
	check(um.change_role(W, S), "geride işçi kalınca ikinci change_role")
	check(busy.role == S and busy.job == null and job.worker == null, "işi olan işçi asker olunca işi bıraktı")
	check(um.change_role(S, W), "asker→işçi")
	check(um.get_counts() == _cnt(2, 2), "asker→işçi sonrası sayılar")
	var back := roles[-1][0] as Unit
	check(not back.attack.enabled, "işçi olunca saldırı kapalı")
	check(w1 != null, "birlik doğdu")
	EventBus.population_changed.disconnect(on_pop)
	EventBus.unit_role_changed.disconnect(on_role)
	JobBoard.cancel(job)
	target.queue_free()
	await _free_manager(um)

func _test_rescue() -> void:
	var um := _make_manager()
	var sv := SURVIVOR_SCENE.instantiate() as Survivor
	sv.position = Vector2(900, 0)
	add_child(sv)
	await _frames(1)
	check(sv.get_prompt() == "Kurtar", "prompt Kurtar")
	check(sv.is_in_group(Const.GROUP_INTERACTABLES), "hayatta kalan etkileşimli")
	check(not sv.is_in_group(Const.GROUP_UNITS) and HealthComponent.of(sv) == null,
			"kurtarılmamış hayatta kalan zombi hedefi değil")
	var rescued: Array = []
	var spawned: Array = []
	var on_rescued := func(u: Node) -> void: rescued.append(u)
	var on_spawned := func(u: Node) -> void: spawned.append(u)
	EventBus.survivor_rescued.connect(on_rescued)
	EventBus.unit_spawned.connect(on_spawned)
	var before := int(GameState.stats.rescued)
	check(sv.can_interact(self), "kurtarılabilir")
	sv.interact(self)
	check(rescued.size() == 1 and spawned.size() == 1 and rescued[0] == spawned[0], "survivor_rescued + unit_spawned")
	var u := rescued[0] as Unit
	check(u.role == W, "kurtarılan işçi olur")
	check(absf(u.global_position.x - 900.0) < 1.0, "kurtarılan yerinde doğar")
	check(um.get_counts()[W] == 1, "işçi sayısı arttı")
	check(int(GameState.stats.rescued) == before + 1, "GameState rescued arttı")
	check(sv.rescued and not sv.can_interact(self) and not sv.visible, "kurtarılan tekrar kurtarılamaz")
	sv.interact(self)
	check(rescued.size() == 1, "ikinci etkileşimde kurtarma yok")
	check(um.rescued_ids.has(sv.get_survivor_id()), "kurtarılan kimliği tutuldu")
	EventBus.survivor_rescued.disconnect(on_rescued)
	EventBus.unit_spawned.disconnect(on_spawned)
	sv.queue_free()
	await _free_manager(um)

func _test_death() -> void:
	_set_night(false)
	var um := _make_manager()
	var worker := um.spawn_unit(W, Vector2(0, 0))
	um.spawn_unit(S, Vector2(0, 0))
	var target := _make_target(400.0)
	var job := Job.new(Job.Type.BUILD, target, 1000.0)
	JobBoard.post(job)
	await _frames(3)
	check(job.worker == worker, "ölmeden önce işte")
	var died: Array = []
	var pops: Array = []
	var on_died := func(u: Node) -> void: died.append(u)
	var on_pop := func(c: Dictionary) -> void: pops.append(c)
	EventBus.unit_died.connect(on_died)
	EventBus.population_changed.connect(on_pop)
	HealthComponent.of(worker).take_damage(10000.0)
	check(died.size() == 1 and died[0] == worker, "unit_died yayıldı")
	check(worker.state == Unit.State.DEAD, "DEAD durumu")
	check(not worker.is_in_group(Const.GROUP_UNITS), "ölü birlik gruptan çıktı")
	check(job.worker == null and JobBoard.open_jobs().has(job), "ölen işçi işi bıraktı")
	check(um.get_counts() == _cnt(0, 1), "ölümden sonra sayılar")
	check(pops.size() == 1 and pops[0] == _cnt(0, 1), "ölümde population_changed")
	await get_tree().create_timer(Unit.DEATH_LINGER_SEC + 0.2).timeout
	check(not is_instance_valid(worker), "ölü birlik silindi")
	EventBus.unit_died.disconnect(on_died)
	EventBus.population_changed.disconnect(on_pop)
	JobBoard.cancel(job)
	target.queue_free()
	await _free_manager(um)

func _test_defense() -> void:
	var um := _make_manager()
	for i in 3:
		um.spawn_unit(S, Vector2(i * 10.0, 0))
	await _frames(2)
	# Duvar ve kule yok: varsayılan sınırın (merkez ± bounds_fallback) iç tarafı, iki yana dengeli.
	var left := 0
	var right := 0
	for u: Unit in um.get_units(S):
		if u.defend_x < 0.0:
			left += 1
		else:
			right += 1
		check(absf(absf(u.defend_x) - (Settlement.config.bounds_fallback - um.setup.wall_inset)) <= 2.0 * um.setup.defend_spacing,
				"duvarsız savunma noktası: %s" % u.defend_x)
	check(left == 2 and right == 1, "askerler iki yana dengeli (2/1)")
	# Sol kule + sağ duvar.
	var tower := TOWER_SCENE.instantiate() as Watchtower
	tower.position = Vector2(-280, 0)
	add_child(tower)
	var wall := WALL_SCENE.instantiate() as Building
	wall.setup(WALL_DATA, null)
	wall.position = Vector2(350, 0)
	add_child(wall)
	EventBus.building_completed.emit(wall)
	await _frames(2)
	var at_tower := 0
	var at_wall := 0
	for u: Unit in um.get_units(S):
		if absf(u.defend_x - tower.get_defend_position().x) <= 2.0 * um.setup.defend_spacing:
			at_tower += 1
		elif absf(u.defend_x - (350.0 - um.setup.wall_inset)) < 0.1:
			at_wall += 1
	check(at_tower == 2 and at_wall == 1, "sol: kule (2), sağ: duvarın içi (1); kule %d duvar %d" % [at_tower, at_wall])
	check(is_equal_approx(um.wall_inner_x(1.0), 350.0 - um.setup.wall_inset), "sağ hat duvarın iç tarafı")
	# Kule sınırdan uzakta kalınca (dış duvar kuruldu) askerler dış duvara gider.
	var outer := WALL_SCENE.instantiate() as Building
	outer.setup(WALL_DATA, null)
	outer.position = Vector2(-900, 0)
	add_child(outer)
	EventBus.building_completed.emit(outer)
	await _frames(2)
	var at_outer := um.get_units(S).filter(func(u: Unit) -> bool: return u.defend_x < -850.0).size()
	check(at_outer == 2, "dış duvarı kuledeki askerler savunur (%d)" % at_outer)
	outer.free()
	EventBus.building_destroyed.emit(null)
	await _frames(2)
	# Gece askerler savunma noktasına gider.
	_set_night(true)
	EventBus.night_started.emit(DayNightManager.day)
	var in_place := false
	for i in 180:
		await get_tree().physics_frame
		in_place = um.get_units(S).all(func(u: Unit) -> bool: return u.state == Unit.State.DEFENDING and absf(u.global_position.x - u.defend_x) <= 6.0)
		if in_place:
			break
	check(in_place, "gece askerler savunma noktasında (DEFENDING)")
	_set_night(false)
	var patrolling := false
	for i in 150:  # devriye ucundaki mola (patrol_pause) dahil
		await get_tree().physics_frame
		patrolling = um.get_units(S).any(func(u: Unit) -> bool: return u.state == Unit.State.MOVING)
		if patrolling:
			break
	check(patrolling, "gündüz devriye")
	tower.queue_free()
	wall.queue_free()
	await _free_manager(um)

func _test_save_load() -> void:
	var um := _make_manager()
	var sv := SURVIVOR_SCENE.instantiate() as Survivor
	sv.survivor_id = "test_sv"
	sv.position = Vector2(800, 0)
	add_child(sv)
	await _frames(1)
	um.spawn_unit(W, Vector2(-50, 0))
	var s1 := um.spawn_unit(S, Vector2(70, 0))
	HealthComponent.of(s1).take_damage(13.0)
	um.rescue(sv)
	await _frames(1)
	check(um.is_in_group(Const.GROUP_SAVEABLE), "UnitManager saveable")
	var json := JSON.stringify(um.get_save_data())
	var data: Dictionary = JSON.parse_string(json)
	check(data.units.size() == 3 and data.rescued == ["test_sv"], "kayıt verisi: %s" % json)
	# Durumu boz, sonra yükle.
	um.change_role(W, S)
	sv.set_rescued(false)
	um.spawn_unit(S, Vector2(0, 0))
	var spawned := [0]
	var on_spawned := func(_u: Node) -> void: spawned[0] += 1
	EventBus.unit_spawned.connect(on_spawned)
	um.load_save_data(data)
	EventBus.unit_spawned.disconnect(on_spawned)
	check(spawned[0] == 0, "yüklemede unit_spawned yayılmaz")
	check(um.get_counts() == _cnt(2, 1), "yüklenen sayılar: %s" % [um.get_counts()])
	var soldier := um.get_units(S)[0] as Unit
	var saved_x := 0.0
	for d in data.units:
		if d.role == String(S):
			saved_x = float(d.x)
	check(absf(soldier.global_position.x - saved_x) < 0.5, "konum geri yüklendi")
	check(is_equal_approx(soldier.health.health, soldier.health.max_health - 13.0), "can geri yüklendi")
	check(sv.rescued and not sv.visible, "kurtarılmış hayatta kalan geri yüklendi")
	um.load_save_data(data)
	check(um.get_units().size() == 3, "ikinci yükleme çoğaltmaz")
	um.load_save_data({"units": [], "rescued": []})
	check(um.get_units().is_empty() and not sv.rescued, "boş kayıt: birlik yok, hayatta kalan geri geldi")
	sv.queue_free()
	await _free_manager(um)
