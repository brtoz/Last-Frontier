extends Node
## Büyük dalga ve okunur gece (Aşama 2, KARARLAR 95): takvim, boyutlar, final ve Denek 0 ile çakışma, bir gün
## önceden simge, gece kalan zombi sayacı, Telsiz Yükselticisi'nin sayısı, yönetim ekranı satırı; siste
## tükürücü zombinin askerlerin erişemeyeceği yerde takılıp geceyi uzatmaması.

const MAP := "res://scenes/world/test_map.tscn"
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")
const CONFIG: WaveConfig = preload("res://data/zombies/wave_config.tres")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (büyük dalga): ", msg)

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
	get_tree().paused = false
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	Weather.reset()
	RegionManager.reset()
	Equipment.reset()
	DayNightManager.reset()

func _day(day: int, night := false) -> void:
	DayNightManager.day = day
	DayNightManager.phase = DayNightManager.Phase.NIGHT if night else DayNightManager.Phase.DAY
	DayNightManager.phase_time = 5.0

func _new_map() -> Node:
	_reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _physics(6)
	for nm: String in ["Headquarters", "WallNearLeft", "WallNearRight"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	await _physics()
	return map

# --- Takvim ve boyut ---
func _test_calendar() -> void:
	var big: Array[int] = []
	for d in range(1, 22):
		if CONFIG.is_big_day(d):
			big.append(d)
	check(big == [5, 10, 15, 20], "büyük dalga 5. gün ve sonra her 5 günde bir: %s" % [big])
	for d in [5, 10, 15, 20]:
		var normal := CONFIG.scaled_count(CONFIG.wave_size(d, 5), 16)
		var next := CONFIG.scaled_count(CONFIG.wave_size(d + 1, 5), 16)
		var a := CONFIG.night_count(normal, d)
		var b := CONFIG.night_count(next, d + 1)
		check(a >= roundi(normal * 1.25) and a <= CONFIG.big_wave_max_count, "%d. gece belirgin büyük: %d → %d" % [d, normal, a])
		check(b < next and b < a, "ertesi gece hafif: %d → %d" % [next, b])
		check(a + b <= normal + next, "iki gecenin toplamı artmaz: %d <= %d" % [a + b, normal + next])
	for d in [1, 2, 3, 4, 7, 8, 9]:
		check(CONFIG.night_count(20, d) == 20, "%d. gece sıradan" % d)
	check(CONFIG.final_count > CONFIG.big_wave_max_count, "final en büyük geceden de büyük: %d > %d" % [CONFIG.final_count, CONFIG.big_wave_max_count])
	check(CONFIG.night_count(0, 5) == 0 and CONFIG.night_count(1, 6) == 1, "boş dalga boş, hafif gece en az bir zombi")
	var off: WaveConfig = CONFIG.duplicate()
	off.big_wave_every = 0
	check(not off.is_big_day(5) and off.night_count(20, 6) == 20, "aralık 0: büyük dalga kapalı")

# --- Plan, final ve Denek 0 ---
func _test_plan() -> void:
	_reset()
	var wm := WAVE_SCENE.instantiate() as WaveManager
	add_child(wm)
	for d in [4, 5, 6, 10, 11]:
		var size := CONFIG.scaled_count(CONFIG.wave_size(d, 3), Settlement.population())
		for denek: bool in [false, true]:
			var plan := wm.build_plan(d, 3, false, denek, 20.0)
			var sides := wm.wave_side_counts(d, 3, false, denek)
			check(plan.size() == CONFIG.night_count(size, d, denek) + int(denek), "%d. gece planı (Denek 0: %s): %d" % [d, denek, plan.size()])
			check(sides[0] + sides[1] == plan.size(), "ok sayısı planla aynı: %s / %d" % [sides, plan.size()])
	var with_denek := wm.build_plan(5, 3, false, true, 20.0).size()
	check(with_denek == CONFIG.scaled_count(CONFIG.wave_size(5, 3), Settlement.population()) + 1, "Denek 0 büyük dalganın yerini alır (%d)" % with_denek)
	for d in [5, 6, 7]:
		check(wm.build_plan(d, 10, true, false, 20.0).size() == CONFIG.final_count, "final dalgası güne göre değişmez (%d)" % d)
	# Final gecesi takvim dışı günde de büyük sayılır; Denek 0 sıradan günde sayılmaz.
	_day(7)
	check(not wm.is_big_tonight(), "7. gece sıradan")
	StoryState.set_flag(&"denek0_gecesi")
	check(not wm.is_big_tonight(), "Denek 0 gecesi büyük dalga değildir")
	_day(5)
	check(not wm.is_big_tonight(), "Denek 0 büyük dalganın yerini alınca 'büyük sürü' denmez")
	# Denek 0 öldürülünce o gece büyük sürüye dönmez; ertesi büyük gün etkilenmez.
	_day(5, true)
	wm.start_wave(5, 20.0)
	var before := wm.next_wave_counts()
	StoryState.set_flag(&"denek0_olduruldu")
	check(not wm.is_big_tonight() and wm.next_wave_counts() == before, "Denek 0 ölünce gece sıradan kalır: %s / %s" % [wm.next_wave_counts(), before])
	_day(10)
	check(wm.is_big_tonight(), "sonraki büyük gün yine büyük")
	StoryState.set_flag(&"final_gecesi")
	check(wm.is_big_tonight(), "final gecesi büyüktür")
	wm.free()
	_reset()

# --- Denek 0'ın ertesi günü büyük güne denk gelirse (KARARLAR 103) ---
func _normal(wm: WaveManager, day: int) -> int:
	return CONFIG.scaled_count(wm.config.wave_size(day, StoryState.chapter), Settlement.population())

func _test_after_denek0() -> void:
	var map := await _new_map()
	DayNightManager.running = false
	var hud := map.get_node("UI/Hud") as Hud
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	var menu := map.get_node("UI/ManagementMenu") as ManagementMenu
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	StoryState.set_chapter(8)
	Equipment.grant(WaveArrows.RADIO)
	var big := CONFIG.night_count(_normal(wm, 15), 15)
	check(big > _normal(wm, 15), "15. gece takvimde büyük")
	# Bayrak yokken 14. gün büyük sürü duyurulur; Denek 0 o gece gelecekse duyuru kalkar.
	_day(14)
	hud.refresh_wave()
	check(hud.horde_warning() == &"tomorrow" and hud.horde_count_text() == str(big), "Denek 0 yokken 'Yarın': %s" % hud.horde_count_text())
	StoryState.set_flag(&"denek0_gecesi")
	check(hud.horde_warning() == &"" and not hud.indicators().has(&"horde") and not hints._is_horde_tomorrow(), "Denek 0 bu gece gelecekse yarın için büyük sürü denmez")
	menu.open()
	check(not menu.horde_line().contains("büyük") and menu.horde_line().ends_with("sıradan sürü (%d zombi)" % _normal(wm, 15)), "yönetim satırı: %s" % menu.horde_line())
	menu.close()
	# 14. gece gelir; öldürülse de öldürülmese de 15. gece sıradandır.
	_day(14, true)
	wm.start_wave(14, 20.0)
	check(wm.last_denek0_day == 14 and not wm.is_big_tomorrow(), "gece boyunca da yarın sıradan")
	StoryState.set_flag(&"denek0_olduruldu")
	check(not wm.is_big_tomorrow(), "gece ölünce de yarın sıradan")
	_day(15)
	EventBus.day_started.emit(15)
	var counts := wm.next_wave_counts()
	check(hud.horde_warning() == &"" and not wm.is_big_tonight() and counts[0] + counts[1] == _normal(wm, 15), "15. gün duyuru yok, sayı sıradan: %s" % [counts])
	hud.tick_notices(1000.0)
	DayNightManager.phase_time = DayNightManager.day_length - 10.0
	hud.refresh_wave()
	var said := ""
	for i in hud.notice_count():
		said += hud.notice_text(i)
	check(said.contains("Gece sürüsü") and not said.contains("Büyük"), "akşam bildirimi sıradan: %s" % said)
	# Kayıt: gündüz kaydında da gece kaydında da 15. gece sıradan kalır.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(wm.get_save_data()))
	wm.last_denek0_day = 0
	check(wm.is_big_tonight(), "kayıt olmasaydı 15. gece büyük olurdu")
	wm.load_save_data(saved)
	check(wm.last_denek0_day == 14 and not wm.is_big_tonight(), "Denek 0'ın gecesi kayıttan gelir")
	wm.last_denek0_day = 0
	_day(15, true)
	wm.start_wave(15, 20.0)
	check(wm.plan.size() == big, "yükleme sırasında dalga önce durumsuz kurulur")
	wm.load_save_data(saved)
	check(wm.plan.size() == _normal(wm, 15) and hud.zombies_left_text() == str(wm.plan.size()), "gece kaydında dalga yeniden kurulur: %d" % wm.plan.size())
	check(not wm.is_big_tonight() and wm.add_extra({"walker": 2}, 0, 0.0) == 2, "gelen dalga duyuruyla aynı")
	wm.on_missing_from_save()
	check(wm.last_denek0_day == 0 and wm.plan.size() == _normal(wm, 15) + 2, "eski kayıt: takvim geçerli, eklenen baskın silinmez")
	wm._on_day_started(16)
	# Sonraki geceler takvimdeki gibi: 16. gece hafif, 20. gece büyük.
	wm.last_denek0_day = 14
	_day(16)
	check(wm.wave_size_for_day(16) == CONFIG.night_count(wm.config.wave_size(16, 8), 16) and wm.wave_size_for_day(16) < wm.config.wave_size(16, 8), "16. gece hafif kalır")
	_day(19)
	check(wm.is_big_tomorrow(), "20. gece bir gün önceden duyurulur")
	_day(20)
	check(wm.is_big_tonight(), "20. gece büyük")
	# Öldürülemezse 15. gece yeniden gelir: sıradan dalga ve Denek 0. 20. gece yine büyük.
	StoryState._flags.erase(&"denek0_olduruldu")
	_day(15)
	counts = wm.next_wave_counts()
	check(not wm.is_big_tonight() and counts[0] + counts[1] == _normal(wm, 15) + 1, "yeniden gelirse sıradan dalga ve Denek 0: %s" % [counts])
	_day(15, true)
	wm.start_wave(15, 20.0)
	check(wm.plan.size() == _normal(wm, 15) + 1 and wm.last_denek0_day == 15, "gelen dalga da öyle: %d" % wm.plan.size())
	StoryState.set_flag(&"denek0_olduruldu")
	_day(20)
	check(wm.is_big_tonight(), "15. gece öldürülünce 20. gece büyük")
	# Bayrak gece ortasında konursa Denek 0 o geceye karışmaz, ertesi gece gelir; büyük gece büyük kalır.
	StoryState._flags.erase(&"denek0_olduruldu")
	StoryState._flags.erase(&"denek0_gecesi")
	wm.last_denek0_day = 0
	_day(20, true)
	wm.start_wave(20, 20.0)
	StoryState.set_flag(&"denek0_gecesi")
	var big20 := CONFIG.night_count(_normal(wm, 20), 20)
	check(wm.is_big_tonight() and wm.remaining_count() == big20, "dalga başladıktan sonra konan bayrak geceyi değiştirmez")
	# O gecenin kaydı da öyle: yüklenince Denek 0 aynı gece gelmez, büyük dalga sıradana dönmez.
	saved = JSON.parse_string(JSON.stringify(wm.get_save_data()))
	wm.start_wave(20, 20.0)
	check(wm.denek0_in_wave, "yükleme sırasında dalga önce bayrakla kurulur")
	wm.load_save_data(saved)
	check(not wm.denek0_in_wave and wm.last_denek0_day == 0 and wm.is_big_tonight() and wm.plan.size() == big20, "gece ortası bayrağının kaydı geceyi değiştirmez: %d" % wm.plan.size())
	# Denek 0'lı gecenin kaydı Denek 0'la, bu alanı olmayan eski kayıt bayrağa göre kurulur.
	wm.load_save_data({"denek0_day": 0})
	check(wm.denek0_in_wave and wm.last_denek0_day == 20, "eski gece kaydında bayrak geçerli")
	saved = JSON.parse_string(JSON.stringify(wm.get_save_data()))
	wm.load_save_data(saved)
	check(wm.denek0_in_wave and wm.plan.size() == _normal(wm, 20) + 1, "Denek 0'lı gecenin kaydında yine gelir: %d" % wm.plan.size())
	# 14. gece ortasında konan bayrak 15. günün duyurusunu hemen değiştirir.
	StoryState._flags.erase(&"denek0_gecesi")
	wm.last_denek0_day = 0
	_day(14, true)
	wm.start_wave(14, 20.0)
	check(wm.is_big_tomorrow() and wm.tomorrow_count() == big, "bayraktan önce yarın büyük")
	StoryState.set_flag(&"denek0_gecesi")
	menu.open()
	check(not wm.is_big_tomorrow() and menu.horde_line().ends_with("sıradan sürü (%d zombi)" % (_normal(wm, 15) + 1)), "bayraktan sonra yarın Denek 0 ve sıradan sürü: %s" % menu.horde_line())
	menu.close()
	_day(15)
	counts = wm.next_wave_counts()
	check(not wm.is_big_tonight() and counts[0] + counts[1] == _normal(wm, 15) + 1, "15. günün sayısı gece söylenenle aynı: %s" % [counts])
	map.free()
	await _physics()
	_reset()

# --- Simge, sayaç, Yükseltici, yönetim ekranı ---
func _test_hud() -> void:
	var map := await _new_map()
	DayNightManager.running = false
	var hud := map.get_node("UI/Hud") as Hud
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	var menu := map.get_node("UI/ManagementMenu") as ManagementMenu
	for e: Array in [[1, &""], [3, &""], [4, &"tomorrow"], [5, &"tonight"], [6, &""], [9, &"tomorrow"]]:
		_day(e[0])
		EventBus.day_started.emit(e[0])
		check(hud.horde_warning() == e[1], "%d. gün duyurusu '%s': '%s'" % [e[0], e[1], hud.horde_warning()])
		check(hud.indicators().has(&"horde") == (e[1] != &""), "%d. gün duyuru göstergelerde sayılır" % e[0])
		if e[1] != &"":
			check(hud._horde_when.text == ("Yarın" if e[1] == &"tomorrow" else "Bu gece"), "duyurunun zamanı yazıyla: %s" % hud._horde_when.text)
		check(hud.horde_count_text() == "", "Yükseltici yokken duyuru sayısız")
		check(hud.zombies_left_text() == "", "gündüz sayaç yok")
	# Yükseltici sayıyı bir gün önceden verir.
	Equipment.grant(WaveArrows.RADIO)
	_day(4)
	hud.refresh_wave()
	var expect := wm.build_plan(5, StoryState.chapter, false, false, 20.0).size()
	check(hud.horde_count_text() == str(expect), "Yükseltici yarının sayısını yazar: %s / %d" % [hud.horde_count_text(), expect])
	menu.open()
	check(menu.horde_line() == "Bu gece: sıradan sürü (%d zombi) · Yarın gece: büyük sürü (%d zombi)" % [wm.build_plan(4, StoryState.chapter, false, false, 20.0).size(), expect], "yönetim satırı: %s" % menu.horde_line())
	menu.close()
	Equipment.reset()
	menu.open()
	check(menu.horde_line() == "Bu gece: sıradan sürü · Yarın gece: büyük sürü", "Yükseltici yokken sayısız: %s" % menu.horde_line())
	menu.close()
	# Akşam bildirimi büyük sürüyü söyler.
	_day(5)
	hud.tick_notices(1000.0)
	DayNightManager.phase_time = DayNightManager.day_length - 10.0
	hud.refresh_wave()
	var said := false
	for i in hud.notice_count():
		said = said or hud.notice_text(i).begins_with("Büyük sürü ")
	check(said, "akşam 'Büyük sürü' uyarısı")
	# Gece: sayaç bütün dalgadan başlar, her ölümde azalır, dalga bitince kalkar.
	_day(5, true)
	wm.start_wave(5, 0.2)
	check(hud.zombies_left_text() == str(expect) and hud.horde_warning() == &"", "gece sayacı dalganın tamamı: %s" % hud.zombies_left_text())
	check(not hud.is_day_shown(), "sayaç gün numarasının yerinde")
	await _wait(func() -> bool: return wm.plan.is_empty(), 5.0)
	check(hud.zombies_left_text() == str(expect), "doğunca sayı değişmez")
	HealthComponent.of(wm.living_zombies()[0]).take_damage(1.0e6)
	check(hud.zombies_left_text() == str(expect - 1), "ölen zombi hemen düşer: %s" % hud.zombies_left_text())
	wm.add_extra({"walker": 3}, 0, 0.0)
	hud._process(Hud.POLL_SEC)
	check(hud.zombies_left_text() == str(expect + 2), "gece eklenen baskın sayaca girer: %s" % hud.zombies_left_text())
	await _wait(func() -> bool: return wm.plan.is_empty(), 20.0)
	for z in wm.living_zombies():
		HealthComponent.of(z).take_damage(1.0e6)
	check(hud.zombies_left_text() == "", "dalga bitince sayaç kalkar")
	map.free()
	await _physics()

# --- İlk üç günün gecesi de sade ---
func _test_first_nights() -> void:
	var map := await _new_map()
	DayNightManager.running = false
	var hud := map.get_node("UI/Hud") as Hud
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	for d in [1, 2, 3]:
		_day(d, true)
		wm.start_wave(d, 20.0)
		check(hud.zombies_left_text() != "" and not hud.is_day_shown(), "%d. gece sayaç görünür" % d)
		check(hud.indicators().size() <= 7, "%d. gece en çok 7 kalıcı gösterge: %s" % [d, hud.indicators()])
	map.free()
	await _physics()

# --- Siste tükürücü ---
## Duvarın içindeki tek askere karşı bir tükürücü; döner: `sec` içinde öldü mü.
func _fog_duel(sec: float) -> bool:
	var map := await _new_map()
	DayNightManager.running = false
	Weather.set_current(Weather.FOG)
	_day(2, true)
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	var um := map.get_node("Systems/UnitManager") as UnitManager
	var wall := (map.get_node("BuildSites/WallNearRight") as Node2D).global_position.x
	(get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D).global_position.x = 0.0
	ResourceManager.add(Const.RES_AMMO, 50)
	var u := um.spawn_unit(Const.ROLE_SOLDIER, Vector2(wall - 24.0, 0), 1.0) as Unit
	u.health.max_health = 1.0e6  # sınanan dayanıklılık değil, erişim
	u.health.health = 1.0e6
	u.infection = InfectionConfig.new()
	u.infection.spitter_chance = 0.0
	var z := wm._spawn_one(CONFIG.spitter_stats, 1)
	z.global_position.x = wall + 220.0
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	var dead := await _wait(func() -> bool: return not Targeting.is_alive(z), sec)
	Engine.time_scale = old_scale
	if not dead:
		print("  sis: tükürücü %.0f px uzakta durdu, asker menzili %.0f" % [z.global_position.x - u.global_position.x, u.ranged_range()])
	map.free()
	await _physics()
	return dead

func _test_fog_spitter() -> void:
	var cfg := Weather.config
	check(await _fog_duel(40.0), "sisli gecede tükürücü askerin menziline girer ve ölür")
	# Karşı örnek (eski davranış): sis yalnız askeri kısaltırsa zombi duvarın ötesinde kalır, gece bitmez.
	Weather.config = cfg.duplicate(true)
	Weather.config.fog_night_modifiers.erase(&"zombie_range")
	check(not await _fog_duel(40.0), "hatanın nedeni: kısalmayan zombi menzili")
	Weather.config = cfg
	for id: StringName in [&"soldier_range", &"tower_range"]:
		check(float(cfg.fog_night_modifiers[&"zombie_range"]) <= float(cfg.fog_night_modifiers[id]), "sis zombinin menzilini en az %s kadar kısaltır" % id)

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	await _physics()
	_test_calendar()
	_test_plan()
	await _test_after_denek0()
	await _test_hud()
	await _test_first_nights()
	await _test_fog_spitter()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	_reset()
	return failures
