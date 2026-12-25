extends Node
## Aşama 1b: koşu çubuğun dış halkasında tutarak başlar (gerçek dokunuşla); görev oku etkin hedefin yönünü
## gösterir, inşa noktasındaki işaret ve dalga oklarıyla çakışmaz; depo dolunca bir kez bildirim çıkar.

const MAP := "res://scenes/world/test_map.tscn"
const Q1 := &"bolum1_ilk_siginak"

var failures := 0
var map: Node
var player: Player
var hud: Hud
var qm: QuestManager

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (görev oku): ", msg)

## Görev satırı beklemeden değişsin (`Hud.quest_settle_sec`); bekleme `_test_settle`'da denenir.
func _quick_line(on: bool) -> void:
	hud.quest_settle_sec = 0.0 if on else 0.5
	hud.quest_min_sec = 0.0 if on else 1.0

func _frames(n := 2) -> void:
	for i in n:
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

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _build(nm: String) -> void:
	ResourceManager.add(Const.RES_WOOD, 30)
	ResourceManager.add(Const.RES_METAL, 10)
	var s := _site(nm)
	if s.state == BuildSite.State.EMPTY:
		s.interact(player)
	s.job.add_work(s.job.work_required)
	map.refresh_reveals()
	await _frames()

func _mark(nm: String) -> bool:
	var v := _site(nm).get_node("SiteVisual") as BuildSiteVisual
	v.refresh_goal()
	return v.is_goal_mark_visible()

## Oyuncuyu x'e koyar, okun yanını döner.
func _side_at(x: float) -> int:
	player.global_position.x = x
	player.camera.reset_smoothing()
	await _frames(3)
	hud.quest_arrow.refresh()
	return hud.quest_arrow.side()

func _touch(p: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.position = get_tree().root.get_final_transform() * p
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _drag(p: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 3
	ev.position = get_tree().root.get_final_transform() * p
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	_reset()
	map = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	hud = map.get_node("UI/Hud") as Hud
	_quick_line(true)
	qm = QuestManager.find(get_tree())
	for i in 30:
		if qm.has_begun():
			break
		await _frames(1)
	var box := map.get_node("UI/DialogueBox") as DialogueBox
	for i in 100:
		if not box.is_showing():
			break
		box.advance()
		await _frames(1)
	await _test_run_hold()
	await _test_first_chapter()
	await _test_four_soldiers()
	await _test_later_targets()
	_test_prompt_over_progress()
	_test_progress_place()
	_test_freed_target()
	_test_store_notice()
	map.free()
	_reset()
	await _frames()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	return failures

## Seçili nesne silinirse (işe alınan kişi, toplanan ödül) seçim boşalır.
func _test_freed_target() -> void:
	var it := Interactable.new()
	map.add_child(it)
	player.current_target = it
	it.free()
	player._refresh_target()
	check(typeof(player.current_target) == TYPE_NIL or is_instance_valid(player.current_target), "silinen hedef seçili kalmaz")

func _test_run_hold() -> void:
	var joy := (map.get_node("UI/TouchControls") as TouchControls).joystick
	joy.set_process(false)  # süreyi test ilerletir
	var hold: float = VirtualJoystick.CONFIG.run_hold_sec
	var c := joy.get_global_rect().get_center()
	var at := func(ratio: float) -> void: _drag(c + Vector2(ratio * joy.radius, 0))
	_touch(c, true)
	at.call(1.0)
	joy.tick_run(3.0)
	check(is_equal_approx(joy.value, 1.0) and not player.wants_run(), "çubuğu sonuna itmek yürütür")
	at.call(joy.run_ring + 0.05)
	joy.tick_run(hold * 0.6)
	check(is_equal_approx(joy.value, 1.0) and not player.wants_run(), "halkaya kısa değmek koşturmaz")
	at.call(1.0)
	joy.tick_run(0.01)
	at.call(joy.run_ring + 0.05)
	joy.tick_run(hold * 0.6)
	check(not player.wants_run(), "halkadan çıkınca süre baştan başlar")
	joy.tick_run(hold * 0.5)
	check(player.wants_run(), "halkada tutunca koşar")
	player.step_movement(joy.value, player.wants_run(), 0.1)
	check(is_equal_approx(player.velocity.x, player.speed * player.run_multiplier), "koşu hızı")
	at.call(1.05)
	joy.tick_run(0.1)
	check(player.wants_run(), "koşarken parmak halkanın içine biraz kayabilir")
	at.call(-joy.run_ring - 0.05)
	check(not player.wants_run() and is_equal_approx(joy.value, -1.0), "yön değişince koşu yeniden tutma ister")
	joy.tick_run(hold)
	check(player.wants_run(), "sola da koşulur")
	at.call(-0.9)
	joy.tick_run(0.01)
	check(not player.wants_run(), "çubuk geri çekilince yürür")
	at.call(-joy.run_ring - 0.05)
	joy.tick_run(hold)
	_touch(c, false)
	check(not player.wants_run() and joy.value == 0.0, "parmak kalkınca koşu biter")
	joy.set_process(true)
	player.velocity = Vector2.ZERO
	await _frames()

func _test_first_chapter() -> void:
	var arrows := hud.wave_arrows
	var hq_x := _site("Headquarters").global_position.x
	check(is_equal_approx(qm.target_x(Q1, 0.0), hq_x), "ilk hedef Karargâh")
	check(await _side_at(0.0) == 0 and _mark("Headquarters"), "hedef ekrandayken ok yok, işaret var")
	check(await _side_at(-700.0) == 1, "soldayken ok sağı gösterir")
	check(await _side_at(900.0) == -1, "sağdayken ok solu gösterir")
	for s in [-1, 1]:
		var r := hud.quest_arrow.arrow_rect(s)
		check(not r.grow(2.0).intersects(arrows.arrow_rect(0 if s < 0 else 1).grow(10.0)), "görev oku dalga okuna binmez")
		var touch := map.get_node("UI/TouchControls") as TouchControls
		check(not r.grow(2.0).intersects(touch.joystick.get_global_rect()) and not r.grow(2.0).intersects(touch.order_button.get_global_rect()),
				"görev oku kontrollere binmez")
		check(Rect2(Vector2.ZERO, hud.quest_arrow.size).encloses(r.grow(2.0)), "görev oku ekranda")
	# Yapımı süren hedefe ok gitmez.
	var hq := _site("Headquarters")
	player.global_position.x = 900.0
	hq.interact(player)
	check(hq.state == BuildSite.State.BUILDING and await _side_at(900.0) == 0, "ödenmiş inşaat için ok yok")
	await _build("Headquarters")
	# İki duvar: en yakını; biri ödenince ötekine.
	check(await _side_at(-100.0) == -1 and await _side_at(150.0) == 1, "iki duvardan yakın olanı gösterir")
	ResourceManager.add(Const.RES_WOOD, 50)
	_site("WallNearRight").interact(player)
	check(await _side_at(150.0) == -1, "sağ duvar ödenince ok sola döner")
	await _build("WallNearRight")
	await _build("WallNearLeft")
	var night_goal := qm.current_objective(Q1)
	await _test_night_prep(night_goal)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	hud.refresh_quest()
	check(is_nan(qm.target_x(Q1, 0.0)), "gece hedefinin yeri yok")
	check(hud.quest_text().contains(tr(night_goal.description)), "gece görev satırı savunmayı söyler")
	DayNightManager.phase = DayNightManager.Phase.DAY
	for u: Unit in _um().get_units(Const.ROLE_SOLDIER):  # hazırlıkta silahlanan: sıradaki hedef yine asker ister
		u.set_role(Const.ROLE_WORKER)
	EventBus.day_started.emit(2)
	await _frames()
	var stand := hq.building.global_position.x
	check(absf(qm.target_x(Q1, 0.0) - stand) < 150.0, "ilk asker: silah askısı")
	check(await _side_at(-700.0) == 1, "askıya ok")
	# Gece ok söner; akşam aynı yanda dalga uyarısı varsa ona yer verir (KARARLAR 118).
	DayNightManager.phase_time = DayNightManager.day_length - 5.0
	arrows.refresh()
	check(await _side_at(-700.0) == (0 if arrows.sides().has(1) else 1) and arrows.sides().has(1), "akşam aynı yanda tek ok durur: %s" % [arrows.sides()])
	hud.quest_arrow.wave_arrows = null
	check(await _side_at(-700.0) == 1, "uyarı olmasa görev oku o yanda dururdu")
	hud.quest_arrow.wave_arrows = arrows
	var was_running: bool = DayNightManager.running
	DayNightManager.running = false
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(await _side_at(-700.0) == 0, "gece görev oku söner")
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 10.0
	DayNightManager.running = was_running

func _um() -> UnitManager:
	return map.get_node("Systems/UnitManager") as UnitManager

func _stock(type: StringName, n: int) -> void:
	ResourceManager.spend({type: ResourceManager.get_amount(type)})
	ResourceManager.add(type, n)
	await _frames()

## İlk gece hedefinin gündüzü: ok ve metin yapılan işe ve kaynağa göre değişir.
func _test_night_prep(goal: QuestObjective) -> void:
	var camps: Array[SurvivorCamp] = []
	for nm in ["KampBati", "KampDogu"]:
		camps.append(map.get_node("Regions/Baslangic/Camps/" + nm) as SurvivorCamp)
	var stand := _site("Headquarters").building.get_node("WeaponStand") as RoleStand
	var stand_x := stand.global_position.x
	var says := func(text: String) -> bool: return hud.quest_text() == tr("Görev: %s") % tr(text)
	await _stock(Const.RES_FOOD, 10)
	await _stock(Const.RES_METAL, 4)
	await _stock(Const.RES_AMMO, 80)
	check(goal.day_description != "" and says.call(goal.day_description), "gündüz görev satırı hazırlığı söyler: %s" % hud.quest_text())
	var x := qm.target_x(Q1, 0.0)
	check(camps.any(func(c: SurvivorCamp) -> bool: return absf(c.global_position.x - x) <= c.spread), "ok önce kamptakini gösterir (%.0f)" % x)
	check(await _side_at(stand_x) == int(signf(x - stand_x)), "kampa ok")
	# Yiyecek yetmiyor: kampa gönderilmez. İkisi de yetmiyorsa eksik yazılır, ok söner.
	await _stock(Const.RES_FOOD, 1)
	check(says.call(NightPrep.TEXT_ARM) and is_equal_approx(qm.target_x(Q1, 0.0), stand_x), "yiyecek yokken askı: %s" % hud.quest_text())
	await _stock(Const.RES_METAL, 1)
	check(hud.quest_text().contains(tr(NightPrep.TEXT_RECRUIT_SHORT) % "1 yiyecek") and is_nan(qm.target_x(Q1, 0.0)), "ikisi de yetmezken eksik yazılır: %s" % hud.quest_text())
	check(await _side_at(700.0) == 0, "yapılamayan işe ok yok")
	await _stock(Const.RES_FOOD, 10)
	check(says.call(NightPrep.TEXT_RECRUIT) and is_equal_approx(qm.target_x(Q1, 0.0), x), "metal yokken kamp: %s" % hud.quest_text())
	# Kamptan biri alınınca o parça düşer.
	var before := _um().get_units().size()
	var who: Survivor = null
	for s in Survivor.all(get_tree()):
		if is_equal_approx(s.global_position.x, x):
			who = s
	who.interact(player)
	await _frames()
	check(_um().get_units().size() == before + 1, "kamptan biri alındı")
	check(hud.quest_text().contains(tr(NightPrep.TEXT_ARM_SHORT) % "1 metal") and is_nan(qm.target_x(Q1, 0.0)), "alınınca kalan işin eksiği yazılır: %s" % hud.quest_text())
	await _stock(Const.RES_METAL, 4)
	check(says.call(NightPrep.TEXT_ARM) and is_equal_approx(qm.target_x(Q1, 0.0), stand_x), "işe alınınca askı: %s" % hud.quest_text())
	check(await _side_at(-700.0) == 1, "askıya ok")
	# Askıya biri yürürken iş bitmiş sayılır; sırada duvarlar vardır, onlara da kaynak yoksa yalnız beklenir.
	stand.interact(player)
	await _stock(Const.RES_WOOD, 40)
	await _stock(Const.RES_METAL, 10)
	check(says.call(NightPrep.TEXT_WALLS) and is_equal_approx(qm.target_x(Q1, 300.0), _site("WallNearRight").global_position.x), "başka iş kalmayınca duvar: %s" % hud.quest_text())
	await _stock(Const.RES_WOOD, 0)
	check(says.call(NightPrep.TEXT_WAIT_DAY) and is_nan(qm.target_x(Q1, 0.0)), "ikisi de bitince gündüz yerleşimde kal: %s" % hud.quest_text())
	check(await _side_at(-700.0) == 0, "iki iş de bitince ok söner")
	# Yükseltmeye kaynak yokken kazığın saati gelince yine duvar gösterilir.
	var clock := DayNightManager.phase_time
	DayNightManager.phase_time = Wall.CONFIG.first_day_row_from_sec[0]
	hud._process(Hud.POLL_SEC)
	check(says.call(NightPrep.TEXT_WALLS) and is_equal_approx(qm.target_x(Q1, 300.0), _site("WallNearRight").global_position.x), "kazık saati gelince duvar: %s" % hud.quest_text())
	DayNightManager.phase_time = clock
	# Asker önce yapılırsa yalnız işe alma kalır; kampta kimse yoksa o da istenmez.
	var rescued := _um().rescued_ids.duplicate()
	_um().rescued_ids.clear()
	hud.refresh_quest()
	check(says.call(NightPrep.TEXT_RECRUIT), "asker varken yalnız işe alma: %s" % hud.quest_text())
	var hidden: Array[Survivor] = []
	for c in camps:
		for s in c.waiting():
			s.set_sheltered(true)
			hidden.append(s)
	hud.refresh_quest()
	check(says.call(NightPrep.TEXT_WAIT_DAY) and is_nan(qm.target_x(Q1, 0.0)), "kampta kimse yokken komşu bölgenin kampına gönderilmez: %s" % hud.quest_text())
	for s in hidden:
		s.set_sheltered(false)
	_um().rescued_ids.assign(rescued)
	for u: Unit in _um().get_units():
		if u.has_pending_role():
			u.global_position.x = stand_x
	for i in 4:
		await get_tree().physics_frame

## Büyük dalganın gününde yerleşimdeki lider uzağa yollanmaz; sabah hedef geri gelir. İlk büyük gün (5.) ve
## Denek 0 yüzünden sıradan gelecek gece bunun dışındadır.
func _test_horde_day(line: Callable, goal: String, kemal: float) -> void:
	var hq_x := _site("Headquarters").global_position.x
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	DayNightManager.day = 5
	check(wm.is_big_tonight() and line.call(1.0, hq_x).contains(goal), "ilk büyük günde hedef durur: %s" % hud.quest_text())
	DayNightManager.day = 9
	check(line.call(1.0, hq_x).contains(goal), "9. gün hedef durur: %s" % hud.quest_text())
	DayNightManager.day = 10
	check(line.call(1.0, hq_x) == "Görev: Geceye hazırlan: duvarları güçlendir" and DayTrip.is_home(get_tree(), qm.target_x(&"bolum5_askeri_bolge", hq_x)), "10. gün hazırlık: %s" % hud.quest_text())
	check(line.call(60.0, hq_x + 300.0) == "Görev: Geceye hazırlan: duvarları güçlendir", "gün boyu değişmez: %s" % hud.quest_text())
	# Büyük günün sabahını yolda karşılayan (gecelemiş) lider de eve çağrılır.
	qm._trip = DayTrip.new()
	check(line.call(2.0, kemal - 1500.0) == "Görev: Gece olmadan yerleşime dön", "büyük günde yoldaki lider eve çağrılır: %s" % hud.quest_text())
	check(line.call(90.0, kemal - 50.0).contains(goal), "yine de giden, hedefin dibinde geri çağrılmaz")
	DayNightManager.day = 11
	check(line.call(1.0, hq_x).contains(goal), "ertesi sabah hedef: %s" % hud.quest_text())
	wm.last_denek0_day = 14
	DayNightManager.day = 15
	check(not wm.is_big_tonight() and line.call(1.0, hq_x).contains(goal), "sıradan gelecek gecede hedef durur: %s" % hud.quest_text())
	wm.last_denek0_day = 0

## Yaralı lider uzağa yollanmaz: satır ve ok can dolana kadar Karargâh'ı gösterir, sonra hedef döner.
func _test_healing(line: Callable, goal: String, kemal: float) -> void:
	const Q5 := &"bolum5_askeri_bolge"
	const HEAL := "Görev: Yaralısın: önce Karargâh'ın yanında iyileş"
	const NEAR := "Görev: Yaralısın: yakındaki ilk yardımda iyileş"
	var hq_x := _site("Headquarters").global_position.x
	var cfg := DayTrip.CONFIG
	var hp := player.health
	var set_hp := func(ratio: float) -> void: hp.health = hp.max_health * ratio
	DayNightManager.day = 21
	set_hp.call(cfg.trip_health_ratio + 0.01)
	check(line.call(1.0, hq_x + 300.0).contains(goal), "sıyrıkta hedef durur: %s" % hud.quest_text())
	set_hp.call(cfg.trip_health_ratio - 0.01)
	check(line.call(2.0, hq_x + 300.0) == HEAL and is_equal_approx(qm.target_x(Q5, hq_x + 300.0), hq_x) and qm.main_targets().is_empty(), "yaralıyken Karargâh: %s" % hud.quest_text())
	EventBus.interaction_target_changed.emit(null)
	check(qm.main_build_sites() == [_site("Headquarters")] and _mark("Headquarters"), "can yalnız dibinde dolar: Karargâh'ın üstünde işaret")
	set_hp.call(0.95)
	check(line.call(4.0, hq_x) == HEAL and line.call(5.0, hq_x + 1500.0) == HEAL, "can dolana kadar değişmez: %s" % hud.quest_text())
	set_hp.call(1.0)
	check(line.call(8.0, hq_x).contains(goal) and is_equal_approx(qm.target_x(Q5, hq_x), kemal), "iyileşince hedef döner: %s" % hud.quest_text())
	# Gerçek iyileşme: Karargâh'ın yanında duran liderin satırı kendiliğinden hedefe döner.
	set_hp.call(0.5)
	check(line.call(9.0, hq_x) == HEAL, "yarı canla: %s" % hud.quest_text())
	var steps := 0
	while hud.quest_text() == HEAL and steps < 200:
		player.gun.tick(0.1, true, 0.0)
		hud._process(Hud.POLL_SEC)
		steps += 1
	check(hud.quest_text().contains(goal) and steps * 0.1 < 12.0, "iyileşme %.1f sn, sonra hedef: %s" % [steps * 0.1, hud.quest_text()])
	# Gece düşen lider sabah kalkmadan da yaralıdır: hedef bir an görünüp gitmez.
	player.is_dead = true
	check(line.call(20.0, hq_x + 900.0) == HEAL, "düşmüş lidere hedef gösterilmez: %s" % hud.quest_text())
	player.is_dead = false
	set_hp.call(0.5)
	check(line.call(21.0, hq_x) == HEAL, "kalkınca da iyileşme: %s" % hud.quest_text())
	set_hp.call(1.0)
	check(line.call(22.0, hq_x).contains(goal), "dolunca hedef: %s" % hud.quest_text())
	# Yolda: hedef yerleşimden uzakken çok yaralanan döner, hedefe daha yakın olan ya da az yaralı olan devam eder.
	DayNightManager.day = 22
	line.call(1.0, hq_x)
	var road := hq_x + (kemal - hq_x) * 0.4
	set_hp.call(0.5)
	check(line.call(20.0, road).contains(goal), "yolda yarı can geri çağırmaz: %s" % hud.quest_text())
	set_hp.call(0.3)
	check(line.call(29.0, kemal - cfg.trip_heal_near_px + 5.0).contains(goal), "hedefin dibindeki ağır yaralı onu bitirir: %s" % hud.quest_text())
	check(line.call(30.0, hq_x + (kemal - hq_x) * 0.6) == NEAR, "ağır yaralı, hedef yakın olsa da önce ilk yardıma: %s" % hud.quest_text())
	check(line.call(31.0, road) == NEAR, "yolun başında ağır yaralı iyileşmeye: %s" % hud.quest_text())
	# Hedefi bitirince sonraki hedefte yeniden sorulur.
	line.call(32.0, kemal - 50.0)
	qm._active.assign([{"id": Q5, "objective": 2, "progress": 0}])
	var next_x := qm._trip_x(Q5)
	hud.refresh_quest()
	check(absf(next_x - kemal + 50.0) > cfg.trip_heal_near_px and line.call(33.0, kemal - 50.0) == NEAR, "sonraki hedefe (%.0f, Kemal %.0f) ağır yaralı yollanmaz: %s" % [next_x, kemal, hud.quest_text()])
	qm._active.assign([{"id": Q5, "objective": 1, "progress": 0}])
	line.call(34.0, road)
	# İyileştiğinde geç kaldıysa hedef sabaha kalır; kilitlenmez.
	set_hp.call(cfg.prep_health_ratio + 0.05)
	check(line.call(DayNightManager.day_length - 60.0, hq_x).contains("Geceye"), "geç kalınca hazırlık: %s" % hud.quest_text())
	set_hp.call(1.0)
	check(line.call(DayNightManager.day_length - 50.0, hq_x).contains("Geceye"), "iyileşse de o gün kalır: %s" % hud.quest_text())
	# Hazırlıkta: yarının altındaki can önce dolar, ilk dokuz gün istenmez; dışarıdayken yerleşime dönmesi söylenir.
	set_hp.call(cfg.prep_health_ratio + 0.05)
	check(line.call(DayNightManager.day_length - 49.0, hq_x).contains("Geceye"), "hazırlıkta yarım can yeter: %s" % hud.quest_text())
	set_hp.call(cfg.prep_health_ratio - 0.05)
	check(line.call(DayNightManager.day_length - 48.0, hq_x + 1500.0) == "Görev: Gece olmadan yerleşime dön", "dışarıda: %s" % hud.quest_text())
	check(line.call(DayNightManager.day_length - 47.0, hq_x + 400.0) == HEAL and is_equal_approx(qm.target_x(Q5, hq_x + 400.0), hq_x) and qm.main_targets().is_empty(), "hazırlıktan önce iyileşme: %s" % hud.quest_text())
	set_hp.call(0.8)
	check(line.call(DayNightManager.day_length - 46.0, hq_x) == HEAL, "hazırlıkta da can dolana kadar: %s" % hud.quest_text())
	set_hp.call(1.0)
	check(line.call(DayNightManager.day_length - 45.0, hq_x).contains("Geceye"), "dolunca hazırlık: %s" % hud.quest_text())
	set_hp.call(0.2)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(line.call(1.0, hq_x) == "Görev: Geceyi duvarın arkasında bekle", "gece iyileşme satırı yok: %s" % hud.quest_text())
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day = cfg.prep_health_from_day - 1
	check(line.call(DayNightManager.day_length - 40.0, hq_x).contains("Geceye"), "9. gün hazırlık değişmez: %s" % hud.quest_text())
	set_hp.call(1.0)
	DayNightManager.day = 23
	check(line.call(1.0, hq_x).contains(goal), "sabah hedef geri gelir: %s" % hud.quest_text())
	# Yerleşimdeki hedefte can sorulmaz.
	set_hp.call(0.3)
	qm._active.assign([{"id": &"bolum6_ipuclari", "objective": 3, "progress": 0}])
	hud.refresh_quest()
	check(hud.quest_text() == "Görev: Yerleşime dön", "yerleşimdeki hedefte can sorulmaz: %s" % hud.quest_text())
	qm._active.assign([{"id": Q5, "objective": 1, "progress": 0}])
	set_hp.call(1.0)

## Yolda ağır yaralanan lider en yakın iyileşme yerine yollanır; eve dönen, yolunun gerisine çevrilmez.
func _test_way_healing(line: Callable) -> void:
	const Q5 := &"bolum5_askeri_bolge"
	var hq_x := _site("Headquarters").global_position.x
	var posts := get_tree().get_nodes_in_group(StoryPoint.GROUP_HEAL).filter(func(n: Node) -> bool: return (n as StoryPoint).heals_slowly)
	check(posts.size() == 7, "her dış bölgede ilk yardım (%d)" % posts.size())
	var x := RegionManager.get_region(&"kasaba").global_position.x + 2870.0
	check(is_equal_approx(QuestTarget.heal_x(get_tree(), x + 100.0), x) and is_equal_approx(QuestTarget.heal_x(get_tree(), hq_x + 300.0), hq_x), "yolda en yakın yer")
	check(is_equal_approx(QuestTarget.heal_x(get_tree(), x - 200.0, true), hq_x), "eve dönen geri çevrilmez")
	DayNightManager.day = 26
	player.health.set_health(player.health.max_health * 0.3)
	EventBus.player_died.emit()
	check(line.call(30.0, x + 300.0) == "Görev: Yaralısın: yakındaki ilk yardımda iyileş", "yaralı ilk yardıma: %s" % hud.quest_text())
	check(is_equal_approx(qm.target_x(Q5, x + 300.0), x) and qm.main_build_sites().is_empty(), "ok ilk yardımı gösterir")
	player.health.set_health(player.health.max_health * 0.8)
	check(line.call(31.0, x).contains("ilk yardımda"), "can dolana kadar sürer: %s" % hud.quest_text())
	# Hedef yerleşimdeyken de ("Yerleşime dön") yoldaki ağır yaralı önce iyileşir; hafif yaralı yürür.
	var trip := qm._active.duplicate(true)
	qm._active.assign([{"id": &"bolum6_ipuclari", "objective": 3, "progress": 0}])
	player.health.set_health(player.health.max_health * 0.3)
	check(line.call(31.5, x + 300.0) == "Görev: Yaralısın: yakındaki ilk yardımda iyileş", "eve dönen ağır yaralı ilk yardıma: %s" % hud.quest_text())
	player.health.set_health(player.health.max_health * 0.8)
	check(line.call(31.5, x + 300.0) == "Görev: Yaralısın: yakındaki ilk yardımda iyileş", "başlayan iyileşme can dolana kadar sürer: %s" % hud.quest_text())
	player.health.set_health(player.health.max_health)
	check(line.call(31.6, x + 300.0) == "Görev: Yerleşime dön", "sağlam lider eve yürür: %s" % hud.quest_text())
	player.health.set_health(player.health.max_health * 0.5)
	check(line.call(31.7, x + 300.0) == "Görev: Yerleşime dön", "hafif yaralı lider eve yürür: %s" % hud.quest_text())
	player.health.set_health(player.health.max_health * 0.3)
	check(is_equal_approx(qm.target_x(&"bolum6_ipuclari", x + 300.0), x), "ağır yaralının oku ilk yardımı gösterir")
	qm._active.assign(trip)
	player.health.set_health(player.health.max_health)
	check(not line.call(32.0, x).contains("Yaralısın"), "dolunca biter: %s" % hud.quest_text())

## Yönlendirme metni bir an değişip geri dönerse satır kıpırdamaz; yazılan metin en az bir saniye durur.
func _test_settle(line: Callable, goal: String) -> void:
	var hq_x := _site("Headquarters").global_position.x
	var hp := player.health
	DayNightManager.day = 24
	check(line.call(1.0, hq_x).contains(goal), "başta hedef: %s" % hud.quest_text())
	_quick_line(false)
	var step := func(n: int) -> void:
		for i in n:
			hud._process(Hud.POLL_SEC)
	step.call(5)
	hp.health = hp.max_health * 0.5
	step.call(2)
	check(hud.quest_text().contains(goal), "yarım saniye dolmadan değişmez: %s" % hud.quest_text())
	hp.health = hp.max_health
	step.call(4)
	check(hud.quest_text().contains(goal), "bir anlık değişim yazılmaz: %s" % hud.quest_text())
	hp.health = hp.max_health * 0.5
	step.call(4)
	check(hud.quest_text().contains("Yaralısın"), "kalıcı değişim yazılır: %s" % hud.quest_text())
	hp.health = hp.max_health
	step.call(2)
	check(hud.quest_text().contains("Yaralısın"), "yazılan metin bir saniyeden önce değişmez: %s" % hud.quest_text())
	step.call(2)
	check(hud.quest_text().contains(goal), "sonra değişir: %s" % hud.quest_text())
	# Hedefin kendisi değişince beklenmez.
	qm._active.assign([{"id": &"bolum6_ipuclari", "objective": 3, "progress": 0}])
	EventBus.quest_progressed.emit(&"bolum6_ipuclari", 0, 1)
	check(hud.quest_text() == "Görev: Yerleşime dön", "yeni hedef hemen yazılır: %s" % hud.quest_text())
	_quick_line(true)
	qm._active.assign([{"id": &"bolum5_askeri_bolge", "objective": 1, "progress": 0}])

## Sonraki bölümlerin hedefleri: bölge, kişi, zincirde gizli bina, engel, belge, hikâye noktası; yan görev.
func _test_later_targets() -> void:
	var at := func(type: StringName, target: String, from := 0.0, amount := 1) -> float:
		return QuestTarget.x_for(get_tree(), QuestObjective.make(type, target, amount), from)
	check(at.call(QuestObjective.REACH_REGION, "kasaba") > 1000.0 and is_nan(at.call(QuestObjective.REACH_REGION, "kasaba", 1500.0)), "bölgeye git: içindeyken ok yok")
	var r2: float = at.call(QuestObjective.RESCUE, "SurvivorR2")
	check(r2 > 1000.0 and r2 < 2000.0, "kurtarılacak kişinin yeri (%.0f)" % r2)
	# Depo: Odun Atölyesi kurulmadan açılmaz; ok zincirdeki sıradaki noktayı gösterir.
	check(is_equal_approx(at.call(QuestObjective.BUILD, "storage"), _site("WoodWorkshop").global_position.x), "gizli Depo: önce Odun Atölyesi")
	await _build("WoodWorkshop")
	check(is_equal_approx(at.call(QuestObjective.BUILD, "storage"), _site("Storage").global_position.x), "ilk binadan sonra Depo'nun kendisi (Çiftlik beklenmez)")
	# Yakın duvarın ötesindeki nokta dış duvarı bekler, sonra zincirdeki sırasını.
	check(is_equal_approx(at.call(QuestObjective.BUILD, "medicine_depot"), _site("WallLeft").global_position.x), "dış duvar yokken ok duvar noktasını gösterir")
	await _build("WallLeft")
	await _build("Farm")
	check(is_equal_approx(at.call(QuestObjective.BUILD, "medicine_depot"), _site("MetalWorkshop").global_position.x), "dış duvardan sonra zincirdeki sıra (kilitli masa değil)")
	await _build("MetalWorkshop")
	check(is_equal_approx(at.call(QuestObjective.BUILD, "medicine_depot"), _site("MedicineDepot").global_position.x), "yer açılınca noktanın kendisi")
	check(at.call(QuestObjective.UPGRADE, "wall") < 0.0 and at.call(QuestObjective.UPGRADE, "wall", 300.0) > 0.0, "geliştirilecek yakın duvar")
	for t in [[QuestObjective.UNLOCK_REGION, "orman", -1.0], [QuestObjective.UNLOCK_REGION, "askeri", 1.0],
			[QuestObjective.FIND_DOCUMENT, "atlas_logosu", 1.0], [QuestObjective.FIND_DOCUMENT, "laboratuvar_kayitlari", -1.0],
			[QuestObjective.FLAG, "selim_tanisildi", 1.0], [QuestObjective.FLAG, "jenerator_calisti", -1.0], [QuestObjective.RESCUE, "kemal", 1.0]]:
		var x: float = at.call(t[0], t[1])
		check(not is_nan(x) and signf(x) == t[2], "%s %s yönü doğru (%.0f)" % [t[0], t[1], x])
	await _test_paid_obstacle()
	# Askersiz haritada silahlandırma araya girmesin (`test_kayip` dener).
	var guards: Array[Unit] = []
	for i in DayTrip.CONFIG.prep_min_soldiers:
		guards.append(_um().spawn_unit(Const.ROLE_SOLDIER, Vector2(20.0 * i, 0), 1.0))
	await _test_day_trip()
	await _test_goods()
	_test_document_pick()
	for u in guards:
		u.remove_silently()
	check(is_nan(at.call(QuestObjective.KILL, "")) and is_nan(at.call(QuestObjective.COLLECT, "food")), "yeri olmayan hedefte ok yok")

## KARARLAR 117: görevin istediği belge, yanındaki kişi daha yakınken de etkileşim alanının tamamında seçilir; istenmeyen
## belge öncelik almaz. Atlas belgesi Kasaba kampının dibinde değildir.
func _test_document_pick() -> void:
	const Q4 := &"bolum4_kasabanin_sirlari"
	var active: Array = qm._active.duplicate(true)
	var day := DayNightManager.day
	var clock := DayNightManager.phase_time
	var x := player.global_position.x
	var doc: DocumentPickup = null
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if n is DocumentPickup and (n as Node).name == "Doc_atlas_logosu":
			doc = n
	check(doc != null, "sınama kurulumu: Atlas belgesi haritada")
	if doc == null:
		return
	var camp_x := INF
	for n in get_tree().get_nodes_in_group(SurvivorCamp.GROUP):
		if n is SurvivorCamp and absf((n as Node2D).global_position.x - doc.global_position.x) < absf(camp_x - doc.global_position.x):
			camp_x = (n as Node2D).global_position.x
	check(camp_x < INF and absf(camp_x - doc.global_position.x) >= 45.0, "Atlas belgesi kamptan uzak (%.0f px)" % absf(camp_x - doc.global_position.x))
	var person := (load("res://scenes/units/survivor.tscn") as PackedScene).instantiate() as Survivor
	map.add_child(person)
	person.global_position = doc.global_position + Vector2(24, 0)
	player.global_position.x = doc.global_position.x + 20.0
	DayNightManager.day = 31
	DayNightManager.phase_time = 5.0
	check(doc.can_interact(player) and person.can_interact(player), "sınama kurulumu: belge ve kişi etkileşim alanında")
	qm._active.assign([{"id": Q4, "objective": 0, "progress": 0}])
	qm._trip._calls.clear()
	check(qm.main_targets().has(doc), "satır belgeyi istiyor: %s" % qm.guide(Q4).description)
	check(player.pick_target([person, doc]) == doc, "istenen belge, daha yakındaki kişiden önce seçilir")
	qm._active.assign(active)
	check(player.pick_target([person, doc]) == person, "istenmeyen belge öncelik almaz")
	person.free()
	DayNightManager.day = day
	DayNightManager.phase_time = clock
	player.global_position.x = x
	qm._trip._calls.clear()

## Yerleşimden götürülecek malzeme (Selim'in ikmali) eksikken satır lideri kampa yollamaz, orada da bekletmez.
func _test_goods() -> void:
	const Q7 := &"bolum7_yardim"
	var active: Array = qm._active.duplicate(true)
	var day := DayNightManager.day
	var clock := DayNightManager.phase_time
	var x := player.global_position.x
	var hq_x := _site("Headquarters").global_position.x
	var o := qm.get_quest(Q7).objectives[0]
	StoryState.set_flag(&"karar1_yardim")
	qm._active.assign([{"id": Q7, "objective": 0, "progress": 0}])
	DayNightManager.day = 31  # büyük dalganın günü değil
	DayNightManager.phase_time = 5.0
	player.global_position.x = hq_x
	var camp := QuestTarget.x_for(get_tree(), o, hq_x)
	await _stock(Const.RES_FOOD, 40)
	await _stock(Const.RES_MEDICINE, 20)
	check(not qm.is_deferred(Q7) and qm.guide(Q7).description.begins_with(o.description) and is_equal_approx(qm.target_x(Q7, hq_x), camp), "malzeme tamken hedef kamp: %s" % qm.guide(Q7).description)
	check(QuestTarget.reserve(get_tree(), o) == {&"food": 15, &"medicine": 6}, "götürülecek malzeme hazırlıkta harcanmaz")
	for r: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_AMMO]:
		await _stock(r, 0)
	await _stock(Const.RES_FOOD, 15)
	await _stock(Const.RES_MEDICINE, 2)
	check(QuestTarget.missing_goods(get_tree(), o) == {&"medicine": 4}, "eksik malzeme")
	# İlacı köylüler toplamaz: satır ve ok en yakın dolu yeri gösterir; tükenince sonrakini.
	var hospital_was := RegionManager.is_unlocked(&"hastane")
	var found: Array[Interactable] = []
	for i in 40:
		var s := QuestTarget.goods_source(get_tree(), o, hq_x)
		if s == null:
			break
		var place := RegionManager.region_at(s.global_position.x)
		if not (place.is_unlocked and qm.guide(Q7).description == "4 ilaç eksik: %s bölgesinde ara" % place.display_name \
				and not qm.is_deferred(Q7) and is_equal_approx(qm.target_x(Q7, hq_x), s.global_position.x) and qm.main_targets() == [s]):
			check(false, "ilacın yeri: %s, %s" % [s.name, qm.guide(Q7).description])
		found.append(s)
		if s is SupplyCache:
			(s as SupplyCache).opened = true
		else:
			(s as ResourcePickup).remaining = 0
	check(found.size() >= 5 and absf(found[0].global_position.x) < 3500.0, "ilaç yakındaki açık bölgede aranır (%d yer)" % found.size())
	check(hospital_was or found.all(func(n: Interactable) -> bool: return RegionManager.region_at(n.global_position.x).id != &"hastane"), "kapalı bölge gösterilmez")
	check(qm.is_deferred(Q7) and qm.guide(Q7).description == "4 ilaç eksik: İlaç Üretimi'ni araştır, Hastane kur" and qm.main_targets().is_empty(), "dışarıda kalmayınca üretmek: %s" % qm.guide(Q7).description)
	var hospital := (load("res://scenes/buildings/hospital.tscn") as PackedScene).instantiate() as Hospital
	hospital.setup(load("res://data/buildings/hospital.tres"), null, 1)
	hospital.medicine_research = &""
	map.add_child(hospital)
	check(qm.guide(Q7).description == "Hastane ilaç hazırlıyor: 4 ilaç eksik", "üretilirken: %s" % qm.guide(Q7).description)
	hospital.free()
	for n in found:
		if n is SupplyCache:
			(n as SupplyCache).opened = false
		else:
			(n as ResourcePickup).remaining = (n as ResourcePickup).uses
	# Çantasında yetecek ilaç olan lider eve çağrılır; ilaç aramaya da geç kalınmaz, yaralı çıkılmaz.
	player.global_position.x = found[0].global_position.x
	player.bag.add(Const.RES_MEDICINE, 4)
	check(qm.is_deferred(Q7) and qm.guide(Q7).description == "Gece olmadan yerleşime dön", "çantadaki yetince eve: %s" % qm.guide(Q7).description)
	player.bag.clear()
	player.global_position.x = hq_x
	player.health.set_health(player.health.max_health * 0.5)
	check(qm.is_healing(Q7), "yaralı lider ilaç aramaya da yollanmaz")
	player.health.set_health(player.health.max_health)
	DayNightManager.phase_time = DayNightManager.day_length - 40.0
	check(qm.is_deferred(Q7), "ilaç aramaya akşam çıkılmaz")
	DayNightManager.phase_time = 5.0
	DayNightManager.day = 32
	player.global_position.x = camp
	check(qm.guide(Q7).description.contains("bölgesinde ara"), "kampta eksikle beklemez: %s" % qm.guide(Q7).description)
	# Eve dönen lider, vakit dolmuşken yolunun üstündeki ilacın dibinden geçse de oraya çevrilmez; gece de aranmaz.
	player.global_position.x = found[0].global_position.x + 60.0
	DayNightManager.phase_time = DayNightManager.day_length - 5.0
	check(qm.is_deferred(Q7) and (qm.guide(Q7).description == "Gece olmadan yerleşime dön" or qm.is_sheltering(Q7)) \
			and not is_equal_approx(qm.target_x(Q7, player.global_position.x), found[0].global_position.x), "akşam ilacın yanında da eve ya da gecelemeye: %s" % qm.guide(Q7).description)
	player.global_position.x = hq_x
	check(qm.is_deferred(Q7), "evde akşam ilaç aranmaz")
	DayNightManager.phase_time = 5.0
	DayNightManager.day = 33
	player.global_position.x = camp
	# Görevin istediği ilaç yaraya harcanmaz; fazlası harcanır.
	var doctor := (load("res://scenes/units/unit.tscn") as PackedScene).instantiate() as Unit
	map.add_child(doctor)
	check(qm.reserved_goods(Const.RES_MEDICINE) == 6 and qm.reserved_goods(Const.RES_METAL) == 0, "götürülecek ilaç ayrılır: %d" % qm.reserved_goods(Const.RES_MEDICINE))
	await _stock(Const.RES_MEDICINE, 6)
	check(not doctor._has_spare_medicine(1.0), "ayrılan ilaç yaraya harcanmaz")
	await _stock(Const.RES_MEDICINE, 7)
	check(doctor._has_spare_medicine(1.0), "fazlası harcanır")
	# Selim'le tanışmadan önceki bölümde de saklanır: teslim istendiğinde depoda olsun.
	qm._active.assign([{"id": &"bolum7_buyuk_topluluk", "objective": 0, "progress": 0}])
	check(qm.reserved_goods(Const.RES_MEDICINE) == int(QuestTarget.reserve(get_tree(), o)[Const.RES_MEDICINE]) and qm.reserved_goods(Const.RES_FOOD) == 0, "teslim ilacı önceki bölümde saklanır")
	qm._active.assign([{"id": Q7, "objective": 1, "progress": 0}])
	await _stock(Const.RES_MEDICINE, 2)
	check(doctor._has_spare_medicine(1.0), "görev istemiyorken harcanır")
	doctor.free()
	# Yeri olmayan hedef (zombi öldürmek): gündüz evde hazırlığı gösterir, uzaktaki lideri gece olmadan çağırır.
	qm._active.assign([{"id": Q7, "objective": 1, "progress": 0}])
	var kill := qm.get_quest(Q7).objectives[1].description
	check(qm.guide(Q7).description == kill and is_nan(qm.target_x(Q7, camp)), "vakit varken hedefin kendisi: %s" % qm.guide(Q7).description)
	DayNightManager.phase_time = DayNightManager.day_length - absf(camp - hq_x) / player.speed - 10.0
	check(qm.guide(Q7).description == "Gece olmadan yerleşime dön" and DayTrip.is_home(get_tree(), qm.target_x(Q7, camp)), "geç olmadan eve: %s" % qm.guide(Q7).description)
	DayNightManager.phase_time = 60.0
	check(qm.is_deferred(Q7), "eve varana kadar değişmez")
	player.global_position.x = hq_x
	await _stock(Const.RES_FOOD, 0)
	check(qm.guide(Q7).description == kill, "evde yapılacak iş yokken hedefin kendisi: %s" % qm.guide(Q7).description)
	await _stock(Const.RES_WOOD, 60)
	check(qm.guide(Q7).description.begins_with("Geceye hazırlan"), "evde hazırlık: %s" % qm.guide(Q7).description)
	player.global_position.x = camp
	player.health.set_health(player.health.max_health * 0.3)
	check(qm.is_deferred(Q7), "ağır yaralı uzakta beklemez")
	player.health.set_health(player.health.max_health)
	player.global_position.x = hq_x
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(qm.guide(Q7).description == kill, "gece evde hedefin kendisi: %s" % qm.guide(Q7).description)
	DayNightManager.phase = DayNightManager.Phase.DAY
	await _stock(Const.RES_WOOD, 0)
	await _stock(Const.RES_FOOD, 15)
	qm._active.assign([{"id": Q7, "objective": 0, "progress": 0}])
	player.global_position.x = camp
	# Teslimde kamptakiler liderin yarasını sarar.
	await _stock(Const.RES_MEDICINE, 6)
	player.health.set_health(player.health.max_health * 0.3)
	(QuestTarget.nodes_for(get_tree(), o)[0] as StoryPoint).interact(player)
	check(StoryState.has_flag(&"selim_ikmal") and is_equal_approx(player.health.health, player.health.max_health) and ResourceManager.get_amount(Const.RES_FOOD) == 0, "teslimde bedel harcanır, liderin canı dolar")
	player.global_position.x = x
	DayNightManager.day = day
	DayNightManager.phase_time = clock
	for f: StringName in [&"karar1_yardim", &"selim_ikmal"]:
		StoryState._flags.erase(f)
	qm._active.assign(active)

## Bedeli ödenen köprüde satır beklemeyi söyler, ok yerleşimi gösterir; iş iptal olursa ikisi de geri döner.
func _test_paid_obstacle() -> void:
	const Q5 := &"bolum5_askeri_bolge"
	var active: Array = qm._active.duplicate(true)
	qm._active.assign([{"id": Q5, "objective": 0, "progress": 0}])
	hud.refresh_quest()
	var bridge: RegionObstacle = qm.main_targets()[0]
	var x := bridge.global_position.x
	check(hud.quest_text() == "Görev: Köprüyü onar" and is_equal_approx(qm.target_x(Q5, 0.0), x), "ödenmeden köprü: %s" % hud.quest_text())
	for type: StringName in bridge.pay_cost(player):
		await _stock(type, int(bridge.pay_cost(player)[type]))
	bridge.interact(player)
	hud._process(Hud.POLL_SEC)
	check(bridge.state == RegionObstacle.State.CLEARING and hud.quest_text() == "Görev: " + QuestTarget.TEXT_CLEARING, "ödenince köylüler: %s" % hud.quest_text())
	await _stock(Const.RES_WOOD, 0)
	await _stock(Const.RES_METAL, 0)
	await _stock(Const.RES_FOOD, 0)
	check(qm.main_targets().is_empty() and await _side_at(x - 60.0) == -1, "ödenince ok yerleşimi gösterir")
	check(await _side_at(_site("Headquarters").global_position.x) == 0, "yapılacak iş yokken yerleşimde ok yok")
	await _stock(Const.RES_WOOD, 60)
	await _stock(Const.RES_METAL, 40)
	var wall := qm.main_build_sites()
	check(not wall.is_empty() and wall.has(qm.main_targets()[0]) and wall.any(func(s: BuildSite) -> bool: return is_equal_approx(s.global_position.x, qm.target_x(Q5, 0.0))), "beklerken ok güçlendirilecek yeri gösterir")
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Geceyi duvarın arkasında bekle", "gece köylüler sığınakta: %s" % hud.quest_text())
	player.global_position.x = x - 60.0
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text().contains("ilk yardım noktasında"), "engeli ödeyip geceye kalan lider yakındaki ilk yardımda geceler: %s" % hud.quest_text())
	player.global_position.x = _site("Headquarters").global_position.x
	DayNightManager.phase = DayNightManager.Phase.DAY
	JobBoard.cancel(bridge.job)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Köprüyü onar", "iş iptal olunca yeniden köprü: %s" % hud.quest_text())
	qm._active.assign(active)
	hud.refresh_quest()

## Uzak hedef: kalan gündüz gidiş dönüşe yetmiyorsa satır ve ok geceye hazırlığı gösterir, sabah hedef geri gelir.
func _test_day_trip() -> void:
	const Q5 := &"bolum5_askeri_bolge"
	const QH := &"bolum6_ipuclari"
	const FAR := &"bolum9_gercek"
	var active: Array = qm._active.duplicate(true)
	var day := DayNightManager.day
	var clock := DayNightManager.phase_time
	var was_running: bool = DayNightManager.running
	DayNightManager.running = false
	var hq_x := _site("Headquarters").global_position.x
	var full := DayNightManager.day_length
	var cfg := DayTrip.CONFIG
	var goal := "Usta Kemal'i kurtar"
	# Günü ve liderin yerini kurar; satırı döner.
	var line := func(t: float, x: float) -> String:
		DayNightManager.phase_time = t
		player.global_position.x = x
		hud._process(Hud.POLL_SEC)
		return hud.quest_text()
	DayNightManager.day = 7
	qm._active.assign([{"id": Q5, "objective": 1, "progress": 0}])
	await _stock(Const.RES_WOOD, 60)
	await _stock(Const.RES_METAL, 40)
	var kemal := qm.target_x(Q5, hq_x)
	var trip := 2.0 * absf(kemal - hq_x) / player.speed
	var last := full - trip - cfg.trip_margin_sec
	DayNightManager.day = 5
	check(not line.call(last - 1.0, hq_x).contains(goal), "gösterilip hemen geri çekilecek hedef o gün hiç gösterilmez")
	DayNightManager.day = 6
	check(line.call(last - cfg.trip_first_sec - 1.0, hq_x).contains(goal), "ek pay varken gösterilir: %s" % hud.quest_text())
	DayNightManager.day = 7
	line.call(1.0, hq_x)
	check(line.call(last - 1.0, hq_x).contains(goal) and hud.quest_text().contains("askerlerini topla"), "gidiş dönüş (%.0f sn) sığıyorken hedef: %s" % [trip, hud.quest_text()])
	check(line.call(last + 1.0, hq_x) == "Görev: Geceye hazırlan: duvarları güçlendir", "sığmayınca geceye hazırlık: %s" % hud.quest_text())
	check(DayTrip.is_home(get_tree(), qm.target_x(Q5, hq_x)) and _mark(String(qm.main_build_sites()[0].name)), "ok ve işaret yerleşimdeki işi gösterir")
	# Titremez: saat geri gitmedikçe değil, gitse de o gün hedefe dönmez.
	check(not line.call(last - 1.0, hq_x + 200.0).contains(goal), "karar o gün değişmez")
	check(line.call(full - 5.0, kemal - cfg.trip_near_px + 5.0).contains(goal), "hedefe yaklaşmış lider geri çağrılmaz: %s" % hud.quest_text())
	check(line.call(full - 4.0, kemal - cfg.trip_near_px - 60.0).contains(goal), "yakınken verilen izin birkaç adımda geri alınmaz")
	check(not line.call(full - 3.0, hq_x).contains(goal), "yerleşime dönünce izin biter: %s" % hud.quest_text())
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(line.call(1.0, hq_x) == "Görev: Geceyi duvarın arkasında bekle", "gece uzak hedefe yollanmaz: %s" % hud.quest_text())
	check(line.call(1.0, hq_x + cfg.trip_home_px + 200.0) == "Görev: Yerleşime dön: gece dışarısı tehlikeli", "gece yerleşimin yakınında: %s" % hud.quest_text())
	check(line.call(1.0, 3000.0) == "Görev: Yerleşime yetişemezsin: geceyi ilk yardım noktasında geçir", "gece uzakta: %s" % hud.quest_text())
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day = 8
	check(line.call(1.0, hq_x).contains(goal) and is_equal_approx(qm.target_x(Q5, hq_x), kemal), "sabah hedef geri gelir: %s" % hud.quest_text())
	# Yolda: duraksamadan yürüyene satır değişmez; dönüşe yetmeyecek kadar oyalanan geri çağrılır.
	line.call(1.0, hq_x)
	var steady := true
	for i in 9:
		var x := lerpf(hq_x, kemal, i / 8.0)
		steady = steady and line.call(last - 1.0 + (x - hq_x) / player.speed, x).contains(goal)
	check(steady, "yolda satır değişmez")
	DayNightManager.day = 9
	var mid := hq_x + (kemal - hq_x) * 0.4
	check(line.call(full - 20.0, mid) == "Görev: Gece olmadan yerleşime dön" and qm.main_targets().size() > 0, "yarı yolda gün bitiyorsa: %s" % hud.quest_text())
	for i in 2:  # dalga hangi yandan gelirse gelsin
		hud.wave_arrows._counts[i] = 5
	check(not hud.wave_arrows.warns_at_dusk(0), "uzaktaki lidere dönüş oku sönmez")
	check(await _side_at(mid) == -1, "ok yerleşimi gösterir")
	# Yapılacak iş kalmayınca satır duvarın arkasında beklemeyi söyler, ok yakın yandaki duvarı gösterir.
	for type: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
		await _stock(type, 0)
	check(line.call(full - 10.0, hq_x + 200.0) == "Görev: Geceyi duvarın arkasında bekle", "iş yokken: %s" % hud.quest_text())
	check(is_equal_approx(qm.target_x(Q5, hq_x + 200.0), SettlementBounds.edge_x(get_tree(), 1.0)) \
			and is_equal_approx(qm.target_x(Q5, hq_x - 200.0), SettlementBounds.edge_x(get_tree(), -1.0)), "bekle derken ok duvarı gösterir")
	DayNightManager.phase_time = full - (map.get_node("Systems/WaveManager") as WaveManager).config.side_warning_sec - 1.0
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Şimdilik iş yok: malzeme biriktir, yerleşimde kal", "gündüz gece beklenmez: %s" % hud.quest_text())
	check(is_equal_approx(qm.target_x(Q5, hq_x + 200.0), hq_x), "gündüz iş yokken ok Karargâh'ı gösterir")
	await _stock(Const.RES_WOOD, 60)
	await _stock(Const.RES_METAL, 40)
	# Yerleşimin bölgesindeki hedef akşam da durur; ödenmemiş köprünün bedeli hazırlığa harcatılmaz.
	DayNightManager.day = 16
	qm._active.assign([{"id": QH, "objective": 3, "progress": 0}])
	check(line.call(full - 60.0, 3000.0) == "Görev: Yerleşime dön", "yerleşimdeki hedef bırakılmaz: %s" % hud.quest_text())
	check(line.call(full - 5.0, 3000.0) == "Görev: Yerleşime yetişemezsin: geceyi ilk yardım noktasında geçir", "duvara yetişemeyecek lider yolda geceler: %s" % hud.quest_text())
	qm._active.assign([{"id": Q5, "objective": 0, "progress": 0}])
	line.call(1.0, hq_x)
	var bridge: RegionObstacle = qm.main_targets()[0]
	for type: StringName in bridge.pay_cost(player):
		await _stock(type, int(bridge.pay_cost(player)[type]))
	line.call(full - 20.0, hq_x)
	check(not hud.quest_text().contains("Köprü") and qm.main_targets().all(func(n: Interactable) -> bool:
		return not n.pay_cost(player).keys().any(func(k: StringName) -> bool: return bridge.pay_cost(player).has(k))), "yarınki köprünün bedeli ayrılır: %s" % hud.quest_text())
	# Bir güne sığmayan hedefe sabah çıkılır; yola çıkan geri çağrılmaz, geç kalan ertesi sabahı bekler.
	DayNightManager.day = 11
	qm._active.assign([{"id": FAR, "objective": 1, "progress": 0}])
	line.call(1.0, hq_x)
	var far := qm.target_x(FAR, hq_x)
	check(2.0 * absf(far - hq_x) / player.speed > full, "şehirdeki hedef bir güne sığmaz (%.0f)" % far)
	var text: String = line.call(cfg.trip_open_sec - 1.0, hq_x)
	check(not text.contains("Geceye"), "sabah gösterilir: %s" % text)
	check(text.contains("Dönüş geceye kalır, yolda gecelersin"), "sığmayan hedefte dönüş uyarısı: %s" % text)
	check(line.call(cfg.trip_open_sec + 30.0, hq_x + 31.0 * player.speed) == text, "yoldaki geri çağrılmaz: %s" % hud.quest_text())
	# Sığmayan hedefe zamanında çıkan, yolda çok oyalansa da gün boyunca hedefi görür; gece olunca dönmesi söylenir.
	var road := hq_x + signf(far - hq_x) * 2000.0
	check(line.call(full - 20.0, road) == text, "sığmayan hedefin yolunda oyalanan geri çağrılmaz: %s" % hud.quest_text())
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(line.call(1.0, road) == "Görev: Yerleşime yetişemezsin: geceyi ilk yardım noktasında geçir", "sığmayan hedefin yolunda gece: %s" % hud.quest_text())
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day = 12
	line.call(1.0, hq_x)
	check(line.call(cfg.trip_open_sec + 1.0, hq_x) != text, "geç kalan ertesi sabahı bekler: %s" % hud.quest_text())
	# Araç hazır ve yakıt gidiş dönüşe yetiyorsa yol kısalır.
	var vehicle := Vehicle.find(get_tree())
	vehicle.state = Vehicle.State.READY
	RegionManager.unlock(&"sehir")
	await _stock(Const.RES_FUEL, 0)
	check(is_equal_approx(DayTrip.path(hq_x, far, vehicle), absf(far - hq_x)), "yakıtsız araç yolu kısaltmaz")
	ResourceManager.set_capacity(Const.RES_FUEL, 99)
	await _stock(Const.RES_FUEL, 99)
	check(DayTrip.path(hq_x, far, vehicle) < 0.5 * absf(far - hq_x), "araçla yol kısalır: %.0f" % DayTrip.path(hq_x, far, vehicle))
	DayNightManager.day = 13
	check(line.call(cfg.trip_open_sec + 1.0, hq_x) == text.replace(". Dönüş geceye kalır, yolda gecelersin", ""), "araçla hedef açık kalır: %s" % hud.quest_text())
	vehicle.state = Vehicle.State.BROKEN
	# Yerleşimden uzakta düşen lider aynı gün yeniden yollanmaz; yerleşimde düşen yollanır, sabah hedef geri gelir.
	qm._active.assign([{"id": Q5, "objective": 1, "progress": 0}])
	DayNightManager.day = 14
	line.call(1.0, hq_x)
	EventBus.player_died.emit()
	check(line.call(20.0, hq_x).contains(goal), "yerleşimde düşmek hedefi ertelemez: %s" % hud.quest_text())
	line.call(25.0, mid)
	EventBus.player_died.emit()
	check(line.call(30.0, hq_x).contains("Geceye"), "yolda düşen o gün yeniden yollanmaz: %s" % hud.quest_text())
	check(line.call(60.0, kemal - 50.0).contains(goal) and line.call(65.0, mid).contains(goal), "kendi giderse yakında hedef yine görünür")
	DayNightManager.day = 17
	check(line.call(1.0, hq_x).contains(goal), "ertesi sabah hedef geri gelir: %s" % hud.quest_text())
	_test_horde_day(line, goal, kemal)
	_test_healing(line, goal, kemal)
	_test_way_healing(line)
	_test_settle(line, goal)
	_test_shelter(line)
	DayNightManager.day = day
	DayNightManager.phase_time = clock
	DayNightManager.running = was_running
	qm._active.assign(active)
	hud.refresh_quest()

## Eve yetişemeyen ya da geceyi dışarıda karşılayan lider en yakın ilk yardım noktasında sabahı bekler (KARARLAR 113).
func _test_shelter(line: Callable) -> void:
	const FAR := &"bolum9_gercek"
	const GO := "Görev: Yerleşime yetişemezsin: geceyi ilk yardım noktasında geçir"
	const STAY := "Görev: Sabahı ilk yardım noktasında bekle"
	var hq_x := _site("Headquarters").global_position.x
	var full := DayNightManager.day_length
	var speed := player.speed
	var wall := SettlementBounds.edge_x(get_tree(), 1.0)
	var aid := {}
	for nm: String in ["Kasaba", "Askeri", "Sanayi"]:
		aid[nm] = (map.get_node("Regions/%s/StoryMarkers/IlkYardim" % nm) as Node2D).global_position.x
	for id: StringName in [&"kasaba", &"askeri", &"sanayi", &"sehir"]:
		RegionManager.unlock(id)
	player.health.set_health(player.health.max_health)
	# Uzak hedefi yarına kalmış lider eve dönüyor: süre duvara yetiyorsa eve, yetmiyorsa yolundaki noktaya.
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day = 41
	qm._active.assign([{"id": FAR, "objective": 1, "progress": 0}])
	line.call(full - 30.0, hq_x)
	var from: float = float(aid["Sanayi"]) - 300.0
	var need := (from - wall) / speed
	DayNightManager.day_length = need + 200.0
	check(line.call(190.0, from) == "Görev: Gece olmadan yerleşime dön" and not qm.is_sheltering(FAR), "duvara yetişen eve çağrılır: %s" % hud.quest_text())
	# Yetişemiyor: gece olmadan varabileceği, eve en yakın nokta.
	var left := (from - float(aid["Askeri"])) / speed + 3.0
	check(line.call(DayNightManager.day_length - left, from) == GO, "yetişemeyen geceler: %s" % hud.quest_text())
	check(is_equal_approx(qm.target_x(FAR, from), aid["Askeri"]), "gece olmadan varılan, eve en yakın nokta: %.0f" % qm.target_x(FAR, from))
	check(qm.main_targets().is_empty() and qm.main_build_sites().is_empty(), "gecelerken başka hedef gösterilmez")
	left = (from - float(aid["Kasaba"])) / speed + 3.0
	line.call(DayNightManager.day_length - left, from)
	check(is_equal_approx(qm.target_x(FAR, from), aid["Kasaba"]), "süre yetiyorsa daha yakındaki nokta: %.0f" % qm.target_x(FAR, from))
	DayNightManager.day_length = full
	# Noktaya varınca satır beklemeyi söyler; gece seçilen yer sabaha kadar değişmez.
	check(line.call(full - 2.0, float(aid["Kasaba"]) + 20.0) == STAY, "noktada: %s" % hud.quest_text())
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(line.call(5.0, float(aid["Kasaba"]) + 20.0) == STAY, "gece noktada bekler: %s" % hud.quest_text())
	check(line.call(6.0, float(aid["Kasaba"]) - 700.0) == GO and is_equal_approx(qm.target_x(FAR, 0.0), aid["Kasaba"]), "gece seçilen yer değişmez: %s" % hud.quest_text())
	check(line.call(8.0, hq_x) == "Görev: Geceyi duvarın arkasında bekle" and not qm.is_sheltering(FAR), "eve varınca biter: %s" % hud.quest_text())
	# Yerleşimin yakınında gece: en yakın yer Karargâh, lider eve çağrılır.
	check(line.call(9.0, hq_x + DayTrip.CONFIG.trip_home_px + 100.0) == "Görev: Yerleşime dön: gece dışarısı tehlikeli", "yakındaki eve çağrılır: %s" % hud.quest_text())
	line.call(10.0, float(aid["Askeri"]) + 200.0)
	check(qm.is_sheltering(FAR) and is_equal_approx(qm.target_x(FAR, 0.0), aid["Askeri"]), "gece uzakta en yakın nokta")
	# Sabah nokta bırakılır.
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day = 42
	check(not line.call(1.0, float(aid["Askeri"])).contains("ilk yardım noktasında"), "sabah yola devam: %s" % hud.quest_text())
	# Yolunun gerisinde kalan noktaya yalnız duvara çok geç kalacak lider çevrilir.
	var near := wall + (DayTrip.CONFIG.shelter_late_sec + 9.0) * speed
	check(near < float(aid["Kasaba"]) and line.call(full - 10.0, near) == "Görev: Gece olmadan yerleşime dön", "az farkla geç kalan eve yürür: %s" % hud.quest_text())
	check(line.call(full - 2.0, near).contains("ilk yardım noktasında") and is_equal_approx(qm.target_x(FAR, near), aid["Kasaba"]), "çok geç kalan gerideki noktaya döner: %s" % hud.quest_text())
	# Yolu kapalı bölgedeki nokta seçilmez.
	var sanayi := RegionManager.get_region(&"sanayi")
	var was_open := sanayi.is_unlocked
	sanayi.is_unlocked = false
	check(not is_equal_approx(QuestTarget.shelter_x(get_tree(), float(aid["Sanayi"]) - 100.0, 0.0, DayTrip.CONFIG.trip_home_px), aid["Sanayi"]), "kapalı bölgenin noktası seçilmez")
	sanayi.is_unlocked = was_open

## "Dört askere ulaş": önce Kışla, köylü azsa kamp, sonra silah askısı.
func _test_four_soldiers() -> void:
	const Q3 := &"bolum3_buyuk_saldiri"
	var active: Array = qm._active.duplicate(true)
	qm._active.assign([{"id": Q3, "objective": 1, "progress": 0}])
	await _stock(Const.RES_FOOD, 20)
	hud.refresh_quest()
	var barracks := _site("Barracks")
	check(hud.quest_text() == "Görev: Dört askere ulaş (önce Kışla)" and is_equal_approx(qm.target_x(Q3, 0.0), barracks.global_position.x), "Kışla yokken Kışla: %s" % hud.quest_text())
	check(_mark("Barracks") and qm.main_build_sites() == [barracks], "Kışla noktasında hedef işareti")
	await _build("Barracks")
	var extra := _um().get_units(Const.ROLE_WORKER).slice(SoldierPrep.FEW_WORKERS)
	for u: Unit in extra:
		u.set_role(Const.ROLE_ENGINEER)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Dört askere ulaş (önce birini işe al)", "köylü azken işe alma: %s" % hud.quest_text())
	var x := qm.target_x(Q3, 0.0)
	check(Survivor.all(get_tree()).any(func(s: Survivor) -> bool: return is_equal_approx(s.global_position.x, x)), "ok kamptaki kişiyi gösterir (%.0f)" % x)
	# Son işçiyken alınamıyorsa satır nedenini söyler: önce yiyecek, sonra dolu nüfus.
	var second: Unit = _um().get_units(Const.ROLE_WORKER)[1]
	second.set_role(Const.ROLE_ENGINEER)
	await _stock(Const.RES_FOOD, 1)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Dört askere ulaş (işe almak için 1 yiyecek gerekli)" and not is_nan(qm.target_x(Q3, 0.0)), "yiyecek yetmezken eksiği ve kampı gösterir: %s" % hud.quest_text())
	await _stock(Const.RES_FOOD, 20)
	var full: Array[Unit] = []
	while Settlement.can_accept_survivor(false) and full.size() < 40:
		full.append(_um().spawn_unit(Const.ROLE_ENGINEER, Vector2(50, 0), 1.0))
		await _frames(1)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Dört askere ulaş (önce Karargâh'ı geliştir)" and is_equal_approx(qm.target_x(Q3, 0.0), _site("Headquarters").global_position.x), "nüfus doluyken Karargâh: %s" % hud.quest_text())
	check(_mark("Headquarters"), "yükseltilecek Karargâh'ta hedef işareti")
	for u in full:
		u.free()
	await _frames(1)
	second.set_role(Const.ROLE_WORKER)
	for u: Unit in extra:
		u.set_role(Const.ROLE_WORKER)
	for i in 3:
		_um().spawn_unit(Const.ROLE_WORKER, Vector2(50, 0), 1.0)
	hud._process(Hud.POLL_SEC)
	x = qm.target_x(Q3, 0.0)
	check(hud.quest_text() == "Görev: Dört askere ulaş" and get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES).any(func(n: Node) -> bool:
		return n is RoleStand and (n as RoleStand).to_role == Const.ROLE_SOLDIER and is_equal_approx((n as Node2D).global_position.x, x)), "köylü yeterken silah askısı: %s %.0f" % [hud.quest_text(), x])
	check(qm.main_build_sites().is_empty() and not _mark("Headquarters"), "askı hedefken inşa noktasında işaret yok")
	# Büyük sürü hedefi: gündüz sırayla eksik duvar, yükseltme, kazık; hiçbiri yoksa hedefin kendi metni.
	qm._active.assign([{"id": Q3, "objective": 2, "progress": 0}])
	var near := _site("WallNearRight")
	var was := near.state
	near.state = BuildSite.State.EMPTY
	await _stock(Const.RES_WOOD, 40)
	await _stock(Const.RES_METAL, 10)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: duvarları güçlendir" and is_equal_approx(qm.target_x(Q3, 450.0), near.global_position.x), "yıkılan duvar: %s %.0f" % [hud.quest_text(), qm.target_x(Q3, 450.0)])
	near.state = was
	await _test_wall_choice(near)
	# Yükseltmeye kaynak yokken: kamptaki kişi, köylü çoksa silah askısı, sonra kazık.
	var day := DayNightManager.day
	var clock := DayNightManager.phase_time
	DayNightManager.day = 3
	DayNightManager.phase_time = Wall.CONFIG.rows_for(3)[0] + 1.0
	await _stock(Const.RES_WOOD, 0)
	await _stock(Const.RES_FOOD, 20)
	hud._process(Hud.POLL_SEC)
	var person := qm.main_targets()[0] as Survivor
	var pile := (load("res://scenes/world/pickups/wood_pickup.tscn") as PackedScene).instantiate() as ResourcePickup
	map.add_child(pile)
	pile.global_position = person.global_position + Vector2(4, 0)
	player.global_position.x = pile.global_position.x
	check(player.pick_target([pile, person]) == person, "görevin istediği kişi üstündeki yığından önce seçilir")
	player.global_position.x = pile.global_position.x + 16.0
	check(player.pick_target([pile, person]) == pile, "biraz uzaklaşınca yığın seçilir")
	pile.free()
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: kamptan birini işe al" and not is_nan(qm.target_x(Q3, 0.0)), "yükseltme yokken kamp: %s" % hud.quest_text())
	await _stock(Const.RES_FOOD, 1)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: birini silahlandır", "köylü çokken askı: %s" % hud.quest_text())
	# Askıdan sonra: nüfus dolu ve bedel yetiyorsa Karargâh; duvarın yükseltmesi hâlâ önce gelir.
	await _stock(Const.RES_METAL, 0)
	var crowd: Array[Node] = []
	while Settlement.population() < Settlement.population_cap():
		crowd.append(_um().spawn_unit(Const.ROLE_ENGINEER, Vector2(50, 0), 1.0))
		await _frames(1)
	hud._process(Hud.POLL_SEC)
	check(not qm.main_build_sites().has(_site("Headquarters")), "bedeli yetmeyen Karargâh gösterilmez: %s" % hud.quest_text())
	var step_walls := {}
	var unseen: Array[BuildSite] = []
	for nm: String in ["WallLeft", "WallRight", "WallNearLeft", "WallNearRight"]:
		if _site(nm).state == BuildSite.State.BUILT:
			step_walls[nm] = _site(nm).building.level
			_site(nm).building.level = _site(nm).building_data.max_level()
	var roles := {}
	for u: Unit in _um().get_units():
		roles[u] = u.role
		u.set_role(Const.ROLE_ENGINEER)
	await _stock(Const.RES_WOOD, 60)
	await _stock(Const.RES_METAL, 40)
	for nm: String in ["WallLeft", "WallRight", "WallNearLeft", "WallNearRight"]:
		if _site(nm).state == BuildSite.State.EMPTY and _site(nm).revealed:
			_site(nm).revealed = false
			unseen.append(_site(nm))
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: Karargâh'ı geliştir" and _mark("Headquarters"), "nüfus dolu, kaynak yeterli: Karargâh: %s" % hud.quest_text())
	# Karargâh da bitince: duvarlara yapılacak iş yokken boş bina noktası; duvar kaynak beklerken gösterilmez.
	var hq_b: Building = _site("Headquarters").building
	var hq_level := hq_b.level
	hq_b.level = _site("Headquarters").building_data.max_level()
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: yeni bir bina kur", "duvarlar tamamken boş bina noktası: %s" % hud.quest_text())
	check(not qm.main_build_sites().is_empty() and qm.main_build_sites().all(func(s: BuildSite) -> bool:
		return s.state == BuildSite.State.EMPTY and s.revealed and not s.is_gated() and not s.missing_builder() and ResourceManager.can_afford(s.pay_cost(player))), "gösterilen noktalar ödenip kurulabilir")
	_site("WallNearRight").building.level = 1
	await _stock(Const.RES_WOOD, 60)
	await _stock(Const.RES_METAL, 6)
	hud._process(Hud.POLL_SEC)
	check(not hud.quest_text().contains("bina"), "yükseltilecek duvar metal beklerken bina gösterilmez: %s" % hud.quest_text())
	await _stock(Const.RES_METAL, 40)
	hq_b.level = hq_level
	for nm: String in step_walls:
		_site(nm).building.level = step_walls[nm]
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: duvarları güçlendir", "duvar yükseltmesi Karargâh'tan önce: %s" % hud.quest_text())
	for s in unseen:
		s.revealed = true
	for u: Unit in roles:
		u.set_role(roles[u])
	for u in crowd:
		u.free()
	await _stock(Const.RES_WOOD, 0)
	await _stock(Const.RES_METAL, 0)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Geceye hazırlan: duvarları güçlendir" and not qm.main_build_sites().is_empty(), "3. günün kazığı beşinci geceye kalmaz, satır da öyle demez: %s" % hud.quest_text())
	DayNightManager.day = 5
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci geceye hazırlan: duvarları güçlendir", "5. gün kazık beşinci gece içindir: %s" % hud.quest_text())
	DayNightManager.day = day
	DayNightManager.phase_time = clock
	await _stock(Const.RES_FOOD, 0)
	hud._process(Hud.POLL_SEC)
	check(hud.quest_text() == "Görev: Beşinci gecenin büyük sürüsünden sağ çık" and is_nan(qm.target_x(Q3, 0.0)), "kaynak yokken hedefin kendisi: %s" % hud.quest_text())
	qm._active.assign(active)
	hud.refresh_quest()

## Güçlendirilecek duvarda hedef işareti durur; yanındaki kamp kişisi ya da sandık seçimi kapmaz.
func _test_wall_choice(wall: BuildSite) -> void:
	# Eksik duvar kalmasın ki sıra yükseltmeye gelsin.
	var hidden: Array[BuildSite] = []
	for nm: String in ["WallLeft", "WallRight", "WallNearLeft", "WallNearRight"]:
		if _site(nm).state == BuildSite.State.EMPTY and _site(nm).revealed:
			_site(nm).revealed = false
			hidden.append(_site(nm))
	hud.refresh_quest()
	check(not qm.main_targets().is_typed(), "hedef listesi türsüz: başka türden nesneyle sorulunca hata vermez")
	check(qm.main_build_sites().has(wall) and _mark(String(wall.name)), "güçlendirilecek duvarda hedef işareti")
	var who := (load("res://scenes/units/survivor.tscn") as PackedScene).instantiate() as Survivor
	who.survivor_id = "deneme_kisi"
	map.add_child(who)
	who.global_position = Vector2(wall.global_position.x + 22.0, 0)
	player.global_position.x = wall.global_position.x + 14.0
	check(player.pick_target([who, wall]) == wall, "duvarın yanında kişi varken duvar seçilir")
	player.global_position.x = who.global_position.x
	check(player.pick_target([who, wall]) == who, "duvardan uzaklaşınca kişi seçilir")
	who.free()
	# Yükseltme isteyen hedefte de aynı işaret.
	var kept := qm._active.duplicate(true)
	qm._active.assign([{"id": &"bolum3_buyuk_saldiri", "objective": 0, "progress": 0}])
	check(_mark(String(wall.name)), "yükseltme hedefinde duvarın işareti")
	qm._active.assign(kept)
	for s in hidden:
		s.revealed = true

## Nesne adı komşu inşaatın ilerleme çubuğunu örtmez.
func _test_prompt_over_progress() -> void:
	var button := (map.get_node("UI/TouchControls") as TouchControls).interact_button as ContextButton
	var site := _site("Farm")
	var bar := site.get_node("Progress") as Node2D
	check(not site.progress_rect().has_area(), "inşaat yokken çubuk yeri boş")
	bar.visible = true
	var r := site.progress_rect()
	check(r.has_area(), "görünen çubuğun yeri")
	var to_screen := button.get_viewport().get_canvas_transform()
	var block := Vector2(80, 20)
	var at := to_screen * r.get_center() + Vector2(20, 10)
	var moved := button._above_marks(block, at)
	check(not (to_screen * r).intersects(Rect2(moved - Vector2(40, 20), block)) and moved.y < at.y, "ad çubuğun üstüne çıkar")
	check(button._above_marks(block, at + Vector2(200, 0)) == at + Vector2(200, 0), "uzaktaki ad yerinde kalır")
	bar.visible = false
	# Komşunun görev işareti de örtülmez (kule, duvarın dibindedir).
	var wall := _site("WallNearRight")
	check(not wall.goal_mark_rect().has_area() or wall.get_node("GoalMark").visible, "işaret yokken yeri boş")
	var mark := BuildSiteVisual.GoalMark.new()
	var kept := wall.get_node_or_null("GoalMark")
	if kept != null:
		wall.remove_child(kept)
	mark.name = "GoalMark"
	wall.add_child(mark)
	r = to_screen * wall.goal_mark_rect()
	at = r.get_center() + Vector2(-20, 10)
	moved = button._above_marks(block, at)
	check(r.has_area() and not r.intersects(Rect2(moved - Vector2(40, 20), block)), "ad komşunun görev işaretinin üstüne çıkar")
	mark.free()
	if kept != null:
		wall.add_child(kept)

## İlerleme çubuğu çizimin hemen üstündedir: inşaatta iskelenin o anki karesi, yükseltmede kurulu bina.
func _test_progress_place() -> void:
	var tower := _site("TowerRight")
	var v := tower.get_node("SiteVisual") as BuildSiteVisual
	var bar := tower.get_node("Progress") as Node2D
	var state := tower.state
	if state == BuildSite.State.EMPTY:
		var job := Job.new(Job.Type.BUILD, tower, 10.0)
		tower.state = BuildSite.State.BUILDING
		tower.job = job
		for ratio: float in [0.0, 0.5, 0.95]:
			job.work_done = 10.0 * ratio
			v.refresh()
			var tex := v.visual.frames.get_frame_texture(&"construction", v.visual.sprite.frame)
			var top := float(tex.get_image().get_used_rect().position.y - tex.get_height())
			check(is_equal_approx(bar.position.y, minf(top - v.progress_bar_gap, v.progress_bar_low)), "çubuk iskelenin tepesinde (%.2f): %.0f / %.0f" % [ratio, bar.position.y, top])
		tower.job = null
		tower.state = state
		v.refresh()
	else:
		check(false, "kule noktası boş olmalıydı")

func _test_store_notice() -> void:
	var said := func() -> int:
		var n := 0
		for i in hud.notice_count():
			if hud.notice_text(i).begins_with("Depo doldu"):
				n += 1
		return n
	hud.tick_notices(100.0)
	var wood := Const.RES_WOOD
	var cap := ResourceManager.get_capacity(wood)
	check(cap == 100, "Depo yokken odun tavanı 100 (%d)" % cap)
	ResourceManager.spend({wood: ResourceManager.get_amount(wood)})
	ResourceManager.add(wood, cap - 10)
	check(said.call() == 0, "dolmadan bildirim yok")
	ResourceManager.add(wood, 8)
	check(said.call() == 1 and hud.notice_text(0).contains("Odun"), "bir yük daha sığmayınca bildirim (%s)" % hud.notice_text(0))
	hud.tick_notices(100.0)
	ResourceManager.spend({wood: 6})
	ResourceManager.add(wood, 6)
	check(said.call() == 0, "az harcayıp dolunca yinelenmez")
	ResourceManager.spend({wood: 40})
	ResourceManager.add(wood, 40)
	check(said.call() == 1, "boşalıp yeniden dolunca bildirir")
	ResourceManager.add(Const.RES_AMMO, 1000)
	check(said.call() == 1, "toplanmayan kaynakta bildirim yok")
