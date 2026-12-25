extends Node
## Gündüz keşfin ödülü ve askerin gündüz işi (Aşama 4, KARARLAR 114): sandığın verdiğinin görünmesi ve depoya sığmayanın
## sandıkta kalması; bulunan kişinin yerleşime ya da yer yokken kampa bağlanması; boştaki askerin duvar dışındaki
## yığına eşliği, gece olmadan dönüşü; liderin peşindeki askerin keşifte koruması; dışarıda düşen askerin silahı; kayıt.

const MAP := "res://scenes/world/test_map.tscn"
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const CACHE := preload("res://scenes/world/caches/supply_cache.tscn")
const WALLS := ["Headquarters", "WallNearLeft", "WallNearRight"]
const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER

var failures := 0
var map: Node
var um: UnitManager
var player: Player

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (kesif_odul): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _wait(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()

func _reset() -> void:
	get_tree().paused = false
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	Equipment.reset()
	TechManager.reset()
	DayNightManager.reset()
	DayNightManager.running = false

func _open_map(built: Array = WALLS) -> void:
	_reset()
	map = load(MAP).instantiate()
	um = map.get_node("Systems/UnitManager") as UnitManager
	um.spawn_start_units = false
	add_child(map)
	await _physics(4)
	for nm: String in built:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	for c in _camps():
		c.spawn_chance = 0.0
		c.load_save_data({"waiting": 0, "next": 10})
	(map.get_node("Systems/WaveManager") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	DayNightManager.day = 3
	await _physics()

func _close_map() -> void:
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		z.free()
	map.free()
	_reset()
	await _physics()

func _camps() -> Array[SurvivorCamp]:
	var out: Array[SurvivorCamp] = []
	for nm: String in ["KampBati", "KampDogu"]:
		out.append(map.get_node("Regions/Baslangic/Camps/" + nm) as SurvivorCamp)
	return out

func _hud() -> Hud:
	return map.get_node("UI/Hud") as Hud

func _markers() -> Array:
	return get_tree().get_nodes_in_group(GainMarker.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())

func _pile(nm: String) -> ResourcePickup:
	return map.get_node("Regions/Baslangic/Pickups/" + nm) as ResourcePickup

## Köylüyü yığının başına verir (kendi seçtiği işi bırakır).
func _send(w: Unit, pile: ResourcePickup) -> bool:
	w._drop_job()
	return w.start_job(pile.job, true)

func _inside(u: Node2D) -> bool:
	return SettlementBounds.contains(get_tree(), u.global_position.x, um.unit_stats.outside_margin)

func run() -> int:
	for t: Callable in [_test_cache, _test_found_people, _test_day_guard, _test_guard_returns, _test_escort_protects]:
		await t.call()
	return failures

# --- Sandık: ne verdiği görünür, sığmayan kalır ---
func _test_cache() -> void:
	await _open_map()
	var hud := _hud()
	hud.tick_notices(1000.0)
	var cache := CACHE.instantiate() as SupplyCache
	cache.contents = {"metal": 6, "food": 4}
	cache.cache_id = "t_kesif"
	map.add_child(cache)
	cache.global_position = Vector2(700, 0)
	var want := cache.loot()
	var metal: int = want[Const.RES_METAL]
	var food: int = want[Const.RES_FOOD]
	# Metal tam sığar, yiyecekten yalnız biri.
	ResourceManager.spend({Const.RES_METAL: ResourceManager.get_amount(Const.RES_METAL)})
	ResourceManager.set_capacity(Const.RES_FOOD, ResourceManager.get_amount(Const.RES_FOOD) + 1)
	cache.interact(player)
	check(ResourceManager.get_amount(Const.RES_METAL) == metal, "metal depoya girdi")
	check(not cache.opened and cache.left == {Const.RES_FOOD: food - 1}, "sığmayan yiyecek sandıkta kaldı: %s" % [cache.left])
	check(cache.can_interact(player) and cache.get_prompt().begins_with("Depo dolu:"), "dolu depoda istem nedeni söyler: %s" % cache.get_prompt())
	var marks := _markers()
	check(marks.size() == 1 and Array((marks[0] as GainMarker).texts()) == ["+%d" % metal, "+1"], "kazanç sandığın üstünde görünür: %s" % [(marks[0] as GainMarker).texts() if marks.size() > 0 else PackedStringArray()])
	var texts: Array = range(hud.notice_count()).map(func(i: int) -> String: return hud.notice_text(i))
	check(texts.any(func(t: String) -> bool: return t.begins_with("Depo dolu:") and t.ends_with("sandıkta kaldı")), "kalan bildirilir: %s" % [texts])
	# Hiçbir şey sığmıyorken sandık açılmaz, bir şey yitmez.
	var denied := [0]
	var on_deny := func(_t: Node, _r: String) -> void: denied[0] += 1
	EventBus.interaction_denied.connect(on_deny)
	cache.interact(player)
	EventBus.interaction_denied.disconnect(on_deny)
	check(denied[0] == 1 and cache.left == {Const.RES_FOOD: food - 1}, "dolu depoda reddedilir, kalan durur")
	# Kayıt: kalan miktar geri gelir.
	var d: Dictionary = JSON.parse_string(JSON.stringify(cache.get_save_data()))
	cache.load_save_data({"opened": false})
	check(cache.left.is_empty() and cache.loot() == want, "alansız (eski) kayıt: sandık dolu")
	cache.load_save_data(d)
	check(not cache.opened and cache.left == {Const.RES_FOOD: food - 1}, "kalan kayıttan geri geldi: %s" % [cache.left])
	check(cache.holds(Const.RES_FOOD) and not cache.holds(Const.RES_METAL), "sandıkta ne kaldığı sorulabilir")
	# Yer açılınca kalan alınır, sandık kapanır.
	ResourceManager.set_capacity(Const.RES_FOOD, 100)
	check(cache.get_prompt().begins_with("Kalanı al:"), "yer açılınca istem: %s" % cache.get_prompt())
	var before := ResourceManager.get_amount(Const.RES_FOOD)
	hud.tick_notices(1000.0)
	cache.interact(player)
	check(ResourceManager.get_amount(Const.RES_FOOD) == before + food - 1 and cache.opened and not cache.can_interact(player), "kalan alındı, sandık boş")
	check(hud.notice_count() == 0, "tam açılan sandık yazılı bildirim çıkarmaz (KARARLAR 94)")
	cache.load_save_data({"opened": true})
	check(cache.opened and cache.left.is_empty(), "eski kayıtta açılmış sandık açık kalır")
	await _close_map()

# --- Bulunan kişi: yerleşime katılır; yer yoksa kampa gider ---
func _test_found_people() -> void:
	await _open_map()
	var hud := _hud()
	var found := map.get_node("Regions/Orman/Survivors/orman_isci_1") as Survivor
	var named := map.get_node("Regions/Kasaba/Survivors/kasaba_isci_1") as Survivor
	check(found != null and named != null, "sahnede sıradan ve görevin istediği kişi var")
	var cap := Settlement.population_cap()
	for i in cap:
		um.spawn_unit(W, Vector2(10.0 * i, 0))
	await _physics()
	hud.tick_notices(1000.0)
	check(not found.has_room() and found.can_send_to_camp(), "yer yokken sıradan kişi kampa yollanabilir")
	check(found.get_prompt() == "Yer yok: kampa yolla", "istem: %s" % found.get_prompt())
	check(not named.can_send_to_camp() and named.get_prompt() == "Yer yok: Karargâh'ı geliştir", "görevin adıyla istediği kişi kampa yollanmaz: %s" % named.get_prompt())
	var camp_person := _camps()[0]
	camp_person.load_save_data({"waiting": 1, "next": 10})
	check(not camp_person.waiting()[0].can_send_to_camp(), "kamptaki kişi yeniden kampa yollanmaz")
	camp_person.load_save_data({"waiting": 0, "next": 10})
	found.role = Const.ROLE_DOCTOR
	var pop := Settlement.population()
	found.interact(player)
	var waiting := 0
	for c in _camps():
		waiting += c.waiting_count()
	check(found.rescued and not found.visible and Settlement.population() == pop, "kişi yerinden ayrıldı, nüfus değişmedi")
	check(waiting == 1, "kampta beliriyor: %d" % waiting)
	var seat: Survivor = null
	var camp: SurvivorCamp = null
	for c in _camps():
		if c.waiting_count() > 0:
			camp = c
			seat = c.waiting()[0]
	check(seat != null and seat.role == Const.ROLE_DOCTOR and not seat.returning and seat.get_title() == "İşe al: Doktor", "kampta kendi rolüyle bekler: %s" % (seat.get_title() if seat != null else ""))
	check(seat != null and seat.get_prompt() == "Yer yok: Karargâh'ı geliştir", "yer açılana dek kampta bekler")
	check(hud.notice_count() == 1 and hud.notice_text(0) == "Kampa gitti: yer açılınca oradan işe al", "ne olduğu yazılır: %s" % (hud.notice_text(0) if hud.notice_count() > 0 else ""))
	# Kamp doluyken sıraya yazılır, sınır aşılmaz; kayıt sırayı korur.
	for i in 3:
		camp.take_found(W)
	check(camp.waiting_count() == camp.max_waiting and camp.found_count() == 2, "kamp sınırı aşılmaz, fazlası sırada: %d, %d" % [camp.waiting_count(), camp.found_count()])
	var d: Dictionary = JSON.parse_string(JSON.stringify(camp.get_save_data()))
	camp.load_save_data({"waiting": 0, "next": 10})
	check(camp.found_count() == 0, "eski kayıtta sıra boş")
	camp.load_save_data(d)
	check(camp.waiting_count() == camp.max_waiting and camp.found_count() == 2 and camp.waiting()[0].role == Const.ROLE_DOCTOR, "kamp kaydı sırayı ve rolü geri getirir")
	# Yer açılınca kamptan işe alınır: yerleşime katılır, üstünde işaret çıkar.
	var units := um.get_units(W)
	(units[0] as Unit).remove_silently()
	(units[1] as Unit).remove_silently()
	await _physics()
	ResourceManager.add(Const.RES_FOOD, 10)
	var doctor := camp.waiting()[0]
	check(doctor.has_room() and doctor.get_title() == "İşe al: Doktor", "yer açılınca işe alınabilir: %s" % doctor.get_title())
	doctor.interact(player)
	await _physics()
	check(um.get_units(Const.ROLE_DOCTOR).size() == 1, "doktor yerleşime katıldı")
	check(_markers().any(func(m: GainMarker) -> bool: return Array(m.texts()) == ["+1"]), "katılan kişinin üstünde işaret")
	# Uzakta bulunan kişi yerleşime doğru yürür.
	var far := map.get_node("Regions/Orman/Survivors/orman_isci_2") as Survivor
	var x0 := far.global_position.x
	check(far.has_room(), "yer varken bulunan kişi doğrudan katılır")
	far.interact(player)
	var u := um.get_units(W).filter(func(n: Unit) -> bool: return absf(n.global_position.x - x0) < 5.0)
	check(u.size() == 1, "kişi bulunduğu yerde birlik oldu")
	if u.size() == 1:
		var hq := SettlementBounds.hq_x(get_tree())
		check(await _wait(func() -> bool: return absf((u[0] as Unit).global_position.x - hq) < absf(x0 - hq) - 60.0, 4.0), "yerleşime yürüyor")
	await _close_map()

# --- Boştaki asker gündüz duvar dışındaki yığına eşlik eder ---
func _test_day_guard() -> void:
	await _open_map()
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 10.0
	var pile := _pile("MetalR1")
	var inner := _pile("WoodR1")
	check(not _inside(pile) and _inside(inner) and pile.is_in_reach(), "yığın duvarın dışında ve köylünün menzilinde")
	var soldiers: Array[Unit] = []
	for i in 4:
		soldiers.append(um.spawn_unit(S, Vector2(40.0 * i, 0)))
	var w := um.spawn_unit(W, Vector2(300, 0))
	var w2 := um.spawn_unit(W, Vector2(280, 0))
	await _physics()
	um._guard_clock = 0.0
	w._drop_job()
	um._pile_seen.clear()
	check(_send(w2, inner), "köylü içerideki yığına gider")
	um._update_guards()
	check(um.guards().is_empty(), "içerideki yığına eşlik gerekmez")
	check(_send(w, pile), "köylü dışarıdaki yığına gider")
	um._update_guards()
	var g := um.guards()
	check(g.size() == 1 and (g[0] as Unit).ward == pile, "dışarıdaki yığına bir asker: %d" % g.size())
	var guard := g[0] as Unit
	var post := guard.guard_goal()
	check(post > pile.global_position.x and not SettlementBounds.contains(get_tree(), post), "nöbet yeri yığının dış yanında: %s" % post)
	check(await _wait(func() -> bool: return absf(guard.global_position.x - post) <= 6.0, 8.0), "asker yığının yanına yürür: %s" % guard.global_position.x)
	await _physics()
	check(guard.is_guarding() and guard.state == Unit.State.DEFENDING, "yerinde nöbet tutar")
	# Eşlikteki asker "Topla"nın menzili dışında da çağrıyı duyar (eşlik, toplanan askeri azaltmaz).
	var hq_x := SettlementBounds.hq_x(get_tree())
	for s in soldiers:
		if s != guard:
			s.global_position.x = hq_x + um.setup.rally_radius + 300.0
	check(absf(guard.global_position.x - hq_x) > um.setup.rally_radius and um.rally(hq_x) == 1 and guard.escort, "eşlikteki asker Karargâh'tan toplanır")
	guard.clear_orders()
	for i in soldiers.size():
		soldiers[i].global_position.x = 40.0 * i if soldiers[i] != guard else guard.global_position.x
	um._update_guards()
	check(guard.ward == pile, "emir kalkınca yine aynı asker eşlikte")
	# Köylü yükünü götürürken asker bekler; köylü gelmezse döner.
	w.set_injured(true, false)  # yığına kendiliğinden dönmesin
	um._guard_clock = um.setup.day_guard_linger - 1.0
	um._update_guards()
	check(guard.ward == pile, "köylü yükünü taşırken asker yerinde")
	um._guard_clock = um.setup.day_guard_linger + 1.0
	um._update_guards()
	check(guard.ward == null and not guard.is_guarding(), "yığın boşalınca asker bırakır")
	check(await _wait(func() -> bool: return _inside(guard), 6.0), "içeri döner: %s" % guard.global_position.x)
	# Pay: emirsiz askerlerin en çok yarısı çıkar.
	um._guard_clock = 100.0
	w.set_injured(false, false)
	_send(w, pile)
	_send(w2, _pile("WoodR2"))
	var w3 := um.spawn_unit(W, Vector2(-300, 0))
	_send(w3, _pile("WoodL2"))
	um._update_guards()
	check(um.guards().size() == 2, "dört askerin en çok ikisi çıkar: %d" % um.guards().size())
	# Emir eşliği bitirir; yaralı asker çıkmaz.
	player.global_position.x = 0.0
	for s in soldiers:
		s.global_position.x = 0.0
	check(um.rally(0.0) == 4, "eşlikteki asker de toplanır")
	um._update_guards()
	check(um.guards().is_empty(), "emir alan asker eşliği bırakır")
	for s in soldiers:
		s.clear_orders()
	soldiers[0].set_injured(true, false)
	soldiers[1].set_injured(true, false)
	soldiers[2].rest_left = 5.0
	um._update_guards()
	check(um.guards().size() == 1 and (um.guards()[0] as Unit) == soldiers[3], "yaralı ve dinlenen asker eşliğe çıkmaz")
	# Dış duvar kurulup yığını içeri alınca eşlik hemen biter.
	check(soldiers[3].ward != null and not _inside(soldiers[3].ward), "eşlik edilen yer duvarın dışında")
	for nm: String in ["WallLeft", "WallRight"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	SettlementBounds.invalidate()
	await _physics()
	um._update_guards()
	check(um.guards().is_empty() and um.worked_piles().is_empty(), "duvar ilerleyince eşlik biter")
	# Gece eşlik yok.
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	um._update_guards()
	check(um.guards().is_empty() and is_nan(soldiers[3].guard_goal()), "gece eşlik biter")
	um._guard_clock = -1.0
	await _close_map()

# --- Eşlikteki asker gece olmadan duvarın içine döner; dışarıda düşerse silahı içeride kalır ---
func _test_guard_returns() -> void:
	await _open_map()
	var pile := _pile("MetalL1")
	var a := um.spawn_unit(S, Vector2(0, 0))
	var b := um.spawn_unit(S, Vector2(20, 0))
	var w := um.spawn_unit(W, Vector2(-400, 0))
	await _physics()
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = DayNightManager.day_length - 60.0
	_send(w, pile)
	um._update_guards()
	check(um.guards().size() == 1, "akşama doğru da eşlik var")
	var guard := um.guards()[0] as Unit
	check(await _wait(func() -> bool: return not _inside(guard), 8.0), "asker dışarı çıktı")
	# Dışarıda düşen asker (KARARLAR 109): silahını duvarın içinde bırakır, köylü olarak içeri kaçar.
	var other: Unit = b if guard == a else a
	other.global_position.x = pile.global_position.x - 20.0
	other.health.take_damage(other.health.max_health * 2.0, null)
	check(other.is_alive() and other.role == W and other.injured, "dışarıda düşen asker ölmez, yaralı köylü olur")
	var weapons := um.weapons()
	check(weapons.size() == 1 and SettlementBounds.contains(get_tree(), weapons[0].global_position.x), "silahı duvarın içinde: %s" % (weapons[0].global_position.x if weapons.size() > 0 else NAN))
	# Dönüş payı: gece başlamadan içeride. Menzilindeki dolaşan zombi askeri dışarıda tutmaz (KARARLAR 117): yürürken ateş eder.
	var out_x := guard.global_position.x
	var brute := ZOMBIE.instantiate() as Zombie
	brute.stats = load("res://data/zombies/brute.tres")
	brute.position = Vector2(out_x + signf(out_x - guard.settlement_x) * 50.0, 0)
	brute.settlement_x = brute.position.x
	map.add_child(brute)
	brute.enable_roam(brute.position.x, 10.0, 200.0, 300.0, 4.0)
	check(await _wait(func() -> bool: return guard.state == Unit.State.FIGHTING, 4.0), "sınama kurulumu: asker menzilindeki zombiyle dövüşüyor")
	DayNightManager.phase_time = DayNightManager.day_length - um.unit_stats.guard_return_margin - 1.0
	await _physics()
	check(is_nan(guard.guard_goal()), "dönüş vakti gelince nöbet biter")
	var t0 := DayNightManager.phase_time
	DayNightManager.running = true
	var back := await _wait(func() -> bool: return _inside(guard) or DayNightManager.is_night(), 20.0)
	DayNightManager.running = false
	check(back and _inside(guard) and not DayNightManager.is_night(), "asker gece olmadan içeride (%.1f sn'de, geceye %.1f sn kala)" % [DayNightManager.phase_time - t0, DayNightManager.day_length - DayNightManager.phase_time])
	if is_instance_valid(brute):
		brute.free()
	await _close_map()

# --- Liderin peşindeki asker keşifte korur: önde yürür, darbeyi o alır ---
func _test_escort_protects() -> void:
	await _open_map()
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 5.0
	var st := um.unit_stats
	var s := um.spawn_unit(S, Vector2(400, 0))
	player.global_position.x = 420.0
	await _physics()
	check(um.rally(420.0) == 1, "asker peşe takıldı")
	check(is_equal_approx(s.escort_goal(), 420.0 - st.escort_distance) and not s.is_in_group(Zombie.GROUP_ROAM_BAIT), "duvarın içinde liderin gerisinde: %s" % s.escort_goal())
	# Duvarın dışında liderin gittiği yönde, önünde yürür.
	player.global_position.x = 1500.0
	check(is_equal_approx(s.escort_goal(), 1500.0 + st.escort_lead), "dışarıda liderin önünde: %s" % s.escort_goal())
	check(await _wait(func() -> bool: return s.global_position.x > 1500.0 + st.escort_lead - st.escort_slack - 2.0, 12.0), "asker lideri geçip önüne yürür: %s" % s.global_position.x)
	await _physics()
	check(s.is_in_group(Zombie.GROUP_ROAM_BAIT), "dışarıda dolaşan zombilerin hedefi olur")
	player.global_position.x = 1500.0 - st.escort_turn * 0.5
	check(s.escort_goal() > player.global_position.x, "küçük geri adımda yer değiştirmez")
	player.global_position.x = 1500.0 - st.escort_turn - 10.0
	check(s.escort_goal() < player.global_position.x, "lider dönünce öbür yana geçer: %s" % s.escort_goal())
	player.global_position.x = 1500.0
	s.global_position.x = 1500.0 + st.escort_lead
	await _physics()
	# Dolaşan (gündüz) zombi önce öndeki askere saldırır; asker onu vurur, lider hasar almaz.
	var z := ZOMBIE.instantiate() as Zombie
	z.stats = load("res://data/zombies/walker.tres")
	z.position = Vector2(1610, 0)
	z.settlement_x = 1610.0
	map.add_child(z)
	z.enable_roam(1610.0, 10.0, 200.0, 300.0, 4.0)
	var hp := player.health.health
	check(await _wait(func() -> bool: return z.target == s, 3.0), "zombi lidere değil öndeki askere yönelir")
	check(await _wait(func() -> bool: return not Targeting.is_alive(z), 14.0), "peşindeki asker zombiyi öldürür")
	check(s.is_alive() and s.role == S, "asker sağ")
	check(is_equal_approx(player.health.health, hp), "lider hasar almadı: %s → %s" % [hp, player.health.health])
	# Yaralanan asker hedef olmaktan çıkar, emri düşer (eve çekilir).
	s.set_injured(true, false)
	await _physics()
	check(not s.escort and not s.is_in_group(Zombie.GROUP_ROAM_BAIT), "yaralı asker hedef değildir")
	# Gece önde yürümez: duvarın içinde bekler (KARARLAR 89 aynı).
	s.set_injured(false, false)
	um.set_escort(s, true)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(is_equal_approx(s.escort_goal(), um.wall_inner_x(1.0)), "gece duvarın içinde bekler: %s" % s.escort_goal())
	await _physics()
	check(not s.is_in_group(Zombie.GROUP_ROAM_BAIT), "gece dolaşanların hedefi değil")
	# Peşe takılan köylü öne geçmez (yalnız asker).
	DayNightManager.phase = DayNightManager.Phase.DAY
	var w := um.spawn_unit(W, Vector2(600, 0))
	player.global_position.x = 620.0
	w.call_to_leader(10.0)
	check(w._leader_goal() < 620.0, "köylü liderin gerisinde kalır: %s" % w._leader_goal())
	await _close_map()
