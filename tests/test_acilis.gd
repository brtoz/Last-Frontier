extends Node
## Kingdom tarzı açılış: oyun iki köylüyle başlar, yalnız Karargâh'ın kaba inşaatı görünür; Karargâh
## kurulunca iki yan nokta, iki yakın duvar ve iki kule açılır; bir yanda ilk bina kurulunca o yanda iki kilitsiz
## nokta birden açık durur (ayrıntı: test_zincir.gd). İki yakın duvar dış duvarları, dış duvar kendi yanındaki dış noktaları açar.
## Ayrıca: ortak yerleşim sınırı (SettlementBounds) ve yerleşimdeki çizimlerin birbirine binmemesi.

const MAP := "res://scenes/world/test_map.tscn"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (acilis): ", msg)

func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func _open(map: Node) -> Array:
	var out: Array = []
	for s in map.get_node("BuildSites").get_children():
		if s is BuildSite and (s as BuildSite).revealed:
			out.append(String(s.name))
	out.sort()
	return out

func _site(map: Node, nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _build(map: Node, nm: String) -> void:
	_site(map, nm)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()

## Halkalar ve ortak sınır: açılmış nokta → kurulu yakın duvar → dış duvar; duvar yıkılınca geri çekilir.
func _test_rings(map: Node) -> void:
	var um := map.get_node("Systems/UnitManager") as UnitManager
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	var bag := PlayerBag.of(get_tree().get_first_node_in_group(Const.GROUP_PLAYER))
	var near_l := _site(map, "WallNearLeft").global_position.x
	var near_r := _site(map, "WallNearRight").global_position.x
	var outer_l := _site(map, "WallLeft").global_position.x
	var outer_r := _site(map, "WallRight").global_position.x
	check(SettlementBounds.edges(get_tree()) == Vector2(near_l, near_r), "duvar yokken sınır açılmış yakın noktalar")
	_build(map, "WallNearLeft")
	check(not _site(map, "WallLeft").revealed, "tek yakın duvarla dış duvar açılmaz (görevin iki duvarı yakın halkadır)")
	_build(map, "WallNearRight")
	check(_site(map, "WallLeft").revealed and _site(map, "WallRight").revealed, "yakın halka kapanınca iki dış duvar açılır")
	for nm in ["ResearchDesk", "MedicineDepot", "MetalWorkshop", "AmmoWorkshop", "Hospital", "Generator", "RepairStation"]:
		check(not _site(map, nm).revealed, "dış duvar yokken %s kapalı" % nm)
	check(SettlementBounds.edges(get_tree()) == Vector2(near_l, near_r), "açılan ama kurulmayan dış duvar sınırı genişletmez")
	check(bag.is_in_settlement(near_r) and not bag.is_in_settlement(near_r + 1.0), "çanta sınırın içinde boşalır")
	check(is_equal_approx(um.wall_inner_x(-1.0), near_l + um.setup.wall_inset), "asker hattı yakın duvarın içi")
	check(is_equal_approx(wm.spawn_position(0).x, near_l - wm.config.spawn_distance)
			and is_equal_approx(wm.spawn_position(1).x, near_r + wm.config.spawn_distance), "dalga sınırın ötesinde doğar")
	var u := um.get_units()[0] as Unit
	check(u._is_outside(near_l - 100.0) and not u._is_outside(near_l), "birlik için dışarısı yakın duvarın ötesi")

	_build(map, "WallRight")
	check(SettlementBounds.edges(get_tree()) == Vector2(near_l, outer_r), "dış duvar yalnız kendi yanında sınırı genişletir")
	check(_site(map, "AmmoWorkshop").revealed and _site(map, "RepairStation").revealed, "sağ dış duvar kendi yanını sıraya sokar; kilitliler arkasını bekletmez")
	check(not _site(map, "ResearchDesk").revealed, "öbür yan kapalı kalır")
	_build(map, "WallLeft")
	check(_site(map, "ResearchDesk").revealed and _site(map, "MetalWorkshop").revealed and not _site(map, "MedicineDepot").revealed,
			"sol dış duvar: hikâye kilitli masa zinciri bekletmez")
	check(not u._is_outside(outer_l), "dış duvar kurulunca dışarısı onun ötesi")
	check(is_equal_approx(wm.spawn_position(0).x, outer_l - wm.config.spawn_distance), "doğum yeri dış duvarla birlikte uzaklaşır")
	_site(map, "WallRight").building.health.take_damage(100000.0)
	check(SettlementBounds.edges(get_tree()) == Vector2(outer_l, near_r), "dış duvar yıkılınca sınır yakın duvara çekilir")
	_test_layout(map)

## Yerleşimdeki çizimler (yapılar, kamplar, sandıklar, park eden araç) yatayda birbirine binmez.
func _test_layout(map: Node) -> void:
	var spans: Array = []  # [ad, sol, sağ]
	for s in map.get_node("BuildSites").get_children():
		if not s is BuildSite:
			continue
		var tex := VisualKit.load_frames(VisualKit.frames_path("buildings", (s as BuildSite).building_data.id)).get_frame_texture(&"idle", 0)
		var x: float = (s as Node2D).global_position.x
		spans.append([String(s.name), x - tex.get_width() * 0.5, x + tex.get_width() * 0.5])
	# Karargâh'ın soldaki boşlukta duran silah askısı da çizimlere binmez.
	var rack := _site(map, "Headquarters").building.get_node("WeaponStand") as RoleStand
	var rack_w := (rack.get_node("Sprite") as Sprite2D).texture.get_width()
	spans.append(["Silah askısı", rack.global_position.x - rack_w * 0.5, rack.global_position.x + rack_w * 0.5])
	for c in map.get_node("Regions/Baslangic/Camps").get_children():
		var w := (c.get_node("Sprite") as Sprite2D).texture.get_width()
		spans.append([String(c.name), (c as Node2D).global_position.x - w * 0.5, (c as Node2D).global_position.x + w * 0.5])
	for c in map.get_node("Regions/Baslangic/Caches").get_children():
		var x: float = (c as Node2D).global_position.x
		var w := VisualComponent.of(c).frames.get_frame_texture(VisualComponent.of(c).default_anim, 0).get_width()
		spans.append([String(c.name), x - w * 0.5, x + w * 0.5])
	var v := Vehicle.find(get_tree())
	var vw := VisualComponent.of(v.get_node("Drive")).frames.get_frame_texture(VisualComponent.of(v.get_node("Drive")).default_anim, 0).get_width()
	spans.append(["Araç", v.parking_x - vw * 0.5, v.parking_x + vw * 0.5])
	spans.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for i in range(1, spans.size()):
		check(float(spans[i][1]) >= float(spans[i - 1][2]), "%s ile %s çizimi üst üste: %s / %s" % [spans[i - 1][0], spans[i][0], spans[i - 1], spans[i]])
	var near_l := _site(map, "WallNearLeft").global_position.x
	var near_r := _site(map, "WallNearRight").global_position.x
	for nm in ["Storage", "Tower", "TowerRight", "WoodWorkshop", "Farm", "Barracks", "EngineeringWorkshop"]:
		var x := _site(map, nm).global_position.x
		check(x > near_l and x < near_r, "%s yakın halkanın içinde" % nm)
	check(near_l >= -480.0 and near_r <= 500.0, "yakın halka Karargâh'a yakın (%d, %d)" % [near_l, near_r])
	for s in spans:
		if s[0] in ["KampBati", "KampDogu", "Araç", "baslangic_hurda"]:
			check(float(s[2]) <= near_l or float(s[1]) >= near_r, "%s yakın halkanın dışında" % s[0])

## Halkasız eski kayıt: kurulu WallLeft/WallRight yerinde ve canıyla açılır, sınır onlardır; yakın noktalar
## boş ve kurulabilir gelir, önceden açık noktalar açık kalır.
func _test_old_save() -> void:
	ResourceManager.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	JobBoard.reset()
	var a: Node = load(MAP).instantiate()
	add_child(a)
	await _frames(4)
	_build(a, "Headquarters")
	for nm in ["WallLeft", "WallRight"]:
		_site(a, nm)._spawn_building(123.0, {}, 1)
	var saved := JSON.parse_string(JSON.stringify(SaveManager.collect())) as Dictionary
	for nm in ["WallNearLeft", "WallNearRight", "TowerRight"]:
		check(saved.erase("build_site:" + nm), "%s kayda girer" % nm)
	(saved["build_site:Hospital"] as Dictionary).erase("revealed")
	a.free()
	await _frames(2)
	Settlement.reset()
	RegionManager.reset()
	var b: Node = load(MAP).instantiate()
	add_child(b)
	await _frames(3)
	SaveManager.apply(saved)
	b.refresh_reveals()
	var wl := _site(b, "WallLeft")
	check(wl.state == BuildSite.State.BUILT and is_equal_approx(wl.building.health.health, 123.0), "eski WallLeft kurulu gelir")
	check(_site(b, "WallRight").state == BuildSite.State.BUILT, "eski WallRight kurulu gelir")
	check(SettlementBounds.edges(get_tree()) == Vector2(wl.global_position.x, _site(b, "WallRight").global_position.x), "eski kayıtta sınır kurulu dış duvarlar")
	for nm in ["WallNearLeft", "WallNearRight", "TowerRight"]:
		check(_site(b, nm).state == BuildSite.State.EMPTY and _site(b, nm).can_interact(null), "eski kayıtta %s kurulabilir" % nm)
	check(_site(b, "Hospital").revealed, "eski kayıtta açık nokta açık kalır")
	b.free()
	await _frames(2)

## Yeni oyun, başlangıç stoğuyla: Karargâh ve iki yakın duvar iki köylüyle 90 saniyede biter; Bölüm 1'in
## istediği her yapının noktası oyuncuya açık, kilitsiz ve oyuncunun ödeyebileceği bedeldedir.
func _test_opening_economy() -> void:
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	JobBoard.reset()
	DayNightManager.reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 20 and ResourceManager.get_amount(Const.RES_METAL) == 4
			and ResourceManager.get_amount(Const.RES_FOOD) == 10 and ResourceManager.get_amount(Const.RES_AMMO) == 80, "başlangıç stoğu")
	var hq := _site(map, "Headquarters")
	var walls: Array[BuildSite] = [_site(map, "WallNearLeft"), _site(map, "WallNearRight")]
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	var elapsed := 0.0
	var most := 0
	var mark := func(s: BuildSite) -> bool:
		var v := s.get_node("SiteVisual") as BuildSiteVisual
		v.refresh_goal()
		return v.is_goal_mark_visible()
	var qm := QuestManager.find(get_tree())
	for i in 30:
		if qm.has_begun():
			break
		await get_tree().process_frame
	check(mark.call(hq) and not mark.call(walls[0]), "görev işareti yalnız Karargâh'ta")
	hq.interact(null)
	check(hq.state == BuildSite.State.BUILDING and not mark.call(hq), "Karargâh başlangıç odunuyla başlar, işareti söner")
	while elapsed < 90.0 and not (walls[0].state == BuildSite.State.BUILT and walls[1].state == BuildSite.State.BUILT):
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
		if hq.job != null:
			most = maxi(most, hq.job.worker_count())
		for w in walls:
			if w.state == BuildSite.State.EMPTY and w.can_interact(null):
				w.interact(null)
				check(w.state == BuildSite.State.BUILDING, "duvar toplama yapmadan karşılanır")
	Engine.time_scale = old_scale
	print("  açılış: Karargâh ve iki duvar %.0f sn" % elapsed)
	check(most == 2, "iki köylü Karargâh'ı birlikte kurar (%d)" % most)
	check(elapsed < 90.0, "Karargâh ve iki duvar 90 sn içinde biter")
	check(ResourceManager.get_amount(Const.RES_WOOD) == 0 and ResourceManager.get_amount(Const.RES_METAL) == 4, "odun tam yeter, metal kuleye kalır")

	var quest := load("res://data/quests/bolum1_ilk_siginak.tres") as QuestData
	for o: QuestObjective in quest.objectives:
		if o.type != "build":
			continue
		var usable := 0
		for s in map.get_node("BuildSites").get_children():
			var site := s as BuildSite
			if site == null or site.building_data.id != o.target or not site.visible:
				continue
			if site.state == BuildSite.State.BUILT or (site.can_interact(null) and not site.is_locked()
					and site.building_data.prerequisite_met(get_tree()) and site.building_data.research_met(get_tree())
					and int(site.building_data.cost.get(Const.RES_METAL, 0)) <= ResourceManager.get_amount(Const.RES_METAL)):
				usable += 1
		check(usable >= o.amount, "Bölüm 1 hedefi '%s' için açık nokta var (%d/%d)" % [o.description, usable, o.amount])
	map.free()
	DayNightManager.reset()
	JobBoard.reset()
	await _frames(2)

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	var um := map.get_node("Systems/UnitManager") as UnitManager
	var counts: Dictionary = um.get_counts()
	check(int(counts.get(Const.ROLE_WORKER, 0)) == 2 and um.get_units().size() == 2, "oyun iki düz köylüyle başlar: %s" % str(counts))
	check(_open(map) == ["Headquarters"], "açılışta yalnız Karargâh görünür: %s" % str(_open(map)))
	var hq := map.get_node("BuildSites/Headquarters") as BuildSite
	var barracks := map.get_node("BuildSites/Barracks") as BuildSite
	var storage := map.get_node("BuildSites/Storage") as BuildSite
	check(hq.visible and hq.can_interact(null), "Karargâh noktası etkileşilebilir")
	check(not barracks.visible and not barracks.can_interact(null) and barracks.is_locked(), "açılmamış nokta görünmez ve etkileşilemez")
	var menu := map.get_node("UI/ManagementMenu") as ManagementMenu
	menu.refresh()
	check(menu.site_row_count() == 1, "yönetim ekranında yalnız açık nokta listelenir (%d)" % menu.site_row_count())

	hq._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	var open1 := _open(map)
	check(open1 == ["Barracks", "Headquarters", "Tower", "TowerRight", "WallNearLeft", "WallNearRight", "WoodWorkshop"],
			"Karargâh kurulunca iki yan nokta (Odun Atölyesi, Kışla), iki yakın duvar ve iki kule açılır: %s" % str(open1))
	check(barracks.visible and barracks.can_interact(null), "açılan nokta etkileşilebilir")
	check(not storage.revealed, "zincirin ilerisi henüz kapalı")

	(map.get_node("BuildSites/WoodWorkshop") as BuildSite)._spawn_building(-1.0, {}, 1)
	barracks._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	var open2 := _open(map)
	var farm := map.get_node("BuildSites/Farm") as BuildSite
	check(open2.has("Farm") and open2.has("EngineeringWorkshop"), "kurulan nokta sonrakini açar: %s" % str(open2))
	check(not farm.is_locked() and not farm.pay_cost(null).is_empty(), "Çiftlik hikâyeyi beklemeden kurulabilir")
	check(open2.has("Storage"), "ilk binadan sonra Çiftlik ile Depo birlikte açılır")
	farm._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	check(not open2.has("WallLeft") and not open2.has("WallRight"), "yakın halka kapanmadan dış duvarlar kapalı")
	_test_rings(map)

	# Kayıt: açıklık kalıcıdır; eski kayıtta (alan yok) nokta açık gelir.
	var d := storage.get_save_data()
	check(d.get("revealed") == true, "açıklık kayda yazılır")
	var last := map.get_node("BuildSites/MedicineDepot") as BuildSite
	check(last.get_save_data().get("revealed") == false, "kapalı nokta kayıtta kapalı")
	last.load_save_data({"state": BuildSite.State.EMPTY})
	check(last.revealed and last.visible, "eski kayıtta nokta açık sayılır")

	# İlk gece küçük dalga.
	var cfg := load("res://data/zombies/wave_config.tres") as WaveConfig
	check(cfg.wave_size(1) == 2, "ilk gece 2 zombi (%d)" % cfg.wave_size(1))
	check(cfg.wave_size(2) > cfg.wave_size(1), "ikinci gece formüle döner")

	map.queue_free()
	await _frames(2)
	await _test_old_save()
	await _test_opening_economy()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	return failures
