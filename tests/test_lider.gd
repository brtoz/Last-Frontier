extends Node
## Liderin silahı (Aşama 1a, KARARLAR 80): yalnız dururken ateş, 18 mermi, 6'lık şarjör, Karargâh yanında
## mermi ve can dolumu, gösterge, kayıt; duvar arkasında ilk gece ve gündüz karşılaşması.

const PLAYER := preload("res://scenes/player/player.tscn")
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const HUD := preload("res://scenes/ui/hud.tscn")
const MAP := "res://scenes/world/test_map.tscn"
const POINT := preload("res://scenes/world/encounters/encounter_point.tscn")
const CFG := PlayerGun.CONFIG

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (lider): ", msg)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _wait(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()

func _reset() -> void:
	GameState.reset()
	ResourceManager.reset()
	JobBoard.reset()
	DayNightManager.reset()
	StoryState.reset()
	Input.action_release("move_right")
	Input.action_release("move_left")

func _ground() -> StaticBody2D:
	var g := StaticBody2D.new()
	g.collision_layer = Const.layer_bit(Const.LAYER_WORLD)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20000, 64)
	cs.shape = rect
	cs.position = Vector2(0, 32)
	g.add_child(cs)
	add_child(g)
	return g

func _player(x := 0.0) -> Player:
	var p := PLAYER.instantiate() as Player
	p.use_spawn_marker = false
	p.position = Vector2(x, 0)
	add_child(p)
	return p

## Kıpırdamayan hedef: zombi grubunda, canı yüksek.
func _dummy(x: float, hp := 1000.0) -> Node2D:
	var z := Node2D.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = hp
	z.add_child(hc)
	z.position = Vector2(x, 0)
	z.add_to_group(Const.GROUP_ZOMBIES)
	add_child(z)
	return z

func _hp(n: Node) -> float:
	return HealthComponent.of(n).health

# --- Ateş kuralı, şarjör, mermi ---
func _test_fire_rule() -> void:
	var p := _player()
	p.bounds_left = -100000.0
	p.bounds_right = 100000.0
	var stock := ResourceManager.get_amount(Const.RES_AMMO)
	check(p.gun.total() == 18 and p.gun.magazine == 6, "lider 6'lık şarjör ve toplam 18 mermiyle başlar")
	check(is_equal_approx(p.gun._attack.damage, CFG.damage) and CFG.damage < (load("res://data/units/unit_stats.tres") as UnitStats).damage, "hasarı askerden düşük")
	# Yürürken: zombi sürekli menzilde ama atış yok.
	var z := _dummy(60.0)
	Input.action_press("move_right")
	for i in 90:
		z.global_position.x = p.global_position.x + 60.0
		await get_tree().physics_frame
	check(p.global_position.x > 100.0 and _hp(z) == 1000.0 and p.target == null, "yürürken ateş etmez")
	p.run_input_override = 1
	for i in 60:
		z.global_position.x = p.global_position.x + 60.0
		await get_tree().physics_frame
	check(p.is_running and _hp(z) == 1000.0, "koşarken ateş etmez")
	p.run_input_override = 0
	# Durunca: nişan süresi, sonra kendiliğinden ateş; geride kalana döner.
	Input.action_release("move_right")
	z.global_position.x = p.global_position.x - 60.0
	await _frames(int(CFG.aim_time * 60.0) - 3)
	check(_hp(z) == 1000.0, "durur durmaz değil, nişan süresinden sonra ateş eder")
	await _frames(8)
	check(is_equal_approx(_hp(z), 1000.0 - CFG.damage), "durunca kendiliğinden ateş eder (%.0f)" % _hp(z))
	check(p.target == z and VisualComponent.of(p).facing() < 0.0, "lider hedefe döner")
	check(p.gun.magazine == 5 and p.gun.total() == 17, "atış bir mermi harcar")
	check(ResourceManager.get_amount(Const.RES_AMMO) == stock, "stoktaki mermi harcanmaz")
	check(p.gun.is_gauge_visible(), "ateş ederken şarjör göstergesi görünür")
	check(VisualComponent.of(p).current_anim == &"interact", "atışta kolunu uzatır")
	# Yeniden yürüyünce ateş kesilir.
	Input.action_press("move_right")
	await _frames(2)
	var before := _hp(z)
	for i in 60:
		z.global_position.x = p.global_position.x + 60.0
		await get_tree().physics_frame
	check(_hp(z) == before and p.target == null, "yürüyünce ateş kesilir")
	Input.action_release("move_right")
	# Şarjör: 6 atış, 1,5 sn dolum, 18 atıştan sonra biter.
	p.gun.fill()
	p.gun._attack.reset_cooldown()
	z.global_position.x = p.global_position.x + 60.0
	HealthComponent.of(z).set_health(1000.0)
	check(await _wait(func() -> bool: return p.gun.is_reloading(), 6.0), "şarjör bitince doldurur")
	check(is_equal_approx(_hp(z), 1000.0 - 6.0 * CFG.damage) and p.gun.magazine == 0, "şarjör 6 atış sürer")
	await _frames(80)
	check(is_equal_approx(_hp(z), 1000.0 - 6.0 * CFG.damage), "doldururken ateş yok")
	await _frames(14)
	check(not p.gun.is_reloading() and p.gun.total() >= 11 and p.gun.magazine >= 5, "1,5 saniyede dolar (%d)" % p.gun.magazine)
	check(await _wait(func() -> bool: return p.gun.total() == 0, 20.0), "mermi biter")
	await _frames(120)
	check(is_equal_approx(_hp(z), 1000.0 - 18.0 * CFG.damage), "18 mermi bitince ateş kesilir")
	# Menzil dışı ve hedef korunması.
	p.gun.fill()
	z.global_position.x = p.global_position.x + CFG.attack_range + 5.0
	await _frames(60)
	check(p.gun.total() == 18 and p.target == null, "menzil dışındaki zombiye ateş etmez")
	z.global_position.x = p.global_position.x + 90.0
	await _frames(30)
	var near := _dummy(p.global_position.x - 80.0)
	await _frames(20)
	check(p.target == z, "biraz daha yakını çıkınca hedef değişmez")
	near.global_position.x = p.global_position.x - 20.0
	await _frames(20)
	check(p.target == near, "belirgin yakına gelene döner")
	near.free()
	await _frames(1)
	check(p.target == z, "hedef silinince yenisi bulunur")
	# Ölü lider ateş etmez.
	p.health.take_damage(10000.0)
	var left := p.gun.total()
	await _frames(90)
	check(p.gun.total() == left and p.target == null, "ölü lider ateş etmez")
	GameState.reset()
	z.free()
	p.free()

# --- Kayıt ---
func _test_save() -> void:
	var p := _player(500.0)
	p.gun.set_ammo(2, 5)
	var data: Dictionary = JSON.parse_string(JSON.stringify(p.get_save_data()))
	p.gun.fill()
	p.load_save_data(data)
	check(p.gun.magazine == 2 and p.gun.reserve == 5, "mermi kayıttan geri gelir")
	data.erase("gun")
	p.load_save_data(data)
	check(p.gun.magazine == 6 and p.gun.total() == 18, "eski kayıtta mermi dolu başlar")
	p.load_save_data({"gun": {"magazine": 99, "reserve": 99}})
	check(p.gun.magazine == 6 and p.gun.total() == 18, "bozuk kayıt sınırı aşamaz")
	p.load_save_data({"gun": {"magazine": 0, "reserve": 4}})
	check(await _wait(func() -> bool: return p.gun.magazine == 4, 2.0), "boş şarjörle açılan kayıt yedekten doldurur")
	p.free()

# --- HUD ---
func _test_hud() -> void:
	var p := _player(500.0)
	p.gun.set_ammo(6, 9)
	var h := HUD.instantiate() as Hud
	add_child(h)
	check(h.ammo_text() == "15", "HUD açılışta liderin mermisini okur (%s)" % h.ammo_text())
	p.gun.set_ammo(1, 0)
	check(h.ammo_text() == "1", "HUD mermiyi izler")
	p.gun.set_ammo(0, 0)
	var said := h._notices.any(func(n: Dictionary) -> bool: return (n.label as Label).text.contains("Mermin bitti"))
	check(h.ammo_text() == "0" and said, "mermi bitince bildirim çıkar")
	h.free()
	p.free()

# --- Harita: dolum ve ilk gece ---
func _map() -> Node:
	_reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	return map

func _test_refill() -> void:
	var map := await _map()
	var p := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	var site := map.get_node("BuildSites/Headquarters") as BuildSite
	var hq := site.global_position.x
	p.global_position.x = hq
	p.health.set_health(50.0)
	p.gun.set_ammo(0, 0)
	p.gun._calm_time = 0.0
	await _frames(240)
	check(p.gun.total() == 0 and p.health.health == 50.0, "kurulmamış Karargâh doldurmaz")
	site._spawn_building(-1.0, {}, 1)
	p.global_position.x = hq + CFG.refill_radius + 30.0
	await _frames(60)
	check(p.gun.total() == 0 and p.health.health == 50.0, "Karargâh'tan uzakta dolmaz")
	p.global_position.x = hq + 40.0
	var stock := ResourceManager.get_amount(Const.RES_AMMO)
	p.health.take_damage(1.0)
	await _frames(120)
	check(p.gun.total() == 0 and p.health.health == 49.0, "çatışmadan hemen sonra dolmaz")
	check(await _wait(func() -> bool: return p.gun.total() == 18 and p.gun.magazine == 6, 12.0), "Karargâh'ın yanında mermi dolar (%d)" % p.gun.total())
	check(await _wait(func() -> bool: return p.health.health >= p.health.max_health, 12.0), "Karargâh'ın yanında can dolar")
	check(ResourceManager.get_amount(Const.RES_AMMO) == stock, "dolum bedava")
	# Yıkılan Karargâh doldurmaz.
	p.gun.set_ammo(0, 0)
	site.building.health.take_damage(1.0e6)
	check(GameState.is_game_over and get_tree().paused, "Karargâh yıkılınca oyun biter")
	GameState.reset()
	get_tree().paused = false
	await _frames(60)
	check(p.gun.total() == 0, "yıkık Karargâh doldurmaz")
	map.free()
	await _frames(2)

## İlk gecenin iki yürüyücüsü tek duvara gelir; arkasında duran lider can kaybetmeden ikisini de öldürür.
func _test_first_night() -> void:
	var map := await _map()
	for nm in ["Headquarters", "WallNearLeft", "WallNearRight"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	var p := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	var wall := (map.get_node("BuildSites/WallNearLeft") as BuildSite).building
	p.global_position.x = wall.global_position.x + 40.0
	var wm := map.get_node("Systems/WaveManager") as WaveManager
	var zs: Array = []
	for i in 2:
		var z := ZOMBIE.instantiate() as Zombie
		z.stats = wm.config.walker_stats
		z.position = Vector2(wall.global_position.x - 200.0 - i * 60.0, 0)
		map.add_child(z)
		zs.append(z)
	var alive := func() -> int: return zs.filter(func(z: Variant) -> bool: return Targeting.is_alive(z)).size()
	var old_scale := Engine.time_scale
	Engine.time_scale = 4.0
	var t := 0.0
	while alive.call() > 0 and t < 60.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Engine.time_scale = old_scale
	print("  ilk gece: iki yürüyücü %.0f sn'de öldü; kalan mermi %d, can %.0f, duvar %.0f/%.0f" % [t, p.gun.total(),
			p.health.health, wall.health.health, wall.health.max_health])
	check(alive.call() == 0, "duvarın arkasında duran lider iki yürüyücüyü öldürür")
	check(p.health.health == p.health.max_health, "lider can kaybetmez")
	map.free()
	await _frames(2)

## Gündüz karşılaşması: duran lider tehlike 1 grubunu yener, tehlike 3 grubu tek başına yenemez.
func _test_encounters() -> void:
	var results: Array = []
	for danger in [1, 2, 3]:
		_reset()
		var g := _ground()
		var pt := POINT.instantiate() as EncounterPoint
		pt.encounter_id = "test_lider_%d" % danger
		pt.danger_override = danger
		pt._rng.seed = 1
		pt.position = Vector2(3000, 0)
		add_child(pt)
		var p := _player(2850.0)
		p.bounds_left = -100000.0
		p.bounds_right = 100000.0
		await _frames(3)
		var size := pt.zombies.size()
		var alive := func() -> int: return pt.zombies.filter(func(z: Variant) -> bool: return Targeting.is_alive(z)).size()
		p.global_position.x = 2905.0
		var old_scale := Engine.time_scale
		Engine.time_scale = 4.0
		var t := 0.0
		while alive.call() > 0 and not p.is_dead and p.gun.total() > 0 and t < 90.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		Engine.time_scale = old_scale
		print("  karşılaşma tehlike %d: %d/%d zombi kaldı, %.0f sn, can %.0f, mermi %d" % [danger, alive.call(), size, t, p.health.health, p.gun.total()])
		results.append([alive.call(), size, p.health.health])
		p.free()
		pt.free()
		g.free()
		await _frames(2)
	check(results[0][0] < results[0][1], "tehlike 1'de lider en az bir zombi öldürür")
	check(results[2][0] > 0, "tehlike 3 grubunu lider ayakta durarak temizleyemez")

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	_reset()
	var g := _ground()
	await _test_fire_rule()
	await _test_save()
	_test_hud()
	g.free()
	await _test_refill()
	await _test_first_night()
	await _test_encounters()
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	_reset()
	return failures
