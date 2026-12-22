extends Node
## C. Zombiler ve Dalgalar testleri. Çalıştır: tools/test.sh
## Hedef kukla (duvar) test içinde kurulur; test haritasına hile eklenmez.

const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")
const WALKER := preload("res://data/zombies/walker.tres")
const RUNNER := preload("res://data/zombies/runner.tres")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (zombi): ", msg)

func run() -> int:
	DayNightManager.running = false
	# DayNightManager açılışta day_started'ı ertelenmiş yayar; zombiler çekilmesin diye bekle.
	await get_tree().process_frame
	await get_tree().process_frame
	_test_wave_scaling()
	_test_attack_component()
	await _test_wall_attack()
	await _test_player_target()
	await _test_death()
	await _test_wave_cleared()
	await _test_retreat()
	DayNightManager.reset()
	return failures

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	# Yük altında bir karede birden çok fizik adımı atılır; `_process`te yapılan doğumlar da işlensin.
	for i in 2:
		await get_tree().process_frame

func _make_ground() -> StaticBody2D:
	var ground := StaticBody2D.new()
	ground.collision_layer = Const.layer_bit(Const.LAYER_WORLD)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8000, 64)
	cs.shape = rect
	cs.position = Vector2(0, 32)
	ground.add_child(cs)
	add_child(ground)
	return ground

## Hedef kukla: buildings grubunda, katman 5'te, canlı bir duvar.
func _make_wall(x: float, hp: float) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = Const.layer_bit(Const.LAYER_BUILDINGS)
	wall.add_to_group(Const.GROUP_BUILDINGS)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 48)
	cs.shape = rect
	cs.position = Vector2(0, -24)
	wall.add_child(cs)
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = hp
	wall.add_child(hc)
	wall.position = Vector2(x, 0)
	add_child(wall)
	return wall

func _make_zombie(stats: ZombieStats, x: float, settlement_x: float) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	z.stats = stats
	z.settlement_x = settlement_x
	z.spawn_x = x
	z.position = Vector2(x, 0)
	add_child(z)
	return z

func _test_wave_scaling() -> void:
	var cfg: WaveConfig = load("res://data/zombies/wave_config.tres")
	check(cfg.wave_size(2) > cfg.wave_size(1), "dalga boyutu gün 2 > gün 1")
	check(cfg.wave_size(5) > cfg.wave_size(2), "dalga boyutu gün 5 > gün 2")
	check(cfg.wave_size(1000) == cfg.max_count, "dalga boyutu üst sınırda kalır")
	check(cfg.runner_count(1) == 0, "gün 1'de Runner yok")
	check(cfg.runner_ratio(6) > cfg.runner_ratio(2), "Runner oranı günle artar")
	check(cfg.runner_count(6) > 0, "gün 6'da Runner var")
	# Zorluk can artırarak yükselmez (GDD 4.3): türün canı güne bağlı değil.
	check(cfg.walker_stats.max_health == WALKER.max_health, "Walker canı sabit")
	check(RUNNER.move_speed > WALKER.move_speed, "Runner Walker'dan hızlı")
	check(RUNNER.max_health < WALKER.max_health, "Runner canı düşük")
	check(WALKER.attack_cooldown > RUNNER.attack_cooldown, "Walker saldırı hızı düşük")

func _test_attack_component() -> void:
	var attacker := Node2D.new()
	var ac := AttackComponent.new()
	ac.configure(5.0, 20.0, 1.0)
	attacker.add_child(ac)
	add_child(attacker)
	var dummy := Node2D.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 12.0
	dummy.add_child(hc)
	dummy.position = Vector2(50, 0)
	add_child(dummy)
	check(not ac.try_attack(dummy), "menzil dışında saldırı yok")
	dummy.position = Vector2(15, 0)
	check(ac.try_attack(dummy), "menzilde saldırı")
	check(is_equal_approx(hc.health, 7.0), "saldırı hasar verir")
	check(not ac.try_attack(dummy), "bekleme süresinde saldırı yok")
	ac._physics_process(1.0)
	check(ac.try_attack(dummy), "bekleme bitince saldırı")
	ac.reset_cooldown()
	ac.try_attack(dummy)
	check(hc.is_dead, "kukla öldü")
	ac.reset_cooldown()
	check(not ac.try_attack(dummy), "ölü hedefe saldırı yok")
	check(Targeting.nearest_in_groups(get_tree(), [&"__yok__"], Vector2.ZERO) == null, "boş grupta hedef yok")
	attacker.queue_free()
	dummy.queue_free()

func _test_wall_attack() -> void:
	var ground := _make_ground()
	var wall := _make_wall(40.0, 1000.0)
	var z := _make_zombie(RUNNER, 0.0, 500.0)
	await _frames(90)
	var hc := HealthComponent.of(wall)
	check(hc.health < hc.max_health, "zombi duvara hasar verdi")
	check(z.state == Zombie.State.ATTACK and z.target == wall, "zombi ATTACK durumunda, hedef duvar")
	check(z.global_position.x < wall.global_position.x, "zombi duvardan geçmedi")
	# Duvar yıkılınca yürümeye devam eder.
	hc.take_damage(10000.0)
	await _frames(5)
	check(z.state == Zombie.State.WALK, "duvar yıkılınca WALK")
	z.queue_free()
	wall.queue_free()
	ground.queue_free()
	await _frames(1)

## Menzildeki oyuncu/birlik: zombi yerleşime yürümeyi bırakıp ona saldırır.
func _test_player_target() -> void:
	var ground := _make_ground()
	var dummy := Node2D.new()
	dummy.add_to_group(Const.GROUP_UNITS)
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 1000.0
	dummy.add_child(hc)
	dummy.position = Vector2(-40, 0)  # yerleşimin (x=500) TERS yönünde, algı menzilinde
	add_child(dummy)
	var z := _make_zombie(WALKER, 0.0, 500.0)
	await _frames(90)
	check(hc.health < hc.max_health, "zombi menzildeki birliğe saldırdı")
	check(z.target == dummy, "hedef birlik")
	hc.take_damage(10000.0)
	await _frames(3)
	check(z.target == null and z.state == Zombie.State.WALK, "birlik ölünce yerleşime yürür")
	z.queue_free()
	dummy.queue_free()
	ground.queue_free()
	await _frames(1)

func _test_death() -> void:
	var z := _make_zombie(WALKER, 0.0, 0.0)
	await _frames(1)
	var got := [null]
	var on_died := func(n: Node) -> void: got[0] = n
	EventBus.zombie_died.connect(on_died)
	check(z.is_in_group(Const.GROUP_ZOMBIES), "zombies grubunda")
	HealthComponent.of(z).take_damage(10000.0, self)
	check(got[0] == z, "ölünce zombie_died yayıldı")
	check(z.state == Zombie.State.DEAD, "DEAD durumu")
	check(not z.is_in_group(Const.GROUP_ZOMBIES), "ölü zombi gruptan çıktı")
	await get_tree().create_timer(WALKER.death_linger_sec + 0.2).timeout
	check(not is_instance_valid(z), "ölü zombi silindi")
	EventBus.zombie_died.disconnect(on_died)

func _test_wave_cleared() -> void:
	var wm := WAVE_SCENE.instantiate() as WaveManager
	wm.spawn_points = [Vector2(-300, 0), Vector2(300, 0)]
	wm.enemy_container = self
	add_child(wm)
	var started := [-1, -1]
	var cleared := [-1]
	var on_started := func(d: int, c: int) -> void:
		started[0] = d
		started[1] = c
	var on_cleared := func(d: int) -> void: cleared[0] = d
	EventBus.wave_started.connect(on_started)
	EventBus.wave_cleared.connect(on_cleared)
	var day := 3
	wm.start_wave(day, 0.1)
	check(started[0] == day and started[1] == wm.wave_size_for_day(day), "wave_started(gün, sayı)")
	await _frames(30)
	var zs := get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES)
	check(wm.spawned_count == wm.wave_size_for_day(day), "tüm dalga doğdu")
	check(zs.size() == wm.spawned_count, "doğan zombiler gruptaki sayıyla aynı")
	var left := 0
	for z in zs:
		if (z as Node2D).global_position.x < 0.0:
			left += 1
	check(left > 0 and left < zs.size(), "iki doğum noktası da kullanıldı")
	check(cleared[0] == -1, "zombiler yaşarken wave_cleared yok")
	for z in zs:
		HealthComponent.of(z).take_damage(10000.0)
	await get_tree().create_timer(RUNNER.death_linger_sec + 0.3).timeout
	check(cleared[0] == day, "hepsi ölünce wave_cleared(gün)")
	EventBus.wave_started.disconnect(on_started)
	EventBus.wave_cleared.disconnect(on_cleared)
	wm.queue_free()
	await _frames(1)

func _test_retreat() -> void:
	var wm := WAVE_SCENE.instantiate() as WaveManager
	wm.spawn_points = [Vector2(-100, 0)]
	wm.enemy_container = self
	add_child(wm)
	var cleared := [false]
	var on_cleared := func(_d: int) -> void: cleared[0] = true
	EventBus.wave_cleared.connect(on_cleared)
	var died := [0]
	var on_died := func(_n: Node) -> void: died[0] += 1
	EventBus.zombie_died.connect(on_died)
	wm.start_wave(1, 1000.0)  # ilk zombi hemen, gerisi çok sonra
	await _frames(2)
	var zs := get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES)
	check(zs.size() == 1, "yavaş dalgada tek zombi doğdu")
	var z := zs[0] as Zombie
	z.global_position.x = -96.0
	EventBus.day_started.emit(2)
	await _frames(2)
	check(not wm.wave_active, "gün doğunca dalga biter")
	check(not is_instance_valid(z) or z.state == Zombie.State.RETREAT, "gün doğunca zombi çekilir")
	await _frames(60)
	check(not is_instance_valid(z), "çekilen zombi kenarda silinir")
	check(died[0] == 0, "çekilen zombi zombie_died yaymaz")
	check(not cleared[0], "çekilmede wave_cleared yayılmaz")
	check(wm.spawned_count == 1, "gün doğunca kalan doğumlar iptal")
	EventBus.wave_cleared.disconnect(on_cleared)
	EventBus.zombie_died.disconnect(on_died)
	wm.queue_free()
