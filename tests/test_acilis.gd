extends Node
## Kingdom tarzı açılış: oyun iki köylüyle başlar, yalnız Karargâh'ın kaba inşaatı görünür; Karargâh
## kurulunca iki yan nokta ve iki duvar açılır, sonra her kurulan nokta o yandaki bir sonrakini açar.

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
	check(open1 == ["Barracks", "Headquarters", "WallLeft", "WallRight", "WoodWorkshop"],
			"Karargâh kurulunca iki yan nokta (Odun Atölyesi, Kışla) ve iki duvar açılır: %s" % str(open1))
	check(barracks.visible and barracks.can_interact(null), "açılan nokta etkileşilebilir")
	check(not storage.revealed, "zincirin ilerisi henüz kapalı")

	(map.get_node("BuildSites/WoodWorkshop") as BuildSite)._spawn_building(-1.0, {}, 1)
	barracks._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	var open2 := _open(map)
	check(open2.has("Farm") and open2.has("Tower") and open2.has("EngineeringWorkshop"),
			"kurulan nokta sonrakini açar; hikâye kilidindeki Çiftlik zinciri bekletmez: %s" % str(open2))
	check((map.get_node("BuildSites/Farm") as BuildSite).is_locked(), "Çiftlik görünür ama kilitli")
	check(not open2.has("Storage") and not open2.has("AmmoWorkshop"), "zincir bir adım ilerler")
	(map.get_node("BuildSites/Tower") as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	check(storage.revealed, "Kule kurulunca Depo açılır")

	# Kayıt: açıklık kalıcıdır; eski kayıtta (alan yok) nokta açık gelir.
	var d := storage.get_save_data()
	check(d.get("revealed") == true, "açıklık kayda yazılır")
	var ammo := map.get_node("BuildSites/AmmoWorkshop") as BuildSite
	check(ammo.get_save_data().get("revealed") == false, "kapalı nokta kayıtta kapalı")
	ammo.load_save_data({"state": BuildSite.State.EMPTY})
	check(ammo.revealed and ammo.visible, "eski kayıtta nokta açık sayılır")

	# İlk gece küçük dalga.
	var cfg := load("res://data/zombies/wave_config.tres") as WaveConfig
	check(cfg.wave_size(1) == 2, "ilk gece 2 zombi (%d)" % cfg.wave_size(1))
	check(cfg.wave_size(2) > cfg.wave_size(1), "ikinci gece formüle döner")

	map.queue_free()
	await _frames(2)
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	return failures
