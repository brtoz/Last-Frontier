extends Node
## Aşama 1b, bedel yuvaları ve basılı tutarak ödeme: gerçek dokunuş olaylarıyla kaba inşaat, kamp, silah
## askısı ve bina yükseltmesi; erken bırakma, yetmeyen kaynak, joystick/sürükleme/çok parmak, duraklama,
## bedelsiz hedefte kısa dokunuş, yuvaların ekrandaki yeri.

const MAP := "res://scenes/world/test_map.tscn"
const SURVIVOR := preload("res://scenes/units/survivor.tscn")
const WOOD_PICKUP := preload("res://scenes/world/pickups/wood_pickup.tscn")
const CONFIG := preload("res://data/player/leader.tres")
## Boş ekran noktası (kontrollerin ve HUD'un dışında).
const FREE := Vector2(470, 200)

var failures := 0
var map: Node
var player: Player
var touch: TouchControls
var ctx: ContextButton
var slots: CostSlots
var denied := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (ödeme): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _sec(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout
	await get_tree().process_frame

func _screen(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * p

func _touch(pressed: bool, p := FREE, finger := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = _screen(p)
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _drag(p: Vector2, finger := 0) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = finger
	ev.position = _screen(p)
	Input.parse_input_event(ev)

func _hold(sec: float) -> void:
	_touch(true)
	await _sec(sec)
	_touch(false)
	await _physics()

func _set_stock(stock: Dictionary) -> void:
	for type in Const.ALL_RESOURCES:
		ResourceManager.spend({type: ResourceManager.get_amount(type)})
	for type in stock:
		ResourceManager.add(type, stock[type])

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _stand_at(node: Node2D) -> void:
	player.global_position.x = node.global_position.x
	player.camera.reset_smoothing()
	await _physics(4)
	await _skip_dialogue()
	await _physics()

func _wood() -> int:
	return ResourceManager.get_amount(Const.RES_WOOD)

## Görev diyaloğu açıksa geçilir (ölçüme karışmasın).
func _skip_dialogue() -> void:
	var box := map.get_node("UI/DialogueBox") as DialogueBox
	for i in 100:
		if not box.is_showing():
			break
		box.advance()
		await get_tree().process_frame

func _open_map() -> void:
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	Equipment.reset()
	DayNightManager.reset()
	map = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	touch = map.get_node("UI/TouchControls") as TouchControls
	ctx = touch.interact_button
	slots = ctx.slots
	# Açılış diyaloğu geçilir. Zaman ve işçiler ölçümü bozmasın.
	await _sec(0.6)
	await _skip_dialogue()
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		(u as Node).process_mode = Node.PROCESS_MODE_DISABLED
	check(touch.is_visible_in_tree() and not get_tree().paused, "kontroller açık")

func run() -> int:
	var on_denied := func(_t: Node, _r: String) -> void: denied += 1
	EventBus.interaction_denied.connect(on_denied)
	await _open_map()
	await _test_build()
	await _test_short()
	await _test_fingers()
	await _test_interrupted()
	await _test_free_tap()
	await _test_long_press()
	await _test_recruit_and_stand()
	await _test_upgrade()
	await _test_joystick_pause()
	await _test_choice_and_role()
	await _test_recording_over_slots()
	EventBus.interaction_denied.disconnect(on_denied)
	get_tree().paused = false
	map.queue_free()
	await _physics()
	_test_durations()
	_test_empty_slot()
	_test_place()
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	DayNightManager.reset()
	return failures

func _check_place(what: String) -> void:
	await get_tree().process_frame
	var r := ctx.block_rect()
	var vp := touch.get_viewport_rect()
	var hud := map.get_node("UI/Hud") as Hud
	check(r.has_area() and vp.encloses(r), "%s: ad ve yuvalar ekranın içinde: %s" % [what, r])
	for other: Rect2 in [hud.panel_rect(), hud.quest_rect(), hud.notice_rect(), touch.menu_button.get_global_rect(), touch.joystick.get_global_rect()]:
		check(not other.has_area() or not r.intersects(other), "%s: arayüzle çakışmaz: %s / %s" % [what, r, other])
	if slots.visible:
		check(slots.position.y >= ctx._prompt.position.y + ctx._prompt.size.y, "%s: yuvalar adın altında" % what)

# --- Kaba inşaat ---
func _test_build() -> void:
	var hq := _site("Headquarters")
	_set_stock({Const.RES_WOOD: 20})
	await _stand_at(hq)
	check(player.current_target == hq and slots.visible, "yaklaşınca yuvalar belirir")
	check(slots.slot_count(Const.RES_WOOD) == 8 and slots.filled_slots(Const.RES_WOOD) == 0 and slots.missing_slots(Const.RES_WOOD) == 0, "8 odun = 8 boş yuva")
	check(ctx.get_prompt_text() == tr("Karargâh"), "üstünde yalnız ad yazar: %s" % ctx.get_prompt_text())
	check(not hq.get_node("SiteVisual").is_goal_mark_visible(), "yanındayken görev oku yuvaların yerini kaplamaz")
	await _check_place("Karargâh")
	# Kısa dokunuş ödemez.
	await _hold(0.15)
	check(hq.state == BuildSite.State.EMPTY and _wood() == 20, "kısa dokunuş bedel ödemez")
	await _sec(CONFIG.pay_return_sec)
	# Erken bırakma: tek tek dolar, geri döner, stok değişmez.
	_touch(true)
	var seen: Array[int] = []
	for i in 24:
		await get_tree().physics_frame
		await get_tree().process_frame
		var n := slots.filled_slots(Const.RES_WOOD)
		if seen.is_empty() or seen[-1] != n:
			seen.append(n)
		if n >= 4:  # kare sayısı süre değildir: yavaş makinede ödeme döngü içinde tamamlanmasın
			break
	check(seen.size() >= 3 and seen == range(seen[0], seen[0] + seen.size()), "yuvalar tek tek dolar: %s" % [seen])
	check(_wood() == 20 and hq.state == BuildSite.State.EMPTY, "ödeme bitmeden stok düşmez")
	_touch(false)
	await _sec(CONFIG.pay_return_sec + 0.1)
	check(slots.filled_slots(Const.RES_WOOD) == 0 and _wood() == 20 and hq.state == BuildSite.State.EMPTY, "erken bırakınca geri döner")
	# Sonuna kadar.
	_touch(true)
	await _sec(player.payment.duration(8) + 0.2)
	check(hq.state == BuildSite.State.BUILDING and _wood() == 12, "yuvalar dolunca inşaat başlar, 8 odun gider: %d" % _wood())
	await _sec(1.0)
	check(_wood() == 12 and not player.payment.is_pressed(), "parmak kalkmasa da ikinci ödeme yok")
	_touch(false)
	await _physics()
	check(not touch.is_holding() and denied == 0, "ret yok")
	hq.job.add_work(1000.0)
	await _physics(6)
	check(hq.state == BuildSite.State.BUILT, "Karargâh kuruldu")

# --- Yetmeyen kaynak ---
func _test_short() -> void:
	var wall := _site("WallNearLeft")
	_set_stock({Const.RES_WOOD: 2})
	await _stand_at(wall)
	denied = 0
	check(slots.slot_count(Const.RES_WOOD) == 6 and slots.missing_slots(Const.RES_WOOD) == 4 and not slots.is_shaking(), "eksik 4 yuva önceden kırmızı kenarlı")
	_touch(true)
	await _sec(0.9)
	check(slots.filled_slots(Const.RES_WOOD) == 2 and slots.is_shaking(), "eldeki 2 odun dolar, eksikler titrer")
	check(denied == 1 and wall.state == BuildSite.State.EMPTY and _wood() == 2, "bir kez reddedilir, ödenmez: ret %d" % denied)
	await _check_place("bildirim varken duvar")
	# Kaynak gelince basılı tutmaya devam edilen ödeme tamamlanır.
	ResourceManager.add(Const.RES_WOOD, 5)
	await _sec(0.7)
	check(wall.state == BuildSite.State.BUILDING and _wood() == 1 and denied == 1, "kaynak yetişince ödeme tamamlanır")
	_touch(false)
	await _physics()
	# Hiç kaynak yokken kısa dokunuş da hemen reddedilir.
	var right := _site("WallNearRight")
	_set_stock({})
	await _stand_at(right)
	denied = 0
	await _hold(0.05)
	check(denied == 1 and slots.is_shaking() and right.state == BuildSite.State.EMPTY, "boş stokta dokunuş titreyip reddedilir")
	await _sec(CostSlots.SHAKE_HOLD + 0.1)
	check(not slots.is_shaking(), "titreme bitince durur")

# --- Joystick, sürükleme, çok parmak ---
func _test_fingers() -> void:
	var site := _site("WallNearRight")
	_set_stock({Const.RES_WOOD: 20})
	await _stand_at(site)
	var joy_c := touch.joystick.get_global_rect().get_center()
	_touch(true, joy_c)
	await _sec(1.2)
	check(not touch.is_holding() and _wood() == 20, "joystick'i tutmak ödeme sayılmaz")
	# Joystick basılıyken ikinci parmakla ödeme (lider duruyor).
	_touch(true, FREE, 1)
	await _sec(0.3)
	check(touch.is_holding() and slots.filled_slots(Const.RES_WOOD) > 0, "joystick'te parmak varken öbür parmakla ödenir")
	# Lider yürüyünce yuvalar boşalır, durunca (aynı nesnenin yanında) baştan dolar.
	_drag(joy_c + Vector2(20, 0))
	await _physics(20)
	check(slots.filled_slots(Const.RES_WOOD) == 0 and site.state == BuildSite.State.EMPTY, "yürürken ödeme ilerlemez")
	_drag(joy_c - Vector2(20, 0))
	await _physics(20)
	_drag(joy_c)
	await _physics()
	check(player.current_target == site, "hedef hâlâ aynı")
	_touch(false, joy_c)
	_touch(false, FREE, 1)
	await _sec(0.5)
	check(_wood() == 20, "stok değişmedi")
	# Parmağın titremesi kesmez; uzağa sürükleme ve joystick'e kayma keser.
	_touch(true)
	await _physics()
	_drag(FREE + Vector2(20, 5))
	await _physics()
	check(touch.is_holding(), "küçük kayma ödemeyi kesmez")
	_drag(FREE + Vector2(60, 0))
	await _physics()
	check(not touch.is_holding() and not player.payment.is_pressed(), "sürükleme ödemeyi keser")
	await _sec(1.0)
	check(_wood() == 20 and site.state == BuildSite.State.EMPTY, "sürüklemeden sonra ödenmez")
	_touch(false, FREE + Vector2(60, 0))
	await _physics()
	# İkinci parmağın basıp kalkması ilk parmağın ödemesini bozmaz.
	_touch(true)
	await _sec(0.2)
	_touch(true, Vector2(400, 220), 1)
	await _physics()
	_touch(false, Vector2(400, 220), 1)
	await _physics()
	check(touch.is_holding() and player.payment.is_pressed(), "ikinci parmak ödemeyi bozmaz")
	_touch(false)
	await _physics()
	check(not player.payment.is_pressed() and _wood() == 20, "ilk parmak kalkınca durur")
	await _sec(0.5)

# --- Duraklama, hedefin değişmesi ---
func _test_interrupted() -> void:
	var site := _site("WallNearRight")
	await _stand_at(site)
	_touch(true)
	await _sec(0.3)
	get_tree().paused = true
	await get_tree().create_timer(0.1).timeout
	check(not touch.is_holding() and not player.payment.is_pressed(), "duraklayınca ödeme bırakılır")
	get_tree().paused = false
	await _sec(1.0)
	check(_wood() == 20 and site.state == BuildSite.State.EMPTY, "duraklamadan sonra kendiliğinden ödenmez")
	# Kalktığı duyulmayan parmaktan sonra yeni basış çalışır.
	_touch(true)
	await _sec(0.3)
	check(touch.is_holding() and slots.filled_slots(Const.RES_WOOD) > 0, "sonraki basış çalışır")
	# Ödeme sürerken lidere daha yakın bir yığın belirse de hedef değişmez.
	player.global_position.x = site.global_position.x + 10.0
	var pile := WOOD_PICKUP.instantiate() as Node2D
	pile.position = player.global_position
	map.add_child(pile)
	await _physics(6)
	check(player.current_target == site and player.payment.is_pressed(), "yeni beliren yığın ödemeyi kesmez")
	# Uzaklaşınca bırakılır.
	pile.queue_free()
	player.global_position.x += 200.0
	await _physics(6)
	check(not player.payment.is_pressed() and _wood() == 20, "hedeften uzaklaşınca bırakılır")
	_touch(false)
	await _physics()

# --- Bedelsiz hedef ---
func _test_free_tap() -> void:
	var pile := WOOD_PICKUP.instantiate() as ResourcePickup
	pile.position = Vector2(_site("WallNearRight").global_position.x + 150.0, 0)
	map.add_child(pile)
	await _stand_at(pile)
	check(player.current_target == pile and not slots.visible and ctx.get_prompt_text() != "", "bedelsiz nesnede yalnız istem yazar")
	await _check_place("yığın")
	var before := player.bag.total()
	_touch(true)
	await _sec(0.1)
	check(player.bag.total() == before and not touch.is_holding(), "bedelsizde basmak değil bırakmak etkileşir")
	_touch(false)
	await _physics()
	check(player.bag.total() > before, "bedelsiz hedefte kısa dokunuş yeter")
	player.bag.clear()
	pile.queue_free()
	await _physics()

## Bedelsiz nesnede uzun basış da parmak kalkınca bir kez etkileşir.
func _test_long_press() -> void:
	var long := touch.tap_max_sec + 0.3
	var used := [0, 0]
	var spots: Array[Interactable] = []
	for i in 2:
		var it := Interactable.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		it.add_child(shape)
		it.position = Vector2(_site("WallNearRight").global_position.x + 150.0 + i * 120.0, 0)
		it.interacted.connect(func(_a: Node) -> void: used[i] += 1)
		map.add_child(it)
		spots.append(it)
	await _stand_at(spots[0])
	check(player.current_target == spots[0], "bedelsiz nesne seçili")
	await _hold(long)
	check(used[0] == 1, "uzun basış bir kez etkileşir: %d" % used[0])
	await _sec(0.5)
	check(used[0] == 1, "uzun basış yinelenmez: %d" % used[0])
	# Parmak kayarsa sayılmaz (geri dönse de).
	_touch(true)
	await _sec(long)
	_drag(FREE + Vector2(touch.tap_max_move + 6.0, 0))
	await _physics()
	_drag(FREE)
	_touch(false)
	await _physics()
	check(used[0] == 1, "sürükleme uzun basış sayılmaz")
	# Çubuğu uzun tutmak etkileşim değildir.
	var joy_c := touch.joystick.get_global_rect().get_center()
	_touch(true, joy_c)
	await _sec(long)
	_touch(false, joy_c)
	await _physics()
	check(used[0] == 1, "çubuğu tutup bırakmak etkileşmez")
	# Basılıyken başka nesneye geçilirse o da ilk nesne de tetiklenmez.
	_touch(true)
	await _sec(long)
	await _stand_at(spots[1])
	check(player.current_target == spots[1], "ikinci nesne seçili")
	_touch(false)
	await _physics()
	check(used == [1, 0], "basış başladıktan sonra seçilen nesne tetiklenmez: %s" % [used])
	# Ödemeyi bitiren basış, ödemeden sonra seçilen bedelsiz nesneyi tetiklemez.
	var s := SURVIVOR.instantiate() as Survivor
	s.survivor_id = "uzun_basis_testi"
	s.recruit_cost = {"food": 2}
	s.position = spots[0].position + Vector2(4, 0)
	map.add_child(s)
	_set_stock({Const.RES_FOOD: 2})
	player.global_position.x = s.global_position.x + 3.0
	player.camera.reset_smoothing()
	await _physics(4)
	check(player.current_target == s, "bedelli kişi seçili")
	_touch(true)
	await _sec(player.payment.duration(2) + 0.2)
	check(s.rescued and player.current_target == spots[0], "ödeme bitti, seçim bedelsiz nesneye geçti")
	await _sec(player.tap_lock_sec + long)
	_touch(false)
	await _physics()
	check(used == [1, 0], "ödemeyi bitiren basış yeni hedefi tetiklemez: %s" % [used])
	for it in spots:
		it.free()
	await _physics()

# --- Kamp ve silah askısı ---
func _test_recruit_and_stand() -> void:
	var s := SURVIVOR.instantiate() as Survivor
	s.survivor_id = "odeme_testi"
	s.recruit_cost = {"food": 2}
	s.position = Vector2(_site("WallNearRight").global_position.x + 220.0, 0)
	map.add_child(s)
	_set_stock({Const.RES_FOOD: 5, Const.RES_AMMO: 9, Const.RES_METAL: 3})
	await _stand_at(s)
	check(player.current_target == s and slots.slot_count(Const.RES_FOOD) == 2 and ctx.get_prompt_text() == tr("İşe al"), "kampta 2 yiyecek yuvası: %s" % ctx.get_prompt_text())
	await _check_place("kamp")
	await _hold(0.1)
	check(not s.rescued, "kısa dokunuş işe almaz")
	await _sec(0.5)
	await _hold(player.payment.duration(2) + 0.2)
	check(s.rescued and ResourceManager.get_amount(Const.RES_FOOD) == 3, "2 yiyecekle işe alındı")
	var stand := _site("Headquarters").building.get_node("WeaponStand") as RoleStand
	await _stand_at(stand)
	check(player.current_target == stand and stand.has_candidate(), "silah askısının yanında")
	check(slots.cost == {Const.RES_AMMO: 5, Const.RES_METAL: 2}, "askının yuvaları: %s" % slots.cost)
	await _check_place("silah askısı")
	await _hold(player.payment.duration(7) + 0.2)
	check(ResourceManager.get_amount(Const.RES_AMMO) == 4 and ResourceManager.get_amount(Const.RES_METAL) == 1, "askı bedeli bir kez ödendi")

# --- Yükseltme (pahalı bedel) ---
func _test_upgrade() -> void:
	var hq := _site("Headquarters")
	var cost := Interactable.typed_cost(hq.next_level_data().cost)
	_set_stock({Const.RES_WOOD: 50, Const.RES_METAL: 50})
	await _stand_at(hq)
	check(player.current_target == hq and slots.cost == cost and ctx.get_prompt_text().begins_with(tr("%s Sv.%d") % [tr("Karargâh"), 2]), "yükseltme aynı yuvaları kullanır: %s" % ctx.get_prompt_text())
	check(slots.slot_count(Const.RES_WOOD) == CostSlots.MAX_SLOTS and slots.count_text(Const.RES_WOOD) == str(cost[Const.RES_WOOD]), "büyük bedel 12 yuvada, miktarı yazılı")
	await _check_place("yükseltme")
	var wood := _wood()
	await _hold(CONFIG.pay_max_sec + 0.2)
	check(hq.is_upgrading() and _wood() == wood - int(cost[Const.RES_WOOD]), "pahalı bedel de %.1f sn'de ödenir" % CONFIG.pay_max_sec)
	# Kilitli hedef: bedel gösterilmez, dokunuş nedenini söyler.
	var tower := _site("Tower")
	tower.required_flag = &"olmayan_bayrak"
	await _stand_at(tower)
	await _sec(player.tap_lock_sec)
	denied = 0
	check(player.current_target == tower and not slots.visible, "kilitli noktada yuva yok")
	await _hold(0.1)
	check(denied == 1, "kilitli noktada kısa dokunuş nedeni söyler")

# --- Çubuk duraklamada bırakılır ---
func _test_joystick_pause() -> void:
	var c := touch.joystick.get_global_rect().get_center()
	_touch(true, c, 4)
	_drag(c + Vector2(30, 0), 4)
	await _physics()
	check(touch.joystick.value > 0.5, "çubuk itildi")
	get_tree().paused = true
	_touch(false, c, 4)
	await get_tree().create_timer(0.1).timeout
	get_tree().paused = false
	await _physics(4)
	var x := player.global_position.x
	await _physics(20)
	check(touch.joystick.value == 0.0 and absf(player.global_position.x - x) < 1.0, "duraklarken kalkan parmaktan sonra lider yürümez")

# --- Telsiz altyazısı ödemeyi kesmez ---
func _test_recording_over_slots() -> void:
	var site := _site("WallNearRight")
	_set_stock({Const.RES_WOOD: 20})
	await _stand_at(site)
	var rec := CutsceneLibrary.get_default().get_recording(&"son_sinir_yayini")
	var rp := RecordingPlayer.ensure(get_tree(), map)
	check(rec != null and rp.play(rec), "telsiz kaydı çalar")
	var hud := map.get_node("UI/Hud") as Hud
	for size: Vector2i in [Vector2i(640, 360), Vector2i(780, 360), Vector2i(480, 360)]:
		get_tree().root.content_scale_size = size
		for i in rec.lines.size():
			rp._show_line(i)
			await _physics(4)
			var r := rp.panel_rect()
			check(get_viewport().get_visible_rect().encloses(r), "altyazı ekranda (%s, %d): %s" % [size, i, r])
			for o: Rect2 in [hud.panel_rect(), hud.quest_rect(), hud.notice_rect(), touch.menu_button.get_global_rect(), ctx.block_rect()]:
				check(not o.has_area() or not r.intersects(o), "altyazı arayüze binmez (%s, %d): %s / %s" % [size, i, r, o])
	get_tree().root.content_scale_size = Vector2i(640, 360)
	await _physics(4)
	_touch(true, rp.panel_rect().get_center())
	await _sec(1.2)
	_touch(false, rp.panel_rect().get_center())
	await _physics()
	check(site.state == BuildSite.State.BUILDING and _wood() == 14, "altyazının üstüne basılı tutmak da öder: durum %d, odun %d" % [site.state, _wood()])
	check(rp.is_playing(), "dokunuş kaydı kapatmaz")
	rp.stop()

# --- Seçim ve eksik rol ---
func _test_choice_and_role() -> void:
	# Etkin görev iki duvar ister: 30 px'e kadar daha yakın bir yığın onu örtmez.
	var wall := _site("WallNearRight")
	var pile := WOOD_PICKUP.instantiate() as ResourcePickup
	pile.position = Vector2(wall.global_position.x + 24.0, 0)
	map.add_child(pile)
	if wall.state == BuildSite.State.EMPTY and QuestManager.find(get_tree()).main_build_sites().has(wall):
		player.global_position.x = pile.global_position.x
		await _physics(4)
		check(player.current_target == wall, "görevin istediği nokta yakındaki yığından önce seçilir")
	else:
		check(false, "görev boş duvarı istemeli")
	pile.free()
	# Mühendis yokken mühendislik binasının adı bunu söyler.
	var hospital := _site("Hospital")
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	var label := tr(hospital.building_data.display_name)
	check(hospital.get_title() == tr("%s (%s gerekli)") % [label, UiStyle.role_name(Const.ROLE_ENGINEER)], "eksik mühendis başlıkta: %s" % hospital.get_title())
	var eng := um.spawn_unit(Const.ROLE_ENGINEER, Vector2(0, 0), -1.0, false)
	check(hospital.get_title() == label, "mühendis varken yalnız ad")
	eng.free()
	# Gece dövüşünde kurulu binanın yükseltme istemi çıkmaz, zombi yokken çıkar.
	var hq := _site("Headquarters")
	if hq.is_upgrading():
		hq.job.add_work(hq.job.work_required)
	hq.building.level = 1
	_set_stock({Const.RES_WOOD: 90, Const.RES_METAL: 50})
	await _stand_at(hq)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(player.pick_target([hq]) == hq, "zombisiz gece yükseltilebilir")
	var z := (load("res://scenes/enemies/zombie.tscn") as PackedScene).instantiate() as Node2D
	z.process_mode = Node.PROCESS_MODE_DISABLED
	map.add_child(z)
	z.global_position = Vector2(player.global_position.x + 200.0, 0)
	await _physics(20)
	check(player.pick_target([hq]) == null, "yakında zombi varken yükseltme istemi yok")
	# Kurulmamış noktanın yuvaları da gizlenir; gündüz ve zombi 300 px'ten uzaktayken durur.
	var empty := _site("WallNearRight") if _site("WallNearRight").state == BuildSite.State.EMPTY else _site("Tower")
	empty.required_flag = &""
	check(empty.state == BuildSite.State.EMPTY and not empty.pay_cost(player).is_empty(), "denenecek boş nokta bedelli")
	await _stand_at(empty)
	z.global_position.x = player.global_position.x + 200.0
	TargetIndex.invalidate()
	await _physics(4)
	check(player.current_target != empty and not slots.visible, "yakında zombi varken gece boş noktanın yuvaları yok")
	var heap := WOOD_PICKUP.instantiate() as ResourcePickup
	map.add_child(heap)
	heap.global_position = player.global_position
	check(player.pick_target([heap]) == null and not slots.visible, "gece dövüşünde yığın istemi çıkmaz")
	z.global_position.x = player.global_position.x + CONFIG.fight_radius + 40.0
	TargetIndex.invalidate()
	await _physics(4)
	check(player.pick_target([heap]) == heap, "zombi uzaktayken gece yığın toplanır")
	heap.free()
	await _physics(4)
	check(player.current_target == empty and slots.visible, "zombi uzaktayken gece yuvalar durur")
	z.global_position.x = player.global_position.x + 200.0
	TargetIndex.invalidate()
	DayNightManager.phase = DayNightManager.Phase.DAY
	await _physics(4)
	check(player.current_target == empty and slots.visible, "gündüz zombi yuvaları gizlemez")
	z.free()
	DayNightManager.phase = DayNightManager.Phase.DAY

# --- Boş yuva okunur ---
## Kaynak simgesinin ortalama parlaklığı ile yuvanın zemini arasında yeterli fark var; dolu yuva boştan ayrılır.
func _test_empty_slot() -> void:
	check((CostSlots.FULL_BACK as Color).get_luminance() > 0.0 and CostSlots.EMPTY_ICON_ALPHA < 0.8, "boş yuvanın simgesi soluk")
	var back := CostSlots.EMPTY_BACK
	var full := CostSlots.FULL_BACK
	check(Vector3(back.r - full.r, back.g - full.g, back.b - full.b).length() > 0.25, "dolu ile boş yuvanın zemini ayrı")
	for type: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD, Const.RES_AMMO]:
		var img := UiIcons.resource_icon(type).get_image()
		if img.is_compressed():
			img.decompress()
		var lo := 1.0
		var hi := 0.0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.5:
					var l := back.lerp(Color(c, 1.0), CostSlots.EMPTY_ICON_ALPHA).get_luminance()
					lo = minf(lo, l)
					hi = maxf(hi, l)
		check(hi - lo > 0.25 and back.get_luminance() - lo > 0.15, "%s simgesi boş yuvada seçilir: %.2f-%.2f, zemin %.2f" % [type, lo, hi, back.get_luminance()])

# --- Süre ve yer hesabı ---
func _test_durations() -> void:
	var pay := HoldPayment.new(CONFIG)
	check(pay.duration(1) > 0.4 and pay.duration(1) < 0.7, "tek birim: kısa dokunuştan uzun")
	for f in DirAccess.get_files_at("res://data/buildings"):
		var data := load("res://data/buildings/" + f.trim_suffix(".remap")) as BuildingData
		if data == null:
			continue
		var costs: Array[Dictionary] = [data.cost]
		for l in data.levels:
			costs.append(l.cost)
		for c in costs:
			var n := 0
			for type in c:
				n += int(c[type])
			check(pay.duration(n) <= 2.0, "%s: ödeme en çok 2 sn" % data.id)
			var view := CostSlots.new()
			add_child(view)
			view.show_cost(null, Interactable.typed_cost(c), null)
			check(view.size.x <= 300.0 and view.size.y <= 60.0, "%s: yuvalar sığar: %s" % [data.id, view.size])
			view.free()

func _test_place() -> void:
	var area := Rect2(28, 4, 584, 352)
	var none: Array[Rect2] = []
	var block := Vector2(200, 40)
	check(CostSlots.place(block, Vector2(320, 200), area, none) == Vector2(220, 160), "nesnenin üstünde ortalı")
	check(CostSlots.place(block, Vector2(10, 200), area, none).x == 28.0 and CostSlots.place(block, Vector2(700, 200), area, none).x == 412.0, "yanlardan taşmaz")
	check(CostSlots.place(block, Vector2(320, -50), area, none).y == 4.0, "üstten taşmaz")
	var busy: Array[Rect2] = [Rect2(12, 60, 260, 30), Rect2(12, 12, 330, 45)]
	var p := CostSlots.place(block, Vector2(320, 60), area, busy)
	check(p.y >= 90.0, "HUD'un ve görev satırının altına iner: %s" % p)
