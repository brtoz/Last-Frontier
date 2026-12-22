extends Node
## Zincir ve kazık (KARARLAR 97): Karargâh'tan sonra her yanda bir, ilk binadan sonra iki kilitsiz nokta; kilitli
## nokta sayılmaz, soluk ve kilit simgelidir; mühendis simgesi; duvar kuralı; kayıt. Kazığın bedeli, saatleri,
## yükseltmeyle sırası, zombiye etkisi, sabah sökülmesi ve kaydı. Gece dövüşünde ipuçlarının susması.

const MAP := "res://scenes/world/test_map.tscn"
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const HINT_FILE := "user://hints_test_zincir.cfg"
const LEFT := ["WoodWorkshop", "Farm", "Storage", "ResearchDesk", "MetalWorkshop", "MedicineDepot"]
const RIGHT := ["Barracks", "EngineeringWorkshop", "AmmoWorkshop", "Hospital", "Generator", "RepairStation"]

var failures := 0
var map: Node
var player: Player

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (zincir): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _reset() -> void:
	get_tree().paused = false
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	Equipment.reset()
	DayNightManager.reset()

func _open_map() -> void:
	_reset()
	map = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player

func _close_map() -> void:
	map.free()
	_reset()
	await _physics()

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _build(nm: String) -> void:
	_site(nm)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()

## Yandaki açık ve kurulmamış noktalar; `gated`: kilitli olanlar.
func _open(names: Array, gated := false) -> Array:
	return names.filter(func(nm: String) -> bool:
		var s := _site(nm)
		return s.revealed and s.state == BuildSite.State.EMPTY and s.is_gated() == gated)

func _badge(nm: String) -> StringName:
	var v := _site(nm).get_node("SiteVisual") as BuildSiteVisual
	v.refresh_badge()
	v.refresh()
	return v.badge()

func _only(food: int, wood := 0, metal := 0) -> void:
	for e: Array in [[Const.RES_FOOD, food], [Const.RES_WOOD, wood], [Const.RES_METAL, metal]]:
		ResourceManager.spend({e[0]: ResourceManager.get_amount(e[0])})
		ResourceManager.add(e[0], e[1])

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	await _test_chain()
	await _test_stakes()
	await _test_stake_save()
	await _test_night_hints()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	return failures

func _test_chain() -> void:
	await _open_map()
	_build("Headquarters")
	check(_open(LEFT) == ["WoodWorkshop"] and _open(RIGHT) == ["Barracks"], "Karargâh'tan sonra her yanda tek nokta: %s %s" % [_open(LEFT), _open(RIGHT)])
	check(_open(LEFT, true).is_empty() and _open(RIGHT, true).is_empty(), "Karargâh'tan sonra kilitli nokta da görünmez")
	# İnşaat sürerken yeni nokta açılmaz; bina bitince o yanda iki nokta olur, öbür yan değişmez.
	ResourceManager.add(Const.RES_WOOD, 50)
	ResourceManager.add(Const.RES_METAL, 20)
	_site("WoodWorkshop").interact(player)
	map.refresh_reveals()
	check(_site("WoodWorkshop").state == BuildSite.State.BUILDING and not _site("Farm").revealed, "ilk bina bitmeden ikinci nokta açılmaz")
	_site("WoodWorkshop").job.add_work(1000.0)
	map.refresh_reveals()
	check(_open(LEFT) == ["Farm", "Storage"], "ilk binadan sonra iki nokta: %s" % [_open(LEFT)])
	check(_open(RIGHT) == ["Barracks"], "öbür yan kendi ilk binasını bekler")
	# Sıra oyuncunun: dıştaki önce kurulabilir. Duvar kuralı durur.
	_build("Storage")
	_build("Barracks")
	check(_open(LEFT) == ["Farm"] and _open(RIGHT) == ["EngineeringWorkshop"], "dış duvar yokken dışarısı açılmaz: %s %s" % [_open(LEFT), _open(RIGHT)])
	_build("WallNearLeft")
	_build("WallNearRight")
	check(_site("WallLeft").revealed and _open(LEFT) == ["Farm"], "yakın halka yalnız dış duvar noktalarını açar")
	_build("WallLeft")
	check(_open(LEFT) == ["Farm", "MetalWorkshop"] and _open(LEFT, true) == ["ResearchDesk"], "kilitli masa sayılmaz, arkasını bekletmez: %s %s" % [_open(LEFT), _open(LEFT, true)])
	check(not _site("MedicineDepot").revealed, "üçüncü kilitsiz nokta kapalı")
	_build("WallRight")
	check(_open(RIGHT) == ["EngineeringWorkshop", "RepairStation"] and _open(RIGHT, true) == ["AmmoWorkshop", "Hospital", "Generator"],
			"ön şartı ya da araştırması eksik nokta da kilitlidir: %s" % [_open(RIGHT, true)])
	# Simgeler ve solukluk.
	check(_badge("ResearchDesk") == &"lock" and _badge("Hospital") == &"lock", "kilitli noktada kilit simgesi")
	check((_site("ResearchDesk").get_node("SiteBadge") as Node2D).z_index == 0 and map.get_node("BuildSites").get_index() < map.get_node("Units").get_index(), "simge önünden geçenin yüzünü örtmez")
	var alpha := func(nm: String) -> float: return VisualComponent.of(_site(nm)).modulate.a
	_badge("Farm")
	check(alpha.call("ResearchDesk") < 0.6 and is_equal_approx(alpha.call("Farm"), 1.0), "kilitli nokta soluk")
	check(_badge("Farm") == &"" and _badge("RepairStation") == Const.ROLE_ENGINEER, "mühendis isteyen noktada mühendis simgesi")
	_build("EngineeringWorkshop")
	check(_badge("Hospital") == Const.ROLE_ENGINEER and _badge("AmmoWorkshop") == &"", "kilit açılınca simge değişir")
	check(_site("RepairStation").revealed, "açılmış nokta kapanmaz")
	_build("Hospital")
	check(_badge("Hospital") == &"", "kurulunca simge kalkar")
	# Eski kayıt: açık ve kurulu noktalar kuraldan geniş olsa da kalır.
	var d := _site("MedicineDepot").get_save_data()
	check(d.get("revealed") == false, "sıradaki kapalı nokta kapalı kaydolur")
	d["revealed"] = true
	_site("MedicineDepot").load_save_data(d)
	map.refresh_reveals()
	check(_site("MedicineDepot").revealed and _open(LEFT).size() == 3, "eski kayıtta açık nokta kapanmaz")
	await _close_map()

func _wall(nm: String) -> Wall:
	return _site(nm).building as Wall

func _test_stakes() -> void:
	await _open_map()
	_build("Headquarters")
	_build("WallNearRight")
	var site := _site("WallNearRight")
	var w := _wall("WallNearRight")
	var hours := Wall.CONFIG.row_from_sec
	_only(20, 5)
	check(not w.can_stake() and site.pay_cost(player).has(Const.RES_METAL), "ilk gün öğlene kadar kazık yok, yükseltmenin bedeli görünür")
	var first := Wall.CONFIG.first_day_row_from_sec
	DayNightManager.phase_time = first[0]
	check(site.pay_cost(player) == {Const.RES_FOOD: 1} and first.size() == hours.size(), "ilk gün öğleden sonra kazık çakılır")
	for i in first.size() - 1:
		check(first[i + 1] - first[i] < 20.0, "ilk gün sıraların arası 20 sn'den kısa")
	check(DayNightManager.day_length - first[-1] < 20.0, "ilk gün son sıra akşamındır")
	DayNightManager.phase_time = 0.0
	DayNightManager.day = 2
	check(site.can_interact(player) and site.pay_cost(player) == {Const.RES_FOOD: 1}, "2. günden sonra küçük yiyecek bedeli: %s" % site.pay_cost(player))
	check(site.get_title() == "Kazık çak (1/%d)" % hours.size() and site.get_prompt().begins_with("Kazık çak ("), "adı: %s / %s" % [site.get_title(), site.get_prompt()])
	# Yükseltme karşılanabiliyorsa ya da ana görev onu istiyorsa önce gelir.
	_only(20, 50, 20)
	check(site.pay_cost(player).has(Const.RES_METAL), "yükseltme karşılanabiliyorsa o sunulur")
	_only(0, 5)
	check(site.pay_cost(player).has(Const.RES_METAL), "yiyecek yokken yükseltmenin eksiği görünür")
	_only(20, 5)
	var qm := QuestManager.find(get_tree())
	var active: Array = qm._active.duplicate(true)
	qm._active.assign([{"id": &"bolum3_buyuk_saldiri", "objective": 0, "progress": 0}])
	check(qm.wants_upgrade("wall") and site.pay_cost(player).has(Const.RES_METAL), "ana görev duvar yükseltmesini isterken bedeli saklanmaz")
	qm._active.assign(active)
	# Ödeme: hemen bir sıra; sonraki sıra günün ileri saatinde.
	site.interact(player)
	check(w.stake_rows() == 1 and ResourceManager.get_amount(Const.RES_FOOD) == 19, "bedel ödenince bir sıra çakılır")
	check(not w.can_stake(), "ikinci sıra saatini bekler")
	for i in range(1, hours.size()):
		DayNightManager.phase_time = hours[i]
		site.interact(player)
		check(w.stake_rows() == i + 1, "%d. sıra %.0f. saniyede" % [i + 1, hours[i]])
	check(not w.can_stake() and hours[-1] >= DayNightManager.day_length - 40.0, "en çok %d sıra; sonuncusu akşamındır" % hours.size())
	check((w.get_node("Stakes") as Wall.Stakes).rows == hours.size() and (w.get_node("Stakes") as Node2D).scale.x > 0.0, "kazıklar duvarın dış yanında görünür")
	# Yakından vuran zombi yaralanır ve kazık aşınır; uzaktan vuran etkilenmez.
	var z := ZOMBIE.instantiate() as Zombie
	z.process_mode = Node.PROCESS_MODE_DISABLED
	map.add_child(z)
	z.global_position = w.global_position + Vector2(20, 0)
	var hits := w.stake_hits
	var hp := z.health.health
	w.health.take_damage(1.0, z)
	check(w.stake_hits == hits - 1 and is_equal_approx(z.health.health, hp - Wall.CONFIG.damage), "vuran zombi yaralanır, kazık aşınır")
	z.global_position.x = w.global_position.x + 130.0
	w.health.take_damage(1.0, z)
	check(w.stake_hits == hits - 1, "uzaktan gelen asit kazığı harcamaz")
	z.global_position.x = w.global_position.x + 20.0
	w.stake_hits = 1
	w.health.take_damage(1.0, z)
	hp = z.health.health
	w.health.take_damage(1.0, z)
	check(w.stake_rows() == 0 and is_equal_approx(z.health.health, hp), "kazık bitince etkisi biter")
	z.free()
	# Gece çakılmaz; gün doğunca kalan sökülür.
	w.stake_hits = 4
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(not w.can_stake(), "gece kazık çakılmaz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day = 3
	DayNightManager.phase_time = 0.0
	EventBus.day_started.emit(3)
	check(w.stake_rows() == 0 and w.can_stake(), "sabah kazıklar sökülür, yeniden çakılabilir")
	# Basılı tutarken yükseltme karşılanabilir olursa ödeme onun bedeline kaymaz.
	_only(20, 5)
	var pay := HoldPayment.new(player.gun.config)
	check(pay.begin(site, player), "kazık ödemesi başlar")
	pay.tick(0.1, player, site, true)
	_only(20, 50, 20)
	for i in 60:
		pay.tick(0.1, player, site, true)
	check(not site.is_upgrading() and w.stake_rows() == 0, "bedel değişince ödeme durur, yeni basış ister")
	await _close_map()

func _test_stake_save() -> void:
	await _open_map()
	_build("Headquarters")
	_build("WallNearLeft")
	DayNightManager.day = 2
	_only(20)
	_site("WallNearLeft").interact(player)
	check((_wall("WallNearLeft").get_node("Stakes") as Node2D).scale.x < 0.0, "sol duvarda kazık sola bakar")
	var saved := JSON.parse_string(JSON.stringify(SaveManager.collect())) as Dictionary
	var hits := _wall("WallNearLeft").stake_hits
	await _close_map()
	await _open_map()
	SaveManager.apply(saved)
	await _physics()
	check(_wall("WallNearLeft").stake_hits == hits and hits > 0, "kazık kayıttan döner (yükleme sabahı onu sökmez)")
	# Eski kayıtta kazık alanı yok.
	((saved["build_site:WallNearLeft"] as Dictionary)["building"] as Dictionary).clear()
	SaveManager.apply(saved)
	await _physics()
	check(_wall("WallNearLeft") != null and _wall("WallNearLeft").stake_hits == 0, "eski kayıtta duvar kazıksız gelir")
	await _close_map()

## Gece yakında zombi varken yalnız ateş ipucu görünür; öbürleri dövüş bitince döner.
func _test_night_hints() -> void:
	var old_path := HintStore.path
	HintStore.path = HINT_FILE
	HintStore.reset()
	await _open_map()
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	hints.set_process(false)
	HintStore.mark_seen(HintOverlay.FIRE)
	HintStore.mark_seen(HintOverlay.MOVE)
	HintStore.mark_seen(HintOverlay.RUN)
	hints._queue.clear()
	player.gun.process_mode = Node.PROCESS_MODE_DISABLED
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	hints.show_hint(&"weather")
	hints.request_hint(&"morale")
	var z := ZOMBIE.instantiate() as Zombie
	z.process_mode = Node.PROCESS_MODE_DISABLED
	map.add_child(z)
	z.global_position = player.global_position + Vector2(150, 0)
	TargetIndex.invalidate()
	for i in 40:
		hints._process(0.1)
	check(not hints.is_showing() and hints.queued_hints().has(&"morale"), "gece dövüşünde ipucu gizlenir, sıradaki bekler")
	z.free()
	TargetIndex.invalidate()
	hints._process(0.1)
	check(hints.current_id() == &"weather", "dövüş bitince ipucu geri gelir: %s" % hints.current_id())
	# Ateş ipucu dövüşün kendisini anlatır: o çıkar.
	HintStore.reset()
	z = ZOMBIE.instantiate() as Zombie
	z.process_mode = Node.PROCESS_MODE_DISABLED
	map.add_child(z)
	z.global_position = player.global_position + Vector2(150, 0)
	TargetIndex.invalidate()
	for i in 10:
		hints._process(0.1)
	check(hints.current_id() == HintOverlay.FIRE, "ateş ipucu dövüşte çıkar: %s" % hints.current_id())
	z.free()
	await _close_map()
	HintStore.reset()
	HintStore.path = old_path
