extends Node
## Aşama 1a, kısa ve okunur gece: yön oku ekipmansız, ekran dışında yakın doğum, ilk gece tek yan,
## dalga bitince erken şafak (final ve Denek 0 hariç), hikâye baskını, gerçek ilk gecenin süresi.

const MAP := "res://scenes/world/test_map.tscn"
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")
const HOME := ["Headquarters", "WallNearLeft", "WallNearRight"]

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (gece): ", msg)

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
	Equipment.reset()
	DayNightManager.reset()

func _night(t := 0.0) -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.phase_time = t

func _new_map(built: Array = HOME) -> Node:
	_reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	for nm: String in built:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	await _physics()
	return map

func _wm(map: Node) -> WaveManager:
	return map.get_node("Systems/WaveManager") as WaveManager

func _player() -> Player:
	return get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player

func _wall_x(map: Node, nm: String) -> float:
	return (map.get_node("BuildSites/" + nm) as Node2D).global_position.x

func _kill(wm: WaveManager) -> void:
	for z in wm.living_zombies():
		HealthComponent.of(z).take_damage(1.0e6)

# --- Erken şafak saati ---
func _test_early_dawn_clock() -> void:
	_reset()
	var dn := DayNightManager
	check(not dn.end_night_early(4.0), "gündüz erken şafak olmaz")
	_night(30.0)
	check(dn.end_night_early(4.0) and dn.is_early_dawn(), "gecenin ortasında şafak başlar")
	check(not dn.end_night_early(4.0), "ikinci kez başlamaz")
	dn._process(2.0)
	var mid := dn.clock_hours()
	check(dn.is_night() and mid > 5.4 and mid < 6.0, "saat hızla şafağa gelir, gökyüzü ağarır (%.2f)" % mid)
	dn._process(1.9)
	check(dn.is_night(), "süre dolmadan gün doğmaz")
	dn._process(0.2)
	check(not dn.is_night() and dn.day == 2 and dn.phase_time < 1.0 and not dn.is_early_dawn(), "süre dolunca 2. gün baştan başlar")
	_night(30.0)
	dn.end_night_early(4.0)
	dn._process(2.0)
	dn.cancel_early_dawn()
	check(dn.is_night() and is_equal_approx(dn.phase_time, 30.0), "geri alınınca saat kaldığı yere döner")
	dn.night_hold = true
	check(not dn.end_night_early(4.0), "gece tutulurken erken şafak yok")
	dn.night_hold = false
	_night(dn.night_length - 2.0)
	check(not dn.end_night_early(4.0), "şafağa az kalmışken gece uzamaz")
	_reset()

# --- Dalga bitince şafak; final ve Denek 0 hariç ---
func _cleared_night(flag: StringName) -> WaveManager:
	_reset()
	if flag != &"":
		StoryState.set_flag(flag)
	var wm := WAVE_SCENE.instantiate() as WaveManager
	wm.spawn_points = [Vector2(-300, 0), Vector2(300, 0)]
	wm.enemy_container = self
	add_child(wm)
	DayNightManager.day = 3
	_night(5.0)
	wm.start_wave(3, 0.1)
	await _wait(func() -> bool: return wm.plan.is_empty(), 3.0)
	check(wm.living_zombies().size() == wm.wave_size_for_day(3) + (1 if wm.denek0_in_wave else 0) or wm.is_final, "dalga doğdu")
	check(not DayNightManager.is_early_dawn(), "zombiler yaşarken şafak yok")
	_kill(wm)
	check(await _wait(func() -> bool: return not wm.wave_active, 4.0), "dalga temizlendi %s" % flag)
	return wm

func _test_wave_ends_night() -> void:
	var wm := await _cleared_night(&"")
	check(DayNightManager.is_early_dawn(), "son zombi ölünce şafak başlar")
	# Şafak sökerken yeni saldırı eklenirse gece sürer.
	wm.add_extra({"walker": 1}, 1, 0.0)
	check(wm.wave_active and not DayNightManager.is_early_dawn() and DayNightManager.phase_time < 20.0, "yeni saldırı şafağı geri alır")
	await _wait(func() -> bool: return wm.plan.is_empty(), 3.0)
	_kill(wm)
	check(await _wait(func() -> bool: return DayNightManager.day == 4, wm.config.early_dawn_sec + 3.0), "o da ölünce gün doğar")
	wm.free()
	for flag: StringName in [&"denek0_gecesi", &"final_gecesi"]:
		wm = await _cleared_night(flag)
		check(not DayNightManager.is_early_dawn(), "%s: erken şafak yok" % flag)
		await _physics(30)
		check(DayNightManager.is_night(), "%s: gece sürer" % flag)
		wm.free()
	_reset()

# --- İlk gece tek yan ---
func _test_first_night_one_side() -> void:
	_reset()
	var wm := WAVE_SCENE.instantiate() as WaveManager
	add_child(wm)
	for ch in [0, 1, 3]:
		var sides := {}
		for e in wm.build_plan(1, ch, false, false, 20.0):
			sides[e["side"]] = true
		check(sides.size() == 1, "ilk gece tek yandan (bölüm %d)" % ch)
		sides.clear()
		for e in wm.build_plan(2, ch, false, false, 20.0):
			sides[e["side"]] = true
		check(sides.size() == 2, "ikinci gece iki yandan (bölüm %d)" % ch)
	check(wm.next_wave_sides().size() == 1, "ok da ilk gece tek yan gösterir")
	wm.free()

# --- Doğum yeri ---
func _test_spawn() -> void:
	var map := await _new_map()
	var wm := _wm(map)
	var cfg := wm.config
	var p := _player()
	var left := _wall_x(map, "WallNearLeft") - cfg.spawn_distance
	var right := _wall_x(map, "WallNearRight") + cfg.spawn_distance
	check(is_equal_approx(wm.spawn_position(0).x, left) and is_equal_approx(wm.spawn_position(1).x, right), "zombiler yakın duvarların doğum uzaklığı kadar ötesinde doğar")
	for x in [right - 200.0, right, right + 200.0]:
		p.global_position.x = x
		var sx := wm.spawn_position(1).x
		check(sx >= x + cfg.spawn_view_clearance - 0.1 and sx >= right - 0.1, "duvar dışındaki oyuncunun ekranında doğmaz (%.0f → %.0f)" % [x, sx])
	p.global_position.x = 0.0
	# Nüfusa göre ölçeklenen gerçek dalgada okun sayısı planla aynı.
	for day in [1, 2, 4, 9]:
		var c: Array[int] = [0, 0]
		for e in wm.build_plan(day, 1, false, false, 20.0):
			c[int(e["side"])] += 1
		check(wm.wave_side_counts(day, 1, false, false) == c, "gün %d: yön sayıları planla aynı %s" % [day, c])
	# Hikâye baskını aynı kuralla doğar, dalgaya girer ve o ölmeden şafak sökmez.
	StoryState.set_chapter(7)
	var dir := map.get_node("Systems/StoryDirector") as StoryDirector
	dir.apply_choice_1(&"force")
	var extra := wm.pending_extra_count()
	check(extra > 0, "zorla kararı baskını sıraya aldı")
	var old_scale := Engine.time_scale
	Engine.time_scale = 6.0
	DayNightManager.day = 9
	DayNightManager.phase_time = DayNightManager.day_length
	await _physics(4)
	var total := wm.plan.size() + wm.spawned_count
	check(DayNightManager.is_night() and wm.extra_count == extra and total > extra, "baskın gecenin dalgasına katıldı (%d + %d)" % [total - extra, extra])
	var seen := {}
	var births: Array[float] = []
	var early := false
	while DayNightManager.is_night() and (wm.wave_active or not wm.plan.is_empty()):
		await get_tree().physics_frame
		for z in wm.living_zombies():
			if not seen.has(z):
				seen[z] = true
				births.append(absf(z.spawn_x - (left if z.spawn_x < 0.0 else right)))
				HealthComponent.of(z).take_damage(1.0e6)
		early = early or (DayNightManager.is_early_dawn() and wm.wave_active)
	check(births.size() == total and births.max() < 1.0, "baskının ve dalganın hepsi sınırın doğum uzaklığı kadar ötesinde doğdu (%d)" % births.size())
	check(not early and DayNightManager.is_early_dawn(), "baskın da ölünce şafak söker")
	Engine.time_scale = old_scale
	map.free()
	await _physics()

# --- Yön oku ---
func _test_arrows() -> void:
	var map := await _new_map()
	var wm := _wm(map)
	var hud := map.get_node("UI/Hud") as Hud
	var arrows := hud.wave_arrows
	var day_len := DayNightManager.day_length
	hud.refresh_wave()
	check(hud.wave_sides_shown().is_empty(), "sabah ok yok")
	DayNightManager.phase_time = day_len - wm.config.side_warning_sec + 1.0
	hud.refresh_wave()
	check(not Equipment.has(WaveArrows.RADIO) and hud.wave_sides_shown() == wm.next_wave_sides() and hud.wave_sides_shown() == [1], "akşam ekipmansız ok belirir: %s" % [hud.wave_sides_shown()])
	check(_noticed(hud, "Gece sürüsü sağdan gelecek"), "yön bir kez yazıyla da söylenir")
	check(arrows.count_text(1) == "", "Telsiz Yükselticisi yokken sayı yazmaz")
	var vp := hud.get_viewport_rect()
	for side in [0, 1]:
		var r := arrows.arrow_rect(side)
		check(vp.encloses(r) and (r.position.x < 20.0 if side == 0 else r.end.x > vp.size.x - 20.0), "ok ekran kenarında: %s" % r)
		check(not r.intersects(hud.panel_rect()), "ok HUD panelinin üstüne binmez")
		var tc := map.get_node("UI/TouchControls") as TouchControls
		for c: Control in [tc.joystick, tc.interact_button, tc.menu_button]:
			check(not r.intersects(c.get_global_rect()), "ok %s ile çakışmaz" % c.name)
	# Telsiz Yükselticisi: sabahtan ok ve sayı.
	DayNightManager.phase_time = 5.0
	Equipment.grant(WaveArrows.RADIO)
	hud.refresh_wave()
	check(hud.wave_sides_shown() == [1] and arrows.count_text(1) == "2" and arrows.count_text(0) == "", "Telsiz Yükselticisi sabahtan yönü ve sayıyı gösterir")
	Equipment.reset()
	hud.refresh_wave()
	check(hud.wave_sides_shown().is_empty(), "Yükseltici yokken yeniden akşamı bekler")
	# Gece: doğmamış ya da ekran dışındaki zombi varken yanar, ekrana girince söner.
	wm.set_process(false)
	_player().global_position.x = _wall_x(map, "WallNearRight") - 40.0
	DayNightManager.phase_time = day_len
	await _physics(4)
	hud.refresh_wave()
	check(wm.wave_active and hud.wave_sides_shown() == [1], "gece doğmamış dalga için ok yanar")
	wm.set_process(true)
	check(await _wait(func() -> bool: return wm.living_zombies().size() == 2, 20.0), "iki zombi doğdu")
	hud.refresh_wave()
	check(hud.wave_sides_shown() == [1], "ekran dışındaki zombi için ok yanar")
	# Duvar alarmı: yalnız ekran dışındaki duvar için, bir kez yazıyla.
	var near_wall := (map.get_node("BuildSites/WallNearRight") as BuildSite).building
	near_wall.health.take_damage(1.0, wm.living_zombies()[0])
	check(not arrows.is_alarmed(1), "ekrandaki duvar için alarm yok")
	var far_wall := (map.get_node("BuildSites/WallNearLeft") as BuildSite).building
	far_wall.health.take_damage(1.0)
	check(not arrows.is_alarmed(0), "zombiden gelmeyen hasar alarm vermez")
	far_wall.health.take_damage(1.0, wm.living_zombies()[0])
	check(arrows.is_alarmed(0) and _noticed(hud, "Sol duvar saldırıda!"), "ekran dışındaki duvar dövülünce alarm")
	for z in wm.living_zombies():
		z.global_position.x = _player().global_position.x + 150.0
	await _physics(2)
	hud.refresh_wave()
	check(hud.wave_sides_shown() == [0], "o yanda ekran dışında zombi yokken de dövülen duvarın oku yanıp söner")
	await get_tree().process_frame
	await get_tree().process_frame
	check(arrows.drawn_sides() == [0], "alarm oku çizili: %s" % [arrows.drawn_sides()])
	arrows._process(WaveArrows.ALARM_SEC)
	hud.refresh_wave()
	check(hud.wave_sides_shown().is_empty(), "alarm bitince, zombiler ekrandayken ok söner")
	await get_tree().process_frame
	await get_tree().process_frame
	check(arrows.drawn_sides().is_empty(), "sönen ok ekranda çizili kalmaz: %s" % [arrows.drawn_sides()])
	# Duvarı aşıp öbür yana geçen zombi, geldiği yanda değil olduğu yanda gösterilir.
	wm.living_zombies()[0].global_position.x = _player().global_position.x - 500.0
	hud.refresh_wave()
	check(hud.wave_sides_shown() == [0], "içeri giren zombi olduğu yanda gösterilir")
	_kill(wm)
	check(await _wait(func() -> bool: return DayNightManager.is_early_dawn(), 4.0), "dalga bitti")
	check(hud.wave_sides_shown().is_empty() and DayNightManager.is_early_dawn(), "ok söner, şafak söker")
	# İki yandan gelecek dalga (2. gün) iki ok ve bildirim.
	check(await _wait(func() -> bool: return DayNightManager.day == 2, 8.0), "gün doğdu")
	DayNightManager.phase_time = day_len - 10.0
	hud.refresh_wave()
	check(hud.wave_sides_shown().size() == 2 and _noticed(hud, "Gece sürüsü iki yandan gelecek"), "ikinci akşam iki ok")
	map.free()
	await _physics()

func _noticed(hud: Hud, text: String) -> bool:
	for i in hud.notice_count():
		if hud.notice_text(i) == text:
			return true
	return false

# --- Gerçek ilk gece: süre, lider duvarda ve lider Karargâh'ta ---
func _test_real_first_night() -> void:
	for at_wall: bool in [true, false]:
		var map := await _new_map()
		var p := _player()
		var hq := map.get_node("BuildSites/Headquarters") as BuildSite
		p.global_position.x = _wall_x(map, "WallNearRight") - 40.0 if at_wall else hq.global_position.x
		var old_scale := Engine.time_scale
		Engine.time_scale = 4.0
		DayNightManager.phase_time = DayNightManager.day_length - 0.5
		await _wait(func() -> bool: return DayNightManager.is_night(), 5.0)
		var t := 0.0
		while DayNightManager.is_night() and not GameState.is_game_over:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		Engine.time_scale = old_scale
		var wall := (map.get_node("BuildSites/WallNearRight") as BuildSite).building
		print("  ilk gece, lider %s: %.0f sn, can %.0f, mermi %d, duvar %s" % ["duvarda" if at_wall else "Karargâh'ta", t, p.health.health,
				p.gun.total(), "%.0f" % wall.health.health if is_instance_valid(wall) else "yıkık"])
		check(is_instance_valid(wall), "ilk gece duvar yıkılmaz")
		check(t < 60.0, "ilk gece 60 saniyeden kısa (%.0f)" % t)
		check(p.health.health >= 40.0, "pasif liderin de payı var (can %.0f)" % p.health.health)
		check(not p.is_dead and DayNightManager.day == 2, "lider ilk geceyi sağ geçirir (%s)" % ["duvarda" if at_wall else "Karargâh'ta"])
		if at_wall:
			check(p.health.health == p.health.max_health, "duvarın arkasındaki lider can kaybetmez")
		map.free()
		await _physics()

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	# DayNightManager oyun açılışında `day_started`'ı kare sonunda yayar; dalgayı kesmesin.
	await _physics()
	_test_early_dawn_clock()
	await _test_wave_ends_night()
	_test_first_night_one_side()
	await _test_spawn()
	await _test_arrows()
	await _test_real_first_night()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	_reset()
	return failures
