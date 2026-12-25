extends Node
## Kademeli kayıp (KARARLAR 109): canı biten asker silahını düşürüp köylü olur, vurulan köylü kampa kaçar; ikisi de
## geri kazanılır. Hikâye karakterleri, final gecesi ve süresi dolan enfeksiyon gerçek ölümdür.

const MAP := "res://scenes/world/test_map.tscn"
const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER
const D := Const.ROLE_DOCTOR
const E := Const.ROLE_ENGINEER

var failures := 0
var map: Node
var um: UnitManager
var player: Player
var camps: Array[SurvivorCamp] = []
var died: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (kayıp): ", msg)

func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec, HintStore.path]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	HintStore.path = "user://hints_kayip.cfg"
	HintStore.reset()
	var on_died := func(u: Node) -> void: died.append(u)
	EventBus.unit_died.connect(on_died)
	for t: Callable in [_test_soldier, _test_second_hit, _test_weapon_back, _test_weapon_rules, _test_camp_return, _test_camp_full,
			_test_specialists, _test_real_death, _test_night_save, _test_old_save, _test_guidance, _test_morale]:
		await _new_map()
		await t.call()
		await _free_map()
	EventBus.unit_died.disconnect(on_died)
	HintStore.reset()
	HintStore.path = old[2]
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	return failures

# --- Yardımcılar ---
func _reset() -> void:
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	JobBoard.reset()
	TechManager.reset()
	DayNightManager.reset()
	DayNightManager.running = false

## Karargâh'ı kurulu, başlangıç birliksiz, kampları boş harita.
func _new_map() -> void:
	_reset()
	died.clear()
	map = (load(MAP) as PackedScene).instantiate()
	um = map.get_node("Systems/UnitManager") as UnitManager
	um.spawn_start_units = false
	add_child(map)
	await _physics(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	(map.get_node("BuildSites/Headquarters") as BuildSite)._spawn_building(-1.0, {}, 1)
	camps.clear()
	for nm: String in ["KampBati", "KampDogu"]:
		var c := map.get_node("Regions/Baslangic/Camps/" + nm) as SurvivorCamp
		c.spawn_chance = 0.0
		c.load_save_data({"waiting": 0, "next": 10})
		camps.append(c)
	await _physics(2)

func _free_map() -> void:
	map.queue_free()
	await _physics(3)
	_reset()

## Geceyi başlatır; zombi doğmaz.
func _night() -> void:
	(map.get_node("Systems/WaveManager") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.phase_time = 5.0
	EventBus.night_started.emit(DayNightManager.day)

func _morning() -> void:
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0
	DayNightManager.day += 1
	EventBus.day_started.emit(DayNightManager.day)

func _spawn(role: StringName, n := 1, x := 20.0) -> Array[Unit]:
	var out: Array[Unit] = []
	for i in n:
		out.append(um.spawn_unit(role, Vector2(x + i * 10.0, 0.0)))
	return out

func _kill(u: Unit) -> void:
	u.health.take_damage(10000.0)

func _refugees() -> int:
	return camps[0].refugee_count() + camps[1].refugee_count()

func _waiting() -> Array[Survivor]:
	return camps[0].waiting() + camps[1].waiting()

# --- Asker silahını düşürür ---
func _test_soldier() -> void:
	_spawn(W, 2)
	_night()
	var u := _spawn(S, 1, 60.0)[0]
	var hud := map.get_node("UI/Hud") as Hud
	hud.tick_notices(1000.0)
	_kill(u)
	check(u.is_alive() and died.is_empty(), "canı biten asker ölmez")
	check(u.role == W and u.injured and not u.attack.enabled, "yaralı köylü oldu, savaşmaz")
	check(is_equal_approx(u.health.health, u.health.max_health * u.stats.disarmed_health_ratio) and not u.health.is_dead, "az canla ayakta: %.1f" % u.health.health)
	check(hud.notice_count() == 1 and hud.notice_text(0) == "Asker silahını düşürdü, içeri kaçıyor", "tek bildirim")
	check(um.weapons().size() == 1 and um.weapons()[0].is_visible_in_tree(), "silah yerde görünür")
	check(not Targeting.is_alive(u), "kaçarken hedef alınmaz")
	check(um.get_counts()[W] == 3 and Settlement.population() == 3, "nüfus değişmedi")
	var x0 := u.global_position.x
	await _physics(10)
	check(absf(u.global_position.x - SettlementBounds.hq_x(get_tree())) < absf(x0 - SettlementBounds.hq_x(get_tree())), "Karargâh'a koşuyor")
	u._safe_left = 0.01
	await _physics(3)
	check(u.is_sheltered() or Targeting.is_alive(u), "süre dolunca yeniden hedef olur (ya da içeri girmiştir)")
	# Duvarın dışında düşen silah içeride durur, asker içeri döner.
	var far := _spawn(S, 1, 1500.0)[0]
	_kill(far)
	var x := um.weapons()[1].global_position.x
	check(SettlementBounds.contains(get_tree(), x), "dışarıda düşen silah duvarın içinde: %.0f" % x)
	check(absf(x - um.weapons()[0].global_position.x) >= um.setup.weapon_gap, "silahlar üst üste binmez")
	for n in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
		if (n as Node2D).is_visible_in_tree():
			check(absf((n as Node2D).global_position.x - x) >= um.setup.weapon_gap, "silah bina noktasını örtmez")
	# Dış duvar düşmüşken silah iç duvarın dibine sıkışmaz: duvar önce seçilmesin.
	for nm: String in ["WallNearRight", "WallNearLeft"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	for from: float in [960.0, -960.0, 960.0]:
		var wx := um.drop_weapon(from).global_position.x
		for n in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
			if (n as Node2D).is_visible_in_tree():
				check(absf((n as Node2D).global_position.x - wx) >= um.setup.weapon_gap, "%s dibinde silah: %.0f" % [n.name, wx])
	# Boş yer yoksa en geniş aralığa konur, düştüğü yerde kalmaz.
	var stones: Array[Node] = []
	for i in 60:
		var it := Interactable.new()
		it.position.x = -462.0 + i * (44.0 if i < 8 else 20.0)
		add_child(it)
		stones.append(it)
	for w in um.weapons():
		w.free()
	var tight := um.drop_weapon(-462.0).global_position.x
	check(stones.all(func(s: Node) -> bool: return absf((s as Node2D).position.x - tight) >= 9.0), "sıkışıkta en boş yer: %.0f" % tight)
	for s in stones:
		s.free()
	await _physics(30)
	check(far.global_position.x < 1500.0 and far.is_alive(), "dışarıda kalan eve dönüyor")

# --- Aynı gece ikinci vuruş ---
func _test_second_hit() -> void:
	_spawn(W, 2)
	_night()
	var u := _spawn(S, 1, 60.0)[0]
	var fled: Array = []
	var on_fled := func(n: Node) -> void: fled.append(n)
	EventBus.unit_fled.connect(on_fled)
	_kill(u)
	_kill(u)
	check(fled == [u] and died.is_empty() and u.state == Unit.State.FLED, "ikinci vuruşta kampa kaçar")
	_kill(u)
	check(fled.size() == 1 and died.is_empty(), "kaçan yeniden vurulmaz")
	check(um.weapons().size() == 1, "tek silah düştü, çoğalmaz")
	check(not um.get_units().has(u) and Settlement.population() == 2 and _refugees() == 1, "nüfustan çıktı, kampın sırasında")
	check(_waiting().is_empty(), "gece kampta görünmez, o gece geri çağrılamaz")
	var w := um.weapons()[0]
	check(not w.can_interact(player) and not (w.get_node("Marker") as CanvasItem).visible, "silah gece alınamaz")
	await get_tree().create_timer(u.stats.flee_show_sec + 0.3).timeout
	check(not is_instance_valid(u), "kaçan ekrandan silindi")
	EventBus.unit_fled.disconnect(on_fled)
	# Çalışan köylü ilk vuruşta kaçar; işi ve yükü bırakır.
	var v := um.get_units(W)[0] as Unit
	v.set_cargo(Const.RES_WOOD, 3)
	_kill(v)
	check(v.state == Unit.State.FLED and v.cargo_amount == 0 and _refugees() == 2, "köylü ilk vuruşta kaçar")

# --- Silah sabah geri alınır ---
func _test_weapon_back() -> void:
	_spawn(W, 2)
	_night()
	var u := _spawn(S, 1, 60.0)[0]
	_kill(u)
	_morning()
	await _physics(2)
	var w := um.weapons()[0]
	check(w.can_interact(player) and (w.get_node("Marker") as CanvasItem).visible, "silah sabah alınabilir, işareti durur")
	check(w.pay_cost(player).is_empty() and w.get_prompt() == "Silahı geri ver: İşçi → Asker", "bedelsiz: %s" % w.get_prompt())
	var stock := ResourceManager.get_all().duplicate()
	w.interact(player)
	check(ResourceManager.get_all() == stock, "stok harcanmadı")
	var taker: Unit = null
	for v: Unit in um.get_units():
		if v.has_pending_role():
			taker = v
	check(taker != null and taker != u, "sağlam köylü çağrıldı, yaralı değil")
	check(is_instance_valid(w) and not w.can_interact(player) and um.weapons().is_empty(), "silah ikinci kez verilemez")
	if taker != null:
		taker.global_position.x = w.global_position.x
	await _physics(4)
	await get_tree().process_frame
	await get_tree().process_frame
	check(taker != null and taker.role == S and not is_instance_valid(w), "köylü silahı alıp asker oldu")
	# Almaya giderken vurulan köylü kampa kaçar, silah kaybolmaz ve çoğalmaz.
	_spawn(W, 2)
	var w2 := um.drop_weapon(60.0)
	check(um.take_weapon(w2), "ikinci silah verildi")
	for v: Unit in um.get_units():
		if v.has_pending_role():
			_kill(v)
	await _physics(3)
	# Eski silah çizim karesinde kalkar: yük altında bir çizim karesine birkaç fizik karesi sığar.
	await get_tree().process_frame
	await get_tree().process_frame
	check(um.weapons().size() == 1 and not is_instance_valid(w2) and _refugees() == 1, "yolda vurulanın silahı yeniden yerde")

func _test_weapon_rules() -> void:
	var w := um.drop_weapon(60.0)
	check(um.weapon_block() == &"no_unit" and w.get_prompt() == "Silahı alacak sağlam köylü yok", "köylü yok")
	var a := _spawn(W)[0]
	check(um.weapon_block() == &"last_worker" and not um.take_weapon(w), "son işçi silahlandırılmaz")
	var b := _spawn(W)[0]
	check(um.weapon_block() == &"", "iki işçi varken verilir (Kışla aranmaz)")
	a.set_injured(true, false)
	b.set_injured(true, false)
	check(um.weapon_block() == &"no_unit", "yaralılar silah alamaz")
	check(um.role_change_block(W, S) == &"no_unit", "yaralı askıya da çağrılmaz")

# --- Kampa kaçan geri çağrılır ---
func _test_camp_return() -> void:
	var units := _spawn(W, 3)
	_night()
	_kill(units[0])
	_morning()
	await _physics(3)
	check(_refugees() == 0 and _waiting().size() == 1, "sabah kampta bekliyor")
	var s := _waiting()[0]
	check(s.returning and s.role == W and s.get_title() == "Geri çağır: İşçi", "geri çağırma istemi: %s" % s.get_title())
	ResourceManager.add(Const.RES_FOOD, 5)
	var food := ResourceManager.get_amount(Const.RES_FOOD)
	var rescued := int(GameState.stats.rescued)
	s.interact(player)
	await _physics(2)
	check(um.get_counts()[W] == 3 and ResourceManager.get_amount(Const.RES_FOOD) == food - 2, "2 yiyecekle geri geldi")
	check(int(GameState.stats.rescued) == rescued, "yeni kurtarılmış sayılmaz")
	check(_waiting().is_empty(), "kamptan ayrıldı")
	# Nüfus doluyken geri çağrılamaz.
	var v := um.get_units()[0] as Unit
	_kill(v)
	_spawn(W, Settlement.population_cap() - Settlement.population())
	_morning()
	check(not _waiting()[0].has_room() and _waiting()[0].get_prompt() == "Yer yok: Karargâh'ı geliştir", "nüfus sınırı aşılmaz")

func _test_camp_full() -> void:
	camps[0].load_save_data({"waiting": 2, "next": 20})
	camps[1].load_save_data({"waiting": 1, "next": 20})
	camps[1].spawn_chance = 1.0
	_night()
	for u in _spawn(W, 6, -300.0):
		_kill(u)
	check(camps[0].refugee_count() + camps[1].refugee_count() == 6, "altısı da sırada")
	_morning()
	check(camps[0].waiting_count() == 2 and camps[1].waiting_count() == 2, "kamp sınırı aşılmaz")
	check(_refugees() == 5, "yer bulamayan sırada: %d" % _refugees())
	for c in camps:
		for s in c.waiting():
			c._people.remove_child(s)
			s.free()
	_night()
	_morning()
	check(_refugees() == 1 and _waiting().size() == 4 and _waiting().all(func(s: Survivor) -> bool: return s.returning), "yer açılınca sıradakiler oturur, yabancı gelmez")

func _test_specialists() -> void:
	_spawn(W, 2)
	_night()
	var eng := _spawn(E)[0]
	var doc := _spawn(D)[0]
	for u: Unit in um.get_units(W) + [eng, doc]:
		_kill(u)
	check(died.is_empty() and um.get_units().is_empty(), "mühendis ve doktor da kaçar")
	_morning()
	var roles := _waiting().map(func(s: Survivor) -> StringName: return s.role)
	check(roles.has(E) and roles.has(D), "uzmanlar rolüyle bekler: %s" % [roles])
	ResourceManager.add(Const.RES_FOOD, 20)
	for s in _waiting():
		if s.role == E:
			check(s.get_prompt() == "Geri çağır (2 yiyecek)", "istem: %s" % s.get_prompt())
			s.interact(player)
	check(um.get_counts()[E] == 1, "mühendis rolüyle döndü")

# --- Gerçek ölüm ---
func _test_real_death() -> void:
	_spawn(W, 2)
	var director := StoryDirector.find(get_tree())
	var leyla := _spawn(D)[0]
	um.rescued_ids.append("leyla")
	EventBus.survivor_rescued.emit(leyla)
	check(director.is_character(leyla), "Leyla izleniyor")
	_kill(leyla)
	check(died == [leyla] and StoryState.has_flag(&"leyla_oldu") and _refugees() == 0, "hikâye karakteri gerçekten ölür")
	died.clear()
	var sick := _spawn(S)[0]
	sick.set_infected(true, false)
	sick.infected_days = um.infection_config.death_days - 1
	sick.advance_infection_day()
	check(died == [sick] and um.weapons().is_empty(), "süresi dolan enfeksiyon öldürür")
	died.clear()
	StoryState.set_flag(&"final_gecesi")
	var day_soldier := _spawn(S)[0]
	_kill(day_soldier)
	check(died.is_empty() and um.weapons().size() == 1, "final gününün gündüzü sıradandır")
	_night()
	var s := _spawn(S)[0]
	var w := um.get_units(W)[0] as Unit
	_kill(s)
	_kill(w)
	check(died == [s, w] and um.weapons().size() == 1 and _refugees() == 0, "final gecesinde ölüm gerçektir")

# --- Kayıt ---
func _round_trip() -> void:
	var data: Dictionary = {}
	for n: Node in [um, camps[0], camps[1]]:
		data[n.get_save_id()] = JSON.parse_string(JSON.stringify(n.get_save_data()))
	um.load_save_data({})
	for c in camps:
		c.load_save_data({})
	for n: Node in [um, camps[0], camps[1]]:
		n.load_save_data(data[n.get_save_id()])

func _test_night_save() -> void:
	_spawn(W, 3)
	_night()
	var a := _spawn(S, 1, 60.0)[0]
	_spawn(S, 1, -60.0)
	_kill(a)
	_kill(um.get_units(W)[0] as Unit)
	_kill(_spawn(E)[0])
	var x := um.weapons()[0].global_position.x
	var counts := um.get_counts()
	var refugees := _refugees()
	check(refugees == 2, "iki kişi kaçtı")
	_round_trip()
	await _physics(2)
	check(um.get_counts() == counts, "gece ortasında kayıt: %s" % [um.get_counts()])
	check(um.weapons().size() == 1 and absf(um.weapons()[0].global_position.x - x) < 1.0, "silah yerinde")
	check(_refugees() == refugees, "kaçanlar sırada")
	check(um.get_injured().size() == 1 and (um.get_injured()[0] as Unit).role == W, "silahsız asker yaralı köylü olarak yüklendi")
	_morning()
	_round_trip()
	await _physics(2)
	check(_waiting().size() == 2 and _waiting().all(func(s: Survivor) -> bool: return s.returning) \
			and _waiting().any(func(s: Survivor) -> bool: return s.role == E), "kampta bekleyenler rolüyle yüklendi")
	# Silahı almaya yürürken: birlik asker olarak yazılır, silah yazılmaz.
	um.take_weapon(um.weapons()[0])
	var soldiers := int(um.get_counts()[S])
	_round_trip()
	await _physics(2)
	check(int(um.get_counts()[S]) == soldiers + 1 and um.weapons().is_empty(), "yoldaki silah çoğalmaz, yitmez")

func _test_old_save() -> void:
	um.drop_weapon(50.0)
	um.load_save_data({"units": [{"role": "soldier", "x": 10.0, "y": 0.0, "health": 40.0}], "rescued": []})
	camps[0].load_save_data({"waiting": 2, "next": 7})
	check(um.weapons().is_empty() and um.get_counts()[S] == 1, "eski kayıtta yerde silah yok")
	check(camps[0].waiting_count() == 2 and camps[0].waiting().all(func(s: Survivor) -> bool: return s.role == W and not s.returning) \
			and camps[0].refugee_count() == 0, "eski kampta yalnız işçiler")

# --- Yönlendirme ve ipucu ---
func _test_guidance() -> void:
	for nm: String in ["WallNearLeft", "WallNearRight"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	_spawn(W, 4)
	_night()
	_kill(_spawn(S, 1, 60.0)[0])
	_kill(um.get_units(W)[0] as Unit)
	var hints := get_tree().get_first_node_in_group(HintOverlay.GROUP) as HintOverlay
	check(not hints.queued_hints().has(HintOverlay.WEAPON), "gece ipucu yok")
	_morning()
	await _physics(2)
	var seen := hints.queued_hints()
	seen.append(hints.current_id())
	check(seen.has(HintOverlay.WEAPON) and seen.has(HintOverlay.REFUGEE), "sabah iki ipucu sırada: %s" % [seen])
	var next := NightPrep.step(get_tree())
	check(not next.is_empty() and next[0] == &"weapon" and next[1] == Array(um.weapons()), "hazırlık önce silahı gösterir: %s" % [next])
	check(NightPrep.step_text(get_tree()) == "Geceye hazırlan: yerdeki silahı birine ver", "satır: %s" % NightPrep.step_text(get_tree()))
	# 10. günden sonra yıkılan giderilmeden lider uzağa yollanmaz; giderilince aynı gün yollanır.
	var qm := QuestManager.find(get_tree())
	var active: Array = qm._active.duplicate(true)
	const FAR := &"bolum9_gercek"
	RegionManager.unlock(&"sehir")
	qm._active.assign([{"id": FAR, "objective": 1, "progress": 0}])
	player.health.set_health(player.health.max_health)
	var day := DayNightManager.day
	var clock := DayNightManager.phase_time
	DayNightManager.phase_time = 1.0
	player.global_position.x = SettlementBounds.hq_x(get_tree())
	DayNightManager.day = DayTrip.CONFIG.prep_first_from_day - 1
	check(not qm.is_deferred(FAR), "ilk günlerde yerdeki silah yolu kapatmaz")
	DayNightManager.day = DayTrip.CONFIG.prep_first_from_day + 1
	check(NightPrep.is_broken(get_tree()) and qm.is_deferred(FAR), "yerde silah varken uzağa yollanmaz")
	# Bitişikteki bina silahın seçilmesini engellemez (satır silahı istiyorken).
	qm._active.assign([{"id": &"bolum7_yardim", "objective": 1, "progress": 0}])
	var weapon := um.weapons()[0]
	var wall := map.get_node("BuildSites/WallNearLeft") as BuildSite
	var at := weapon.global_position.x
	weapon.global_position.x = wall.global_position.x + 24.0
	player.global_position.x = wall.global_position.x
	check(qm.main_targets().has(weapon) and player.pick_target([wall, weapon]) == weapon, "duvarın dibindeki silah seçilir")
	weapon.global_position.x = at
	player.global_position.x = SettlementBounds.hq_x(get_tree())
	qm._active.assign([{"id": FAR, "objective": 1, "progress": 0}])
	um.weapons()[0].interact(player)
	check(NightPrep.step(get_tree()).is_empty() or NightPrep.step(get_tree())[0] != &"weapon", "silah verilince adım düşer")
	check(not qm.is_deferred(FAR), "silah verilince yol aynı gün açılır")
	ResourceManager.add(Const.RES_WOOD, 20)
	check(not qm.is_deferred(FAR), "hiç kurulmamış duvar yolu kapatmaz")
	wall.building.health.take_damage(99999.0)
	await _physics(2)
	check(wall.was_destroyed and qm.is_deferred(FAR) and NightPrep.step(get_tree())[0] == &"walls", "yıkık duvar kurulmadan uzağa yollanmaz")
	wall.load_save_data(JSON.parse_string(JSON.stringify(wall.get_save_data())))
	check(wall.was_destroyed, "yıkık olduğu kayıtta kalır")
	wall._spawn_building(-1.0, {}, 1)
	check(not wall.was_destroyed and not qm.is_deferred(FAR) and not wall.get_save_data().has("was_destroyed"), "kurulunca yol açılır")
	await _test_held(qm, wall, FAR)
	qm._active.assign(active)
	DayNightManager.day = day
	DayNightManager.phase_time = clock

## Yıkılan duvar hikâyeyi iki gün üst üste durdurmaz; asker azalınca satır silahlandırmayı söyler; uzak hedefin bedeli
## yıkık duvarı bekletmez.
func _test_held(qm: QuestManager, wall: BuildSite, far: StringName) -> void:
	DayNightManager.day = 31
	DayNightManager.phase_time = 1.0
	player.global_position.x = SettlementBounds.hq_x(get_tree())
	for type: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_AMMO, Const.RES_FOOD]:
		ResourceManager.spend({type: ResourceManager.get_amount(type)})
	ResourceManager.add(Const.RES_METAL, 10)
	ResourceManager.add(Const.RES_AMMO, 10)
	(map.get_node("BuildSites/Barracks") as BuildSite)._spawn_building(-1.0, {}, 1)
	_spawn(W, 9)
	var step := NightPrep.step(get_tree())
	check(not step.is_empty() and step[0] == &"arm" and NightPrep.is_broken(get_tree()) and qm.is_deferred(far), "asker azken önce silahlandırma: %s" % [step])
	_spawn(S, DayTrip.CONFIG.prep_min_soldiers)
	check(not NightPrep.is_broken(get_tree()) and not qm.is_deferred(far), "yeterince asker varken yol açık")
	wall.building.health.take_damage(99999.0)
	await _physics(2)
	# Yol engelinin bedeli ayrılmaz: 6 odunla da, 12 odunla da önce duvar.
	var cost := int(wall.pay_cost(player)[Const.RES_WOOD])
	for wood: int in [cost, cost + 6, cost + 11]:
		ResourceManager.spend({Const.RES_WOOD: ResourceManager.get_amount(Const.RES_WOOD)})
		ResourceManager.add(Const.RES_WOOD, wood)
		check(qm.is_deferred(far) and qm._reserve(far).is_empty() and qm.main_targets().has(wall), "%d odunla satır yıkık duvarı gösterir: %s" % [wood, qm.guide(far).description])
	# İç duvar yıkıkken muafiyet yok (KARARLAR 113): art arda günlerde de bekler, ama en çok `prep_hold_max_days` gün.
	check(not NightPrep.is_stable(get_tree()), "iç duvarı yıkık yerleşim ayakta sayılmaz")
	for d in range(1, DayTrip.CONFIG.prep_hold_max_days):
		DayNightManager.day = 31 + d
		check(qm.is_deferred(far), "iç duvar yıkıkken %d. gün de bekler" % (d + 1))
	# Gidermek geç bitti: sıradan günde hedef yarına kalır.
	var late := DayNightManager.day_length * 0.6
	DayNightManager.phase_time = late
	wall._spawn_building(-1.0, {}, 1)
	check(not NightPrep.is_broken(get_tree()) and qm.is_deferred(far), "geç biten onarımdan sonra hedef yarına kalır")
	wall.building.health.take_damage(99999.0)
	await _physics(2)
	# Sınırdan sonraki gün: yıkılan yine önce giderilir, ama giderilince hedef saate bakılmadan açılır (hikâye durmaz).
	DayNightManager.day = 31 + DayTrip.CONFIG.prep_hold_max_days
	DayNightManager.phase_time = 1.0
	check(qm.is_deferred(far) and qm.main_targets().has(wall), "sınırdan sonra da önce yıkık duvar")
	DayNightManager.phase_time = late
	check(qm.is_deferred(far), "geç saatte de önce duvar")
	wall._spawn_building(-1.0, {}, 1)
	# KARARLAR 117: giderildikten sonra da ayakta olmayan yerleşimde (sağlam asker az) valf açılmaz; `prep_hold_hard_days`'ten sonra açılır.
	var hurt := um.get_units(S)
	var ammo := ResourceManager.get_amount(Const.RES_AMMO)
	ResourceManager.spend({Const.RES_AMMO: ammo})  # askı ödenemez: giderilecek bir şey kalmaz
	for u: Unit in hurt:
		u.injured = true
	check(not NightPrep.is_broken(get_tree()) and not NightPrep.is_stable(get_tree()) and qm.is_deferred(far), "asker azken valf açılmaz: %s" % qm.guide(far).description)
	var held := qm._trip._held_days
	qm._trip._held_days = DayTrip.CONFIG.prep_hold_hard_days + 1
	qm._trip._calls.clear()
	check(not qm.is_deferred(far), "kesin sınırdan sonra asker azken de açılır (hikâye durmaz)")
	qm._trip._held_days = held
	qm._trip._overdue_day = 0
	qm._trip._calls.clear()
	ResourceManager.add(Const.RES_AMMO, ammo)
	for u: Unit in hurt:
		u.injured = false
	check(not qm.is_deferred(far) and qm.guide(far).description.contains("gecelersin"), "giderilince geç de olsa yol açılır: %s" % qm.guide(far).description)
	# Sayaçlar kayda girer: yüklemeden sonra üst üste bekleme sıfırlanmaz.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(qm._trip.get_save_data()))
	var fresh := DayTrip.new()
	fresh.load_save_data(kept)
	check(fresh._held_days == qm._trip._held_days and fresh._hold_day == qm._trip._hold_day and fresh._overdue_day == qm._trip._overdue_day, "yıkık yerleşim sayaçları kayıtta: %s" % [kept])
	fresh.load_save_data({})
	check(fresh._held_days == 0 and fresh._recall_day == 0, "eski kayıtta sayaçlar sıfırdan başlar")
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(qm.is_deferred(far), "gece yola çıkılmaz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 1.0
	# Yalnız dış duvarı yıkılan, askeri yeten yerleşimde ikinci gün beklenmez.
	var outer := map.get_node("BuildSites/WallLeft") as BuildSite
	outer.set_revealed(true)
	outer._spawn_building(-1.0, {}, 1)
	await _physics(2)
	outer.building.health.take_damage(99999.0)
	await _physics(2)
	ResourceManager.add(Const.RES_WOOD, 60)
	ResourceManager.add(Const.RES_METAL, 60)
	qm._trip = DayTrip.new()
	DayNightManager.day = 40
	check(outer.was_destroyed and NightPrep.is_broken(get_tree()) and NightPrep.is_stable(get_tree()), "dış duvar yıkık, yerleşim ayakta")
	check(qm.is_deferred(far), "ilk gün önce duvar")
	DayNightManager.day = 41
	check(not qm.is_deferred(far), "ayaktaki yerleşimde ikinci gün beklemez")
	# Aynı durumda asker azsa muafiyet yok.
	var soldiers := um.get_units(S)
	for u: Unit in soldiers:
		u.injured = true
	check(not NightPrep.is_stable(get_tree()) and qm.is_deferred(far), "sağlam asker azken ikinci gün de bekler")
	for u: Unit in soldiers:
		u.injured = false
	check(not qm.is_deferred(far), "askerler iyileşince yol açılır")
	qm._trip._went_out = true
	DayNightManager.day = 42
	check(qm.is_deferred(far), "dün yola çıkılabildiyse bugün önce duvar")
	await _test_recall(qm, outer, far)

## KARARLAR 117: sabahı dışarıda karşılayan lider hasarlı yerleşime çağrılır, o gün yeniden yollanmaz; sağlam yerleşime
## çağrılmaz; `recall_gap_days` içinde ikinci kez çağrılmaz; hedefin dibindeki geri çevrilmez.
func _test_recall(qm: QuestManager, outer: BuildSite, far: StringName) -> void:
	var hq_x := SettlementBounds.hq_x(get_tree())
	var goal := qm._trip_x(far)
	var out := hq_x + (goal - hq_x) * 0.5
	check(absf(goal - hq_x) > DayTrip.CONFIG.trip_home_px * 3.0 and outer.was_destroyed, "sınama kurulumu: hedef uzak, dış duvar yıkık")
	# Bedeli yetmeyen yıkım da hasardır.
	for type: StringName in [Const.RES_WOOD, Const.RES_METAL]:
		ResourceManager.spend({type: ResourceManager.get_amount(type)})
	check(not NightPrep.is_broken(get_tree()) and NightPrep.is_damaged(get_tree()), "ödenemeyen yıkık duvar: giderilemez ama hasarlı")
	qm._trip = DayTrip.new()
	DayNightManager.day = 51
	DayNightManager.phase_time = 1.0
	player.global_position.x = out
	qm._trip.day_started(get_tree())
	check(qm.is_deferred(far) and qm.guide(far).description == "Yerleşim hasar aldı: önce eve dön", "dışarıda sabahlayan hasarlı yerleşime çağrılır: %s" % qm.guide(far).description)
	check(DayTrip.is_home(get_tree(), qm.target_x(far, out)), "ok yerleşimi gösterir: %.0f" % qm.target_x(far, out))
	player.global_position.x = hq_x
	check(qm.is_deferred(far), "eve varınca o gün yeniden yollanmaz")
	# Ertesi gün evde uyanır: olağan kurallar (ödenemeyen yıkım bekletmez).
	DayNightManager.day = 52
	qm._trip.day_started(get_tree())
	check(not qm.is_deferred(far), "ertesi gün yol açık")
	# Yeniden yolda sabahlarsa hemen ikinci kez çağrılmaz (uzun yol yarıda kesilmesin).
	DayNightManager.day = 53
	player.global_position.x = out
	qm._trip.day_started(get_tree())
	check(not qm.is_deferred(far), "aralık dolmadan ikinci kez çağrılmaz")
	# Aralık dolunca yine çağrılır; hedefin dibindeki geri çevrilmez.
	DayNightManager.day = 51 + DayTrip.CONFIG.recall_gap_days
	player.global_position.x = goal - 100.0
	qm._trip.day_started(get_tree())
	check(not qm.is_deferred(far), "hedefin dibindeki geri çevrilmez")
	qm._trip = DayTrip.new()
	player.global_position.x = out
	qm._trip.day_started(get_tree())
	check(qm.is_deferred(far), "yolun ortasındaki çağrılır")
	# Sağlam yerleşim: çağrılmaz.
	ResourceManager.add(Const.RES_WOOD, 60)
	ResourceManager.add(Const.RES_METAL, 60)
	outer._spawn_building(-1.0, {}, 1)
	await _physics(2)
	qm._trip = DayTrip.new()
	DayNightManager.day = 61
	qm._trip.day_started(get_tree())
	check(not NightPrep.is_damaged(get_tree()) and not qm.is_deferred(far), "sağlam yerleşime çağrılmaz: %s" % qm.guide(far).description)
	player.global_position.x = hq_x

func _test_morale() -> void:
	var me := um.get_node("MoraleEvents") as MoraleEvents
	DayNightManager.day = 10
	_spawn(W, 3)
	_night()
	var m := Settlement.morale
	_kill(_spawn(S)[0])
	check(is_equal_approx(Settlement.morale, m) and me.night_deaths == 0, "silah düşürmek kayıp sayılmaz")
	_kill(um.get_units(W)[0] as Unit)
	check(is_equal_approx(Settlement.morale, m + me.config.unit_fled) and me.config.unit_fled > me.config.unit_died, "kaçış ölümden az üzer")
	m = Settlement.morale
	_morning()
	check(Settlement.morale <= m, "kaçış olan gece kayıpsız sayılmaz")
	m = Settlement.morale
	ResourceManager.add(Const.RES_FOOD, 20)
	_waiting()[0].interact(player)
	check(is_equal_approx(Settlement.morale, m), "geri çağırmak moral vermez")
