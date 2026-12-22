extends Node
## Topla / Burada tut (Aşama 1b, KARARLAR 89): düğmenin görünmesi, boyu ve yeri; gerçek dokunuşla emir; basılı
## ödemeyi kesmemesi; peşe takılma, mevzi (duvar, kule, açık alan), gece sınırı, emirsizlerin dağılımı, tek
## asker kuralı, içeri giren zombi, emrin düşmesi, kayıt ve eski kayıt.

const MAP := "res://scenes/world/test_map.tscn"
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const WALLS := ["Headquarters", "WallNearLeft", "WallNearRight"]
const S := Const.ROLE_SOLDIER
## Boş ekran noktası (kontrollerin ve HUD'un dışında).
const FREE := Vector2(400, 200)

var failures := 0
var map: Node
var um: UnitManager
var player: Player
var touch: TouchControls
var button: OrderButton

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (emir): ", msg)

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
	DayNightManager.reset()

func _skip_dialogue() -> void:
	var box := map.get_node("UI/DialogueBox") as DialogueBox
	for i in 100:
		if not box.is_showing():
			break
		box.advance()
		await get_tree().process_frame

func _open_map(built: Array) -> void:
	_reset()
	map = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	for nm: String in built:
		_site(nm)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	um = map.get_node("Systems/UnitManager") as UnitManager
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	touch = map.get_node("UI/TouchControls") as TouchControls
	button = touch.order_button
	await get_tree().create_timer(0.6, true, true).timeout
	await _skip_dialogue()
	await _physics()
	ResourceManager.add(Const.RES_AMMO, 50)

func _close_map() -> void:
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		z.free()
	map.free()
	_reset()
	await _physics()

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _soldier(x: float) -> Unit:
	return um.spawn_unit(S, Vector2(x, 0))

func _night(on := true) -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT if on else DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0

func _zombie(x: float) -> Zombie:
	var z := ZOMBIE.instantiate() as Zombie
	z.position = Vector2(x, 0)
	z.spawn_x = x
	z.settlement_x = SettlementBounds.hq_x(get_tree())
	map.add_child(z)
	return z

func _touch(pressed: bool, p: Vector2, finger := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = get_tree().root.get_final_transform() * p
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _press_order(finger := 0) -> void:
	var c := button.get_global_rect().get_center()
	_touch(true, c, finger)
	await _physics()
	_touch(false, c, finger)
	await _physics()

func _place(u: Unit, x: float) -> void:
	u.global_position.x = x

func run() -> int:
	await _test_button()
	await _test_payment()
	await _test_follow_and_hold()
	await _test_night_limits()
	await _test_free_soldiers()
	await _test_breach()
	await _test_released()
	await _test_save()
	return failures

# --- Düğme ---
func _test_button() -> void:
	await _open_map(WALLS)
	# Gündüz düğme köylüler içindir (test_koylu_emri); askersiz gecede işe yaramaz ve gizlenir.
	_night()
	button.refresh()
	check(touch.is_visible_in_tree() and not button.visible, "gece asker yokken düğme yok")
	var s := _soldier(40.0)
	await _physics()
	check(button.visible and button.label_text == "Topla", "ilk askerle düğme belirir: %s" % button.label_text)
	var r := button.get_global_rect()
	var vp := touch.get_viewport_rect()
	check(r.size.x >= 48.0 and r.size.y >= 48.0, "düğme en az 48 px: %s" % r.size)
	var ins := touch.current_insets(vp.size)
	var safe := Rect2(ins.x, ins.y, vp.size.x - ins.x - ins.z, vp.size.y - ins.y - ins.w)
	check(safe.grow(-touch.margin + 0.1).encloses(r), "düğme güvenli alanda, kenar payıyla: %s" % r)
	for c: Control in [touch.joystick, touch.menu_button, touch.gauges]:
		check(not c.get_global_rect().intersects(r), "düğme %s ile çakışmaz" % c.name)
	# Uzaktaki asker çağrılmaz, neden söylenir.
	player.global_position.x = s.global_position.x + um.setup.rally_radius + 200.0
	var denied: Array[String] = []
	var on_denied := func(_t: Node, reason: String) -> void: denied.append(reason)
	EventBus.interaction_denied.connect(on_denied)
	await _press_order()
	check(not s.escort and denied == ["Yakında çağrılacak kimse yok"], "yakında kimse yoksa bildirilir: %s" % [denied])
	EventBus.interaction_denied.disconnect(on_denied)
	player.global_position.x = 0.0
	await _press_order()
	check(s.escort and button.label_text == "Burada tut", "ilk basış toplar: %s" % button.label_text)
	await _press_order()
	check(not s.escort and s.is_holding() and button.label_text == "Topla", "ikinci basış mevzilendirir")
	um.change_role(S, Const.ROLE_WORKER)
	await _physics()
	check(not button.visible and not s.has_order(), "gece asker kalmayınca düğme gizlenir, emir düşer")
	await _close_map()

# --- Basılı ödeme ---
func _test_payment() -> void:
	await _open_map(["Headquarters"])
	var s := _soldier(-60.0)
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		(u as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var wall := _site("WallNearLeft")
	ResourceManager.add(Const.RES_WOOD, 40)
	ResourceManager.add(Const.RES_METAL, 40)
	player.global_position.x = wall.global_position.x
	await _physics(4)
	await _skip_dialogue()
	await _physics()
	check(player.current_target == wall and not touch.interact_button.target_cost().is_empty(), "bedelli hedef")
	# Düğmeye basmak ödeme başlatmaz.
	await _press_order()
	check(not touch.is_holding() and s.escort and not player.payment.is_pressed(), "düğme dokunuşu ödeme sayılmaz")
	# Ödeme sürerken ikinci parmakla emir: ikisi de çalışır.
	_touch(true, FREE, 0)
	await _physics()
	check(touch.is_holding(), "ekrana basılı tutmak ödemeyi başlatır")
	await _press_order(1)
	check(touch.is_holding() and s.is_holding(), "ödeme sürerken emir verilir")
	check(await _wait(func() -> bool: return wall.state != BuildSite.State.EMPTY, 4.0), "ödeme kesilmeden tamamlanır")
	_touch(false, FREE, 0)
	await _physics()
	# Düğme gizliyken (askersiz gece) köşe yine ekrana dokunma yeridir.
	_night()
	um.change_role(S, Const.ROLE_WORKER)
	s.free()
	await _physics()
	var other := _site("WallNearRight")
	player.global_position.x = other.global_position.x
	await _physics(4)
	await _skip_dialogue()
	await _physics()
	_touch(true, button.get_global_rect().get_center(), 0)
	await _physics()
	check(not button.visible and touch.is_holding(), "düğme gizliyken köşeden de ödenir")
	_touch(false, button.get_global_rect().get_center(), 0)
	await _physics()
	await _close_map()

# --- Peşe takılma ve mevzi ---
func _test_follow_and_hold() -> void:
	await _open_map(WALLS)
	var a := _soldier(0.0)
	var b := _soldier(-30.0)
	var far := _soldier(900.0)
	player.global_position.x = -200.0
	check(um.rally(-200.0) == 2 and not far.has_order(), "yalnız yakındakiler toplanır")
	check(await _wait(func() -> bool: return absf(a.global_position.x + 200.0) < 90.0 and absf(b.global_position.x + 200.0) < 90.0, 8.0), "yerleşim içinde lidere yetişirler")
	check(a.state == Unit.State.FOLLOWING and absf(a.escort_goal() - b.escort_goal()) >= 10.0, "üst üste durmazlar")
	# Duvarın yakınında: savunma hattı yeğlenir.
	var front := um.wall_inner_x(-1.0)
	player.global_position.x = front + 60.0
	um.hold_here(player.global_position.x)
	check(is_equal_approx(a.hold_x, front) and b.hold_x > front and b.hold_x < front + 30.0, "duvarın içinde mevzi: %s, %s" % [a.hold_x, b.hold_x])
	check(await _wait(func() -> bool: return absf(a.global_position.x - front) <= 5.0, 8.0), "mevziye yürür")
	await _physics()
	check(a.state == Unit.State.DEFENDING, "mevzide DEFENDING")
	player.global_position.x = 300.0
	await _physics(30)
	check(absf(a.global_position.x - front) <= 5.0, "lider gidince yerinde kalır, devriyeye dönmez")
	# Açık alanda tam liderin durduğu yer.
	um.rally(-200.0)
	um.hold_here(-200.0)
	check(is_equal_approx(a.hold_x, -200.0), "duvar uzaksa liderin yeri: %s" % a.hold_x)
	# Yakında kule varsa önce kule, sığmayan duvara.
	_site("Tower")._spawn_building(-1.0, {}, 1)
	var c := _soldier(-210.0)
	await _physics()
	var tower_x := Watchtower.all(get_tree())[0].get_defend_position().x
	um.rally(-200.0)
	um.hold_here(tower_x + 40.0)
	var at_tower := [a, b, c].filter(func(u: Unit) -> bool: return absf(u.hold_x - tower_x) <= um.setup.defend_spacing)
	check(at_tower.size() == um.setup.tower_capacity, "kuleye %d asker" % at_tower.size())
	check([a, b, c].any(func(u: Unit) -> bool: return is_equal_approx(u.hold_x, front)), "fazlası duvara")
	await _close_map()

# --- Gece: sınır, dövüşten çekme, mevziden ateş ---
func _test_night_limits() -> void:
	await _open_map(WALLS)
	var front := um.wall_inner_x(1.0)
	var s := _soldier(300.0)
	_night()
	um.rally(300.0)
	player.global_position.x = front + 400.0
	check(is_equal_approx(s.escort_goal(), front), "lider dışarıdayken gece duvarın içinde bekler")
	check(await _wait(func() -> bool: return absf(s.global_position.x - front) <= um.unit_stats.escort_slack, 8.0), "duvara yürür")
	await _physics(60)
	check(s.global_position.x <= front + 5.0, "gece sınırı aşmaz: %s" % s.global_position.x)
	# Dışarıda verilen mevzi gece içeri çekilir, gündüz dışarıdadır.
	um.hold_here(front + 300.0)
	check(is_equal_approx(s.hold_goal(), front), "gece mevzisi sınırın içinde")
	_night(false)
	check(is_equal_approx(s.hold_goal(), front + 300.0), "gündüz mevzisi liderin gösterdiği yer")
	# "Topla" askeri zombinin başından çeker.
	_night()
	_place(s, front)
	var z := _zombie(front + 100.0)
	z.process_mode = Node.PROCESS_MODE_DISABLED
	um.hold_here(front)
	s.hold_x = front
	check(await _wait(func() -> bool: return s.state == Unit.State.FIGHTING, 3.0), "mevziden ateş eder")
	# Lider uzak yanda: asker dövüşü bırakıp gelir.
	player.global_position.x = 0.0
	um.rally(0.0)
	check(s.escort, "dövüşen asker de toplanır")
	check(await _wait(func() -> bool: return s.global_position.x < front - 150.0, 8.0), "dövüşü bırakıp lidere gelir: %s" % s.global_position.x)
	# Mevzideki asker menzil dışındaki zombiye yürümez (mermisi varken).
	z.health.set_health(z.health.max_health)
	var post := front - 100.0
	um.hold_here(post)
	check(is_equal_approx(s.hold_x, post), "duvardan uzakta mevzi")
	await _wait(func() -> bool: return absf(s.global_position.x - post) <= 5.0, 8.0)
	z.global_position.x = front + 100.0
	await _physics(60)
	check(absf(s.global_position.x - post) <= 5.0, "mevzisini bırakmaz: %s" % s.global_position.x)
	# Emirsiz asker aynı yerde menzile girmek için ilerler (eski davranış).
	s.clear_orders()
	s.defend_x = post
	s.front_x = front
	um._defense_dirty = false
	um.solo_side = 1.0
	check(await _wait(func() -> bool: return s.global_position.x > post + 20.0, 3.0), "emirsiz asker menzile yürür")
	await _close_map()

# --- Emirsiz askerler ve tek asker kuralı ---
func _test_free_soldiers() -> void:
	await _open_map(WALLS)
	var left := um.wall_inner_x(-1.0)
	var right := um.wall_inner_x(1.0)
	var a := _soldier(-100.0)
	var b := _soldier(100.0)
	_night()
	um.assign_defense()
	check(is_equal_approx(a.defend_x, left) and is_equal_approx(b.defend_x, right), "emir yokken iki yana dağılırlar")
	# Biri sağda tutulunca emirsiz kalan sola geçer (tek asker kuralı uygulanmaz).
	_place(a, right - 40.0)
	um.set_escort(a, true)
	um.hold_here(right)
	_zombie(right + 200.0).process_mode = Node.PROCESS_MODE_DISABLED
	um.assign_defense()
	um._update_solo_soldier()
	check(is_equal_approx(b.defend_x, left) and um.solo_side == 0.0, "emirsiz asker boş yanı tutar: %s" % b.defend_x)
	check(is_equal_approx(a.order_x(), right), "emirli askere dokunulmaz")
	# Gündüz duvarın dışında verilen mevzi gece içeri çekilir, o yan yine tutulmuş sayılır.
	a.hold_x = right + 250.0
	um.assign_defense()
	check(is_equal_approx(b.defend_x, left), "dışarıdaki mevzi de kendi yanını tutar: %s" % b.defend_x)
	# İki yanı da tutmayan mevzi: tek emirsiz asker tehdit edilen yana gider.
	a.hold_x = 0.0
	um.assign_defense()
	um._update_solo_soldier()
	check(um.solo_side == 1.0 and is_equal_approx(b.defend_x, right), "tek emirsiz asker saldırılan yana gider")
	# Tek asker emirliyken threatened_side onu oynatmaz.
	b.free()
	a.hold_x = left
	um.solo_side = 0.0
	await _physics(40)
	check(um.solo_side == 0.0 and is_equal_approx(a.order_x(), left), "tek asker emirliyken yan değiştirmez")
	# Liderin peşindeki asker dağılıma girmez.
	var c := _soldier(0.0)
	um.set_escort(c, true)
	um.assign_defense()
	check(is_nan(c.defend_x), "peşindeki askere savunma noktası verilmez")
	await _close_map()

# --- Duvarı aşan zombi ---
func _test_breach() -> void:
	await _open_map(WALLS)
	var left := um.wall_inner_x(-1.0)
	var hq := SettlementBounds.hq_x(get_tree())
	player.global_position.x = -1500.0
	var held := _soldier(left)
	held.hold_x = left
	EventBus.unit_orders_changed.emit()
	_night()
	var z := _zombie(hq + 260.0)
	z.process_mode = Node.PROCESS_MODE_DISABLED
	um._update_intercepts()
	check(held.intercept == null, "öteki yandaki zombi için mevzi bırakılmaz")
	z.process_mode = Node.PROCESS_MODE_INHERIT
	check(await _wait(func() -> bool: return held.intercept == z, 10.0), "zombi Karargâh'a dayanınca gider")
	check(await _wait(func() -> bool: return not is_instance_valid(z) or not Targeting.is_alive(z), 20.0), "Karargâh'taki zombiyi öldürür")
	check(await _wait(func() -> bool: return absf(held.global_position.x - left) <= 5.0, 12.0), "sonra mevzisine döner: %s" % held.global_position.x)
	# Boşta emirsiz asker varsa mevzideki yakın olsa da kalır; peşindeki hiç gitmez.
	var free_one := _soldier(hq + 200.0)
	var follower := _soldier(left + 60.0)
	um.set_escort(follower, true)
	var z2 := _zombie(left + 120.0)
	z2.process_mode = Node.PROCESS_MODE_DISABLED
	for u: Unit in [held, free_one, follower]:
		u.process_mode = Node.PROCESS_MODE_DISABLED
	um._update_intercepts()
	check(free_one.intercept == z2 and held.intercept == null and follower.intercept == null, "önce emirsiz asker gider")
	await _close_map()

# --- Emrin düşmesi ---
func _test_released() -> void:
	await _open_map(WALLS)
	var a := _soldier(0.0)
	var b := _soldier(20.0)
	var c := _soldier(40.0)
	um.rally(0.0)
	um.hold_here(200.0)
	um.set_escort(b, true)
	a.health.take_damage(a.health.max_health * 0.8)
	check(a.injured and not a.has_order(), "yaralananın emri düşer")
	DayNightManager.day += 1
	EventBus.day_started.emit(DayNightManager.day)
	check(not c.is_holding(), "gün doğunca mevzi emri biter")
	check(b.escort and b.state != Unit.State.RESTING, "liderin peşindeki sürer")
	b.health.take_damage(1000.0)
	await _physics()
	check(button.label_text == "Topla", "peşindeki ölünce düğme yeniden Topla")
	await _close_map()

# --- Kayıt ---
func _test_save() -> void:
	await _open_map(WALLS)
	var a := _soldier(0.0)
	_soldier(20.0)
	um.set_escort(a, true)
	um.hold_here(-200.0)
	um.set_escort(um.get_units(S)[1], true)
	var data: Dictionary = JSON.parse_string(JSON.stringify(um.get_save_data()))
	um.load_save_data(data)
	await _physics()
	var list := um.get_units(S)
	check(list.size() == 2 and is_equal_approx(list[0].hold_x, -200.0) and not list[0].escort, "mevzi kayıttan döner")
	check(list[1].escort and not list[1].is_holding() and button.label_text == "Burada tut", "peşindeki kayıttan döner, düğme uyar")
	for u: Dictionary in data["units"]:
		u.erase("escort")
		u.erase("hold")
		u.erase("hold_x")
	um.load_save_data(data)
	await _physics()
	check(um.get_units(S).all(func(u: Unit) -> bool: return not u.has_order()) and button.label_text == "Topla", "eski kayıt emirsiz açılır")
	await _close_map()
