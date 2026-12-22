extends Node
## Aşama 1a: köylüler kendiliğinden toplar (GATHER), yükü Karargâh'a taşır; yığınlar sabah yenilenir.
## Toplama ve üretim aynı ihtiyaç ölçeğinde yarışır, biri öbürünü aç bırakmaz.

const MAP := "res://scenes/world/test_map.tscn"
const WOOD_SCENE := preload("res://scenes/world/pickups/wood_pickup.tscn")
const FOOD_SCENE := preload("res://scenes/world/pickups/food_pickup.tscn")
const FUEL_SCENE := preload("res://scenes/world/pickups/fuel_pickup.tscn")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (toplama): ", msg)

func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func _reset() -> void:
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	DayNightManager.reset()

func _set_stock(wood: int, metal: int, food: int) -> void:
	var all := ResourceManager.get_all()
	ResourceManager.spend(all)
	ResourceManager.add(Const.RES_WOOD, wood)
	ResourceManager.add(Const.RES_METAL, metal)
	ResourceManager.add(Const.RES_FOOD, food)

func _pile(scene: PackedScene, x: float) -> ResourcePickup:
	var p := scene.instantiate() as ResourcePickup
	add_child(p)
	p.global_position = Vector2(x, 0)
	return p

# --- Yığın: alma, yenilenme, kayıt ---
func _test_pile() -> void:
	_reset()
	var p := _pile(WOOD_SCENE, 0.0)
	check(p.units_max() == 6 and p.units_left() == 6, "yığın 6 birim")
	check(p.take(4) == 4 and p.units_left() == 2 and p.remaining == 1, "birim birim alınır")
	check(p.take(5) == 2 and p.is_depleted() and not p.visible, "olandan fazlası alınamaz, biten gizlenir")
	EventBus.day_started.emit(1)
	check(p.units_left() == 0, "aynı gün yenilenmez")
	EventBus.day_started.emit(2)
	check(p.units_left() == 3 and p.visible and p.can_interact(null), "tükenen yığın sabah yarı yarıya dolar (%d)" % p.units_left())
	EventBus.day_started.emit(2)
	check(p.units_left() == 3, "aynı sabah iki kez dolmaz")
	EventBus.day_started.emit(3)
	EventBus.day_started.emit(4)
	check(p.units_left() == 6, "tam miktarı aşmaz")
	# Kayıt: sabah kaydı yenilenmeden önce alınmışsa o günün payı yüklemede verilir; bir kez.
	DayNightManager.day = 5
	p.load_save_data({"remaining": 0, "taken": 0, "day": 4})
	check(p.units_left() == 3, "eksik kalan sabah payı yüklemede verilir")
	p.load_save_data(p.get_save_data())
	check(p.units_left() == 3, "aynı günün kaydı yeniden doldurmaz")
	p.load_save_data({"remaining": 0})
	check(p.units_left() == 0, "eski kayıt (gün yok) olduğu gibi açılır")
	var fuel := _pile(FUEL_SCENE, 50.0)
	check(fuel.job == null, "yakıt köylü işi açmaz")
	fuel.interact(null)
	EventBus.day_started.emit(6)
	check(fuel.is_depleted(), "yakıt yığını yenilenmez")
	var job := p.job
	p.free()
	check(not JobBoard.open_jobs().has(job), "yığın silinince işi panodan kalkar")
	fuel.free()

## Yığın gün içinde de azar azar dolar, nüfusla hızlanır; menzil dışındaki dolmaz.
func _test_regrow() -> void:
	_reset()
	var cfg := ResourcePickup.CONFIG
	check(is_equal_approx(cfg.refill_factor(2), 1.0) and cfg.refill_factor(6) > 1.0 and cfg.refill_factor(500) == cfg.refill_max_factor, "yenilenme nüfusla büyür, sınırlıdır")
	var p := _pile(WOOD_SCENE, 0.0)
	var far := _pile(WOOD_SCENE, 5000.0)
	p.take(6)
	far.take(6)
	DayNightManager.phase_time = cfg.regrow_sec - 1.0
	p._process(0.0)
	check(p.units_left() == 0, "süre dolmadan dolmaz")
	DayNightManager.phase_time = cfg.regrow_sec + 1.0
	p._process(0.0)
	far._process(0.0)
	var got := p.units_left()
	check(got > 0 and got < 6 and far.units_left() == 0, "gün içinde bir pay dolar (%d)" % got)
	p._process(0.0)
	check(p.units_left() == got, "aynı pay iki kez verilmez")
	p.load_save_data(p.get_save_data())
	p._process(0.0)
	check(p.units_left() == got, "yükleme payı yinelemez")
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.phase_time = 60.0
	p._process(0.0)
	check(p.units_left() == got, "gece dolmaz")
	p.free()
	far.free()
	_reset()

## İşçi elindeki işi, seçim puanıyla aynı ölçüde kıyaslar: kalabalık bir kaynağa geçmek için toplamayı
## 0,3 saniyede bir bırakıp yeniden almaz (yük hiç hazır olmuyordu).
func _test_no_switch_loop() -> void:
	_reset()
	Settlement.hq_level = 1
	for t in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
		ResourceManager.set_capacity(t, 30 if t == Const.RES_METAL else 50)
	_set_stock(0, 11, 50)
	var metal := _pile(preload("res://scenes/world/pickups/metal_pickup.tscn"), 0.0)
	var woods: Array[ResourcePickup] = []
	var others: Array[Node] = []
	for i in 3:
		woods.append(_pile(WOOD_SCENE, 150.0 + i * 40.0))
	for i in 4:
		others.append(Node.new())
		woods[i / 2].job.add_worker(others[i])
	var um := (load("res://scenes/systems/unit_manager.tscn") as PackedScene).instantiate() as UnitManager
	um.spawn_start_units = false
	add_child(um)
	var u := um.spawn_unit(Const.ROLE_WORKER, Vector2.ZERO)
	metal.job.add_worker(u)
	u._take_job(metal.job)
	check(woods[2].job.score() > metal.job.score() + Unit.INCOME_SWITCH_MARGIN, "ham aciliyet geçişi isterdi (düzen geçerli)")
	check(await _wait(func() -> bool: return u.cargo_amount > 0, 6.0) and u.cargo_type == Const.RES_METAL, "kalabalık kaynağa karşın yük hazır olur")
	u.free()
	um.free()
	for n: Node in others:
		n.free()
	metal.free()
	for p in woods:
		p.free()
	_reset()

# --- İş seçimi: ihtiyaç, menzil, tehlike ---
func _test_choice() -> void:
	_reset()
	Settlement.hq_level = 1
	for t in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
		ResourceManager.set_capacity(t, 50)
	var farm := (load("res://data/buildings/farm.tres") as BuildingData).scene.instantiate() as ProductionBuilding
	farm.data = load("res://data/buildings/farm.tres")
	add_child(farm)
	farm.global_position = Vector2(-100, 0)
	var wood := _pile(WOOD_SCENE, 100.0)
	var w := Node.new()
	var pick := func() -> Job: return JobBoard.peek_best(w, Vector2.ZERO, Unit.INCOME_JOBS)
	_set_stock(5, 0, 40)
	check(pick.call() == wood.job, "odun azken toplama seçilir")
	_set_stock(40, 0, 5)
	check((pick.call() as Job).type == Job.Type.PRODUCE, "yiyecek azken çiftlik seçilir")
	_set_stock(49, 0, 48)
	check((pick.call() as Job).type == Job.Type.PRODUCE and wood.need_score() < 0.0, "yüke yer yokken toplanmaz, üretim sürer")
	_set_stock(20, 0, 50)
	check(pick.call() == wood.job, "depo doluyken üretim beklemez, toplanır")
	# Aynı ihtiyaçta ikinci işçi öbür kaynağa gider.
	_set_stock(20, 0, 20)
	var first := JobBoard.claim_nearest(w, Vector2.ZERO, Unit.INCOME_JOBS)
	var w2 := Node.new()
	var second := JobBoard.claim_nearest(w2, Vector2.ZERO, Unit.INCOME_JOBS)
	check(first != null and second != null and first.product != second.product, "eşit ihtiyaçta iki işçi iki ayrı kaynağa")
	JobBoard.release(first)
	JobBoard.release(second)
	# Menzil, akşam, zombi, Karargâh.
	_set_stock(0, 0, 0)
	var edge := SettlementBounds.edge_x(get_tree(), 1.0)
	wood.global_position.x = edge + ResourcePickup.CONFIG.max_outside
	check(wood.need_score() > 0.0, "sınırın 200 px dışı menzilde")
	DayNightManager.phase_time = DayNightManager.day_length - 5.0
	check(wood.need_score() < 0.0, "akşama az kala dışarı çıkılmaz")
	DayNightManager.phase_time = 0.0
	wood.global_position.x += 1.0
	check(wood.need_score() < 0.0, "daha uzağı oyuncuya kalır")
	wood.global_position.x = 100.0
	var z := (load("res://scenes/enemies/zombie.tscn") as PackedScene).instantiate() as Node2D
	z.position = Vector2(180, 0)
	add_child(z)
	TargetIndex.invalidate()
	check(wood.need_score() < 0.0, "yanında zombi olan yığına gidilmez")
	z.free()
	TargetIndex.invalidate()
	Settlement.hq_level = 0
	check(wood.need_score() < 0.0, "ilk gün Karargâh'tan önce toplanmaz")
	DayNightManager.day = 2
	check(wood.need_score() > 0.0, "sonraki günlerde Karargâh yıkıksa da toplanır")
	w.free()
	w2.free()
	wood.free()
	farm.free()

# --- Harita: ilk gün, öncelik, dolu depo, kayıt ---
func _new_map() -> Node:
	_reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	return map

func _open_ring(map: Node) -> void:
	for nm in ["Headquarters", "WallNearLeft", "WallNearRight"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()

## Kabul ölçütü 2: iki köylü ilk gün oyuncu dokunmadan en az 20 odun getirir.
func _test_first_day() -> void:
	var map: Node = await _new_map()
	var um := map.get_node("Systems/UnitManager") as UnitManager
	await get_tree().physics_frame
	check(um.get_units().all(func(u: Unit) -> bool: return u.job == null), "Karargâh'tan önce köylü toplamaya gitmez")
	_set_stock(0, 4, 10)
	# Açılıştaki Karargâh ve duvar inşaatı kadar süre geçmiş sayılır.
	DayNightManager.phase_time = 60.0
	_open_ring(map)
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	var farthest := 0.0
	var carried := false
	var bounds := SettlementBounds.edges(get_tree())
	while not DayNightManager.is_night():
		await get_tree().physics_frame
		for u: Unit in um.get_units():
			farthest = maxf(farthest, maxf(bounds.x - u.global_position.x, u.global_position.x - bounds.y))
			if u.cargo_amount > 0:
				carried = carried or (u.get_node("Cargo") as Sprite2D).visible
	var gathered := ResourceManager.get_amount(Const.RES_WOOD)
	print("  ilk gün iki köylü: %d odun, %d metal, %d yiyecek; en uzak %.0f px" % [gathered,
			ResourceManager.get_amount(Const.RES_METAL) - 4, ResourceManager.get_amount(Const.RES_FOOD) - 10, farthest])
	check(gathered >= 20, "iki köylü ilk gün en az 20 odun getirir (%d)" % gathered)
	check(carried, "yük sırtta görünür")
	check(farthest <= ResourcePickup.CONFIG.max_outside + 20.0, "köylüler sınırdan 200 px'ten uzağa çıkmaz (%.0f)" % farthest)
	check(um.get_units().all(func(u: Unit) -> bool: return SettlementBounds.contains(get_tree(), u.global_position.x)), "gece başlarken herkes içeride")
	Engine.time_scale = old_scale
	map.free()
	await _frames(2)

func _wait(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()

func _test_carry() -> void:
	var map: Node = await _new_map()
	var um := map.get_node("Systems/UnitManager") as UnitManager
	_set_stock(10, 30, 30)
	_open_ring(map)
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	var loaded := func() -> Array: return um.get_units().filter(func(u: Unit) -> bool: return u.cargo_amount > 0)
	check(await _wait(func() -> bool: return not loaded.call().is_empty(), 30.0), "köylü yük alır")
	var u := loaded.call()[0] as Unit
	await get_tree().physics_frame
	check(u.cargo_type == Const.RES_WOOD and u.job == null and u.state == Unit.State.RETURNING, "yük alan işi bırakıp döner")
	# Kayıt: yük kaybolmaz.
	var data: Dictionary = JSON.parse_string(JSON.stringify(um.get_save_data()))
	check((data.units as Array).any(func(d: Dictionary) -> bool: return int(d.cargo_amount) == u.cargo_amount and d.cargo_type == "wood"), "yük kayda yazılır")
	# İnşaat toplamadan önce gelir; yük sırtta kalır, sonra teslim edilir.
	var site := map.get_node("BuildSites/WoodWorkshop") as BuildSite
	site.interact(null)
	check(site.state == BuildSite.State.BUILDING, "atölye başlar")
	var stock := ResourceManager.get_amount(Const.RES_WOOD)
	check(await _wait(func() -> bool: return site.job != null and site.job.worker_count() == 2, 3.0), "iki köylü de inşaata koşar")
	check(ResourceManager.get_amount(Const.RES_WOOD) == stock and u.cargo_amount > 0, "yük sırtta kalır")
	check(await _wait(func() -> bool: return u.cargo_amount == 0, 30.0), "inşaattan sonra yük teslim edilir")
	check(site.state == BuildSite.State.BUILT and ResourceManager.get_amount(Const.RES_WOOD) > stock, "bina bitti, yük stoğa girdi")
	# Kayıttan yük geri gelir; eski kayıtta alan yoksa yük yoktur.
	um.load_save_data(data)
	check(loaded.call().size() >= 1, "yük kayıttan geri gelir")
	for d in data.units:
		(d as Dictionary).erase("cargo_type")
		(d as Dictionary).erase("cargo_amount")
	um.load_save_data(data)
	check(loaded.call().is_empty() and um.get_units().size() == 2, "eski birlik kaydı yüksüz açılır")
	# Depoya sığmayan yük yığınına döner.
	var pile := map.get_node("Regions/Baslangic/Pickups/WoodL1") as ResourcePickup
	pile.load_save_data({"remaining": 1})
	ResourceManager.add(Const.RES_WOOD, ResourceManager.free_space(Const.RES_WOOD) - 1)
	var c := um.get_units()[0] as Unit
	c.set_cargo(Const.RES_WOOD, 3, pile)
	c._deliver_cargo()
	check(ResourceManager.free_space(Const.RES_WOOD) == 0 and pile.units_left() == 4, "sığmayan 2 odun yığına döner (%d)" % pile.units_left())
	# Rol değişince yük kaybolmaz.
	_set_stock(0, 0, 0)
	c.set_cargo(Const.RES_FOOD, 3)
	c.set_role(Const.ROLE_SOLDIER)
	check(c.cargo_amount == 0 and ResourceManager.get_amount(Const.RES_FOOD) == 3, "asker olurken yükü teslim eder")
	Engine.time_scale = old_scale
	map.free()
	await _frames(2)

## İki köylü bir gün boyunca hem Odun Atölyesi'ni çalıştırır hem toplar: hiçbiri aç kalmaz.
func _test_mixed() -> void:
	var map: Node = await _new_map()
	_set_stock(12, 6, 10)
	_open_ring(map)
	var site := map.get_node("BuildSites/WoodWorkshop") as BuildSite
	site._spawn_building(-1.0, {}, 1)
	var shop := site.building as ProductionBuilding
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	var worked := 0.0
	while not DayNightManager.is_night():
		await get_tree().physics_frame
		if shop.active_workers() > 0:
			worked += get_physics_process_delta_time()
	Engine.time_scale = old_scale
	var got := [ResourceManager.get_amount(Const.RES_WOOD) - 12, ResourceManager.get_amount(Const.RES_METAL) - 6, ResourceManager.get_amount(Const.RES_FOOD) - 10]
	print("  karışık gün: atölye %.0f sn, toplanan odun/metal/yiyecek %s, atölyede bekleyen %d" % [worked, got, shop.pending_amount()])
	check(worked >= 20.0, "atölye işçisiz kalmaz (%.0f sn)" % worked)
	check(got[0] > 0 and got[1] > 0 and got[2] > 0, "üç kaynak da toplanır %s" % [got])
	map.free()
	await _frames(2)

## Yığınlar: sayı, menzil ve üst üste binmeme (yapı, tezgâh, kamp, sandık merkezleriyle dokunuş karışmasın).
func _test_layout() -> void:
	var map: Node = await _new_map()
	_open_ring(map)
	var piles: Array = map.get_node("Regions/Baslangic/Pickups").get_children()
	var near := {}
	for p: ResourcePickup in piles:
		if SettlementBounds.contains(get_tree(), p.global_position.x, ResourcePickup.CONFIG.max_outside):
			near[p.resource_type] = int(near.get(p.resource_type, 0)) + 1
	check(int(near.get("wood", 0)) >= 4 and int(near.get("metal", 0)) >= 1 and int(near.get("food", 0)) >= 2, "yakında 4 odun, 1 hurda, 2 yiyecek yığını: %s" % [near])
	var others: Array = piles.duplicate()
	for s in map.get_node("BuildSites").get_children():
		if not s is BuildSite:
			continue
		others.append(s)
		if (s as BuildSite).building != null:
			others.append_array((s as BuildSite).building.find_children("*", "RoleStand", true, false))
	others.append_array(map.get_node("Regions/Baslangic/Camps").get_children())
	others.append_array(map.get_node("Regions/Baslangic/Caches").get_children())
	for p: ResourcePickup in piles:
		for o: Node2D in others:
			if o != p:
				check(absf(o.global_position.x - p.global_position.x) >= 28.0, "%s ile %s fazla yakın" % [p.name, o.name])
	map.free()
	await _frames(2)

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	_test_pile()
	_test_regrow()
	_test_choice()
	await _test_no_switch_loop()
	await _test_first_day()
	await _test_carry()
	await _test_mixed()
	await _test_layout()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	_reset()
	return failures
