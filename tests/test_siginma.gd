extends Node
## Aşama 1a: ilk asker Karargâh'taki silah askısından çıkar, son işçi askere çevrilmez, işçisiz inşaat
## "işçi yok" simgesi gösterir, köylüler gece Karargâh'a sığınır.

const MAP := "res://scenes/world/test_map.tscn"
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (sığınma): ", msg)

func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame

func _wait(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()

func _reset() -> void:
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	DayNightManager.reset()

func _new_map() -> Node:
	_reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	return map

func _build(map: Node, names: Array) -> void:
	for nm: String in names:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()

func _um(map: Node) -> UnitManager:
	return map.get_node("Systems/UnitManager") as UnitManager

func _hq(map: Node) -> Building:
	return (map.get_node("BuildSites/Headquarters") as BuildSite).building

func _night() -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.phase_time = 0.0

func _day() -> void:
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0

# --- Karargâh'ın silah askısı ve son işçi ---
func _test_first_soldier() -> void:
	var map: Node = await _new_map()
	var um := _um(map)
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
	check(um.role_change_block(W, S) == &"barracks", "Karargâh yokken asker çıkmaz")
	_build(map, ["Headquarters"])
	await _physics()
	var rack := _hq(map).get_node_or_null("WeaponStand") as RoleStand
	var apron := _hq(map).get_node_or_null("RoleStand") as RoleStand
	check(rack != null and rack.from_role == W and rack.to_role == S, "Karargâh'ta silah askısı var")
	check(rack.cost == {"ammo": 5, "metal": 2}, "bedel Kışla'dakiyle aynı")
	# Dokunuş alanı (30 px) hiçbir etkileşim nesnesininkine binmez.
	var others: Array = [apron]
	others.append_array(map.get_node("BuildSites").get_children())
	others.append_array(map.get_node("Regions/Baslangic/Pickups").get_children())
	for o: Node2D in others:
		check(absf(o.global_position.x - rack.global_position.x) >= 39.0, "silah askısı ile %s üst üste (%.0f px)" % [o.name, o.global_position.x - rack.global_position.x])

	# İki işçi: biri silahlanır, kalan son işçi korunur; ret bedel almaz.
	check(rack.get_prompt().begins_with("Silah ver"), "Kışla olmadan ilk asker verilir: %s" % rack.get_prompt())
	var metal := ResourceManager.get_amount(Const.RES_METAL)
	rack.interact(player)
	check(ResourceManager.get_amount(Const.RES_METAL) == metal - 2, "bedel ödendi")
	var walker := um.get_units().filter(func(u: Unit) -> bool: return u.has_pending_role())
	check(walker.size() == 1, "bir işçi askıya yürüyor")
	ResourceManager.add(Const.RES_METAL, 10)
	metal = ResourceManager.get_amount(Const.RES_METAL)
	check(rack.get_prompt() == "Son işçi: önce birini işe al", "yoldaki asker sayılır, son işçi korunur: %s" % rack.get_prompt())
	var hud := map.get_node("UI/Hud") as Hud
	hud.tick_notices(1000.0)
	rack.interact(player)
	check(hud.notice_count() > 0 and hud.notice_text(0) == "Son işçi: önce birini işe al", "ret nedeni bildirimde yazar")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal and um.get_counts()[W] == 2, "ret bedel almaz, işçi çağırmaz")
	(walker[0] as Unit).global_position.x = rack.global_position.x
	await _physics()
	check(um.get_counts()[S] == 1 and um.get_counts()[W] == 1, "işçi askıda asker oldu")

	# Kışla kuralı ikinci askerde başlar.
	um.spawn_unit(W, Vector2(20, 0))
	check(um.role_change_block(W, S) == &"barracks" and rack.get_prompt() == "Yeni asker için Kışla gerekli", "ikinci asker Kışla ister: %s" % rack.get_prompt())
	var sol := um.get_units(S)[0] as Unit
	sol.health.take_damage(1000.0)  # silahını düşürür (KARARLAR 109)
	sol.health.take_damage(1000.0)  # kampa kaçar
	check(um.can_change_role(W, S), "asker kalmayınca Karargâh yeniden silah verir")
	um.spawn_unit(S, Vector2(0, 0))
	_build(map, ["Barracks"])
	check(um.can_change_role(W, S), "Kışla kuruluyken ikinci asker çıkar")
	check(rack.get_prompt().begins_with("Silah ver"), "Kışla varken Karargâh askısı da çalışır")
	# Son işçi mühendis de olamaz; asker önlük giyince işçi çoğalır.
	um.change_role(W, S)
	_build(map, ["EngineeringWorkshop"])
	check(um.role_change_block(W, Const.ROLE_ENGINEER) == &"last_worker", "son işçi mühendise çevrilmez")
	apron.interact(player)
	check(um.can_change_role(W, S), "önlük askısına yürüyen asker işçi sayılır")
	map.free()
	await _frames(2)

# --- Gece sığınma ---
func _test_shelter() -> void:
	var map: Node = await _new_map()
	var um := _um(map)
	_build(map, ["Headquarters", "WallNearLeft", "WallNearRight"])
	var hq := _hq(map)
	var soldier := um.spawn_unit(S, Vector2(-40, 0))
	var engineer := um.spawn_unit(Const.ROLE_ENGINEER, Vector2(150, 0))
	var villagers: Array = um.get_units(W) + [engineer]
	var carrier := villagers[0] as Unit
	carrier.global_position.x = 300.0
	carrier.set_cargo(Const.RES_WOOD, 3)
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	check(villagers.all(func(u: Unit) -> bool: return u.visible and not u.is_sheltered()), "gündüz kimse sığınmaz")
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	_night()
	check(await _wait(func() -> bool: return villagers.all(func(u: Unit) -> bool: return u.is_sheltered()), 15.0), "gece işçi ve mühendis Karargâh'a girer")
	check(villagers.all(func(u: Unit) -> bool: return not u.visible and absf(u.global_position.x - hq.global_position.x) < 6.0), "içerideki köylü görünmez")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood + 3, "yük önce teslim edilir")
	check(soldier.visible and not soldier.is_sheltered(), "asker dışarıda kalır")
	check(um.get_units().size() == 4 and um.get_counts()[W] == 2, "sığınanlar nüfusta sayılır")

	# Kapıdaki zombi içeridekileri görmez, Karargâh'ı döver.
	um.get_units(S)[0].remove_silently()
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	player.global_position.x = 2000.0
	var z := ZOMBIE.instantiate() as Zombie
	z.stats = load("res://data/zombies/walker.tres")
	map.get_node("Enemies").add_child(z)
	z.global_position = Vector2(hq.global_position.x + 10.0, 0)
	z.settlement_x = hq.global_position.x
	await _physics(120)
	check(villagers.all(func(u: Unit) -> bool: return u.health.health == u.health.max_health), "kapıdaki zombi sığınana vuramaz")
	check(z.target == hq and hq.health.health < hq.health.max_health, "kapıdaki zombi Karargâh'a vurur")

	# Tezgâha çağrılan çıkar.
	var called := um.send_to_stand(W, S, (hq.get_node("WeaponStand") as Node2D).global_position.x)
	await _physics(3)
	check(called != null and called.visible and not called.is_sheltered() and not called.health.untargetable, "tezgâha çağrılan köylü dışarı çıkar")
	z.remove_from_group(Const.GROUP_ZOMBIES)
	z.queue_free()
	called.pending_role = &""

	# Kayıt: sığınan birlik geri gelir ve yeniden içeri girer.
	var data: Dictionary = JSON.parse_string(JSON.stringify(um.get_save_data()))
	um.load_save_data(data)
	villagers = um.get_units()
	check(villagers.size() == 3, "sığınanlar kayıttan döner (%d)" % villagers.size())
	check(await _wait(func() -> bool: return villagers.all(func(u: Unit) -> bool: return u.is_sheltered()), 10.0), "yüklenen köylü gece yine sığınır")

	# Sabah çıkıp çalışırlar.
	_day()
	await _physics(5)
	check(villagers.all(func(u: Unit) -> bool: return u.visible and not u.health.untargetable), "sabah herkes dışarı çıkar")
	check(await _wait(func() -> bool: return villagers.any(func(u: Unit) -> bool: return u.job != null), 5.0), "sabah iş alırlar")

	# Karargâh yıkılırsa içeride kimse kalmaz; Karargâh yokken merkezde beklerler.
	_night()
	await _wait(func() -> bool: return villagers.all(func(u: Unit) -> bool: return u.is_sheltered()), 15.0)
	hq.health.take_damage(100000.0)
	check(GameState.is_game_over and get_tree().paused, "Karargâh yıkılınca oyun biter")
	GameState.reset()
	get_tree().paused = false
	await _physics(3)
	check(villagers.all(func(u: Unit) -> bool: return is_instance_valid(u) and u.visible and not u.health.untargetable), "Karargâh yıkılınca sığınanlar dışarıda kalır")
	Engine.time_scale = old_scale
	map.free()
	await _frames(2)

## Hastane yokken yaralı ve doktor da içeri girer; tedavi içeride sürer.
func _test_injured() -> void:
	var map: Node = await _new_map()
	var um := _um(map)
	_build(map, ["Headquarters"])
	var hurt := um.get_units(W)[0] as Unit
	hurt.health.set_health(10.0)
	check(hurt.injured, "işçi yaralı")
	var doctor := um.spawn_unit(Const.ROLE_DOCTOR, Vector2(-60, 0))
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	_night()
	check(await _wait(func() -> bool: return hurt.is_sheltered() and doctor.is_sheltered(), 15.0), "yaralı ve doktor içeride")
	var hp := hurt.health.health
	check(await _wait(func() -> bool: return hurt.health.health > hp + 2.0, 10.0), "doktor içeride tedavi eder")
	check(await _wait(func() -> bool: return not hurt.injured, 60.0) and await _wait(func() -> bool: return hurt.is_sheltered() and doctor.is_sheltered(), 5.0), "iyileşen içeride kalır")
	hurt.health.set_health(10.0)
	_build(map, ["Hospital"])
	check(await _wait(func() -> bool: return hurt.is_sheltered(), 5.0) and not um.has_safe_hospital(hurt), "dış duvarı olmayan Hastane'ye gece gidilmez")
	_build(map, ["WallRight"])
	check(await _wait(func() -> bool: return absf(hurt.global_position.x - um.care_x(hurt)) < 6.0 and hurt.visible, 40.0), "Hastane varsa yaralı oraya gider")
	Engine.time_scale = old_scale
	map.free()
	await _frames(2)

## Gerçek ilk gece dalgası: duvarsız yerleşimde, lider uzaktayken bile sığınan köylüler yara almaz.
func _test_real_night() -> void:
	var map: Node = await _new_map()
	var um := _um(map)
	_build(map, ["Headquarters"])
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	player.global_position.x = 3000.0
	var old_scale := Engine.time_scale
	Engine.time_scale = 6.0
	DayNightManager.phase_time = DayNightManager.current_phase_length() - 3.0
	await _wait(func() -> bool: return DayNightManager.is_night(), 20.0)
	var came := false
	var closest := INF
	while DayNightManager.is_night():
		await get_tree().physics_frame
		for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
			if not (z as Zombie).roam_enabled:
				came = true
				closest = minf(closest, absf((z as Node2D).global_position.x - _hq(map).global_position.x))
	check(came and closest < 100.0, "zombiler Karargâh'a kadar geldi (%.0f px)" % closest)
	check(um.get_units().size() == 2 and um.get_units().all(func(u: Unit) -> bool: return u.health.health == u.health.max_health), "köylüler geceyi yara almadan geçirdi")
	await _physics(5)
	check(um.get_units().all(func(u: Unit) -> bool: return u.visible), "sabah dışarıdalar")
	Engine.time_scale = old_scale
	map.free()
	await _frames(2)

# --- "İşçi yok" simgesi ---
func _test_no_worker_sign() -> void:
	var map: Node = await _new_map()
	var um := _um(map)
	for u: Unit in um.get_units():
		u.remove_silently()
	var site := map.get_node("BuildSites/Headquarters") as BuildSite
	var visual := site.get_node("SiteVisual") as BuildSiteVisual
	await _frames(2)
	check(not visual.is_no_worker_sign_visible() and not site.needs_worker(), "boş noktada simge yok")
	site.interact(get_tree().get_first_node_in_group(Const.GROUP_PLAYER))
	check(site.state == BuildSite.State.BUILDING and site.needs_worker(), "ödenen inşaat işçi bekliyor")
	check(await _wait(func() -> bool: return visual.is_no_worker_sign_visible(), 3.0), "işçisiz inşaatta simge yanar")
	check((site.get_node("Progress/NoWorkerSign") as Node2D).is_visible_in_tree(), "simge ilerleme çubuğuyla birlikte görünür")
	um.spawn_unit(W, Vector2(site.global_position.x - 60.0, 0))
	check(await _wait(func() -> bool: return not visual.is_no_worker_sign_visible(), 3.0), "işçi işi alınca simge söner")
	site.job.add_work(site.job.work_required)
	# Geliştirme de aynı simgeyi kullanır.
	for u: Unit in um.get_units():
		u.remove_silently()
	for t in Const.ALL_RESOURCES:
		ResourceManager.add(t, 60)
	check(site.start_upgrade() and site.needs_worker(), "geliştirme işçi bekliyor")
	check(await _wait(func() -> bool: return visual.is_no_worker_sign_visible(), 3.0), "işçisiz geliştirmede de yanar")
	map.free()
	await _frames(2)

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	await _test_first_soldier()
	await _test_shelter()
	await _test_injured()
	await _test_real_night()
	await _test_no_worker_sign()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	_reset()
	return failures
