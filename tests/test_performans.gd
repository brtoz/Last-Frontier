extends Node
## T (Performans) testleri: hedef önbelleği eşdeğerliği, düşük frekanslı hedef arama, nesne havuzu,
## kalite yardımcısı ve ölçüm sahnesinin kısa koşusu.

const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WALKER := preload("res://data/zombies/walker.tres")
const UNIT_MANAGER_SCENE := preload("res://scenes/systems/unit_manager.tscn")
const G_A := &"perf_test_a"
const G_B := &"perf_test_b"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (performans): ", msg)

func run() -> int:
	await _test_index_equivalence()
	await _test_zombie_retarget()
	await _test_soldier_retarget()
	await _test_pool()
	_test_quality()
	await _test_bench()
	return failures

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _make_target(group: StringName, x: float, hp := 100.0) -> Node2D:
	var u := Node2D.new()
	u.add_to_group(group)
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = hp
	u.add_child(hc)
	u.position = Vector2(x, 0)
	add_child(u)
	return u

# --- Hedef önbelleği ---
func _test_index_equivalence() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var nodes: Array[Node2D] = []
	for i in 40:
		nodes.append(_make_target(G_A if i % 3 else G_B, rng.randf_range(-800.0, 800.0)))
	# Eşit uzaklık: grup sırasında ilk gelen kazanmalı.
	nodes.append(_make_target(G_A, 1000.0))
	nodes.append(_make_target(G_A, 1000.0))
	nodes.append(_make_target(G_B, 1200.0))
	await get_tree().process_frame
	var groups: Array[StringName] = [G_A, G_B]
	var same := true
	TargetIndex.invalidate()
	for q in 300:
		var from := Vector2(rng.randf_range(-1300.0, 1300.0), 0)
		var maxd := rng.randf_range(10.0, 600.0) if q % 4 else INF
		var ex: Node = nodes[q % nodes.size()] if q % 5 == 0 else null
		var a := TargetIndex.nearest_in_groups(get_tree(), groups, from, maxd, ex)
		var b := Targeting.nearest_in_groups(get_tree(), groups, from, maxd, true, ex)
		if a != b:
			same = false
	check(same, "TargetIndex, Targeting.nearest_in_groups ile aynı sonucu verir (300 rastgele sorgu)")
	check(TargetIndex.nearest_in_groups(get_tree(), groups, Vector2(1100, 0), 150.0) == nodes[40], "eşit uzaklıkta ilk düğüm")
	check(TargetIndex.nearest_in_groups(get_tree(), [&"__yok__"], Vector2.ZERO) == null, "boş grupta hedef yok")
	# Aynı karede ölen aday atlanır.
	var near := TargetIndex.nearest_in_groups(get_tree(), groups, Vector2(1000, 0), 50.0)
	HealthComponent.of(near).take_damage(1000.0)
	var next := TargetIndex.nearest_in_groups(get_tree(), groups, Vector2(1000, 0), 50.0)
	check(next != near and next == nodes[41], "aynı karede ölen hedef atlanır")
	TargetIndex.enabled = false
	check(TargetIndex.nearest_in_groups(get_tree(), groups, Vector2(1000, 0), 50.0) == nodes[41], "kapalıyken Targeting'e düşer")
	TargetIndex.enabled = true
	for n in nodes:
		n.queue_free()
	await get_tree().process_frame

# --- Düşük frekanslı hedef arama ---
func _test_zombie_retarget() -> void:
	DayNightManager.reset()
	var far := _make_target(Const.GROUP_UNITS, 60.0)
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	z.stats = WALKER
	z.settlement_x = -500.0
	z.spawn_x = 0.0
	z.position = Vector2(0, 0)
	add_child(z)
	await _frames(3)
	check(z.target == far, "hedefsiz zombi algıdaki birliğe hemen yönelir")
	var close := _make_target(Const.GROUP_UNITS, z.global_position.x - 20.0)
	await _frames(int(ceil(z.retarget_interval * Engine.physics_ticks_per_second)) + 3)
	check(z.target == close, "düşük frekanslı aramayla zombi yine en yakına gider")
	close.queue_free()
	await _frames(2)
	check(z.target == far, "hedef silinince hemen sıradakine geçer")
	HealthComponent.of(far).take_damage(1000.0)
	await _frames(2)
	check(z.target == null or z.target != far, "ölü hedef bırakılır")
	# Karşılaştırma: aralık 0 iken her karede arar (eski davranış).
	z.retarget_interval = 0.0
	var c2 := _make_target(Const.GROUP_UNITS, z.global_position.x + 30.0)
	await _frames(2)
	check(z.target == c2, "aralık 0: her karede arar")
	z.queue_free()
	far.queue_free()
	c2.queue_free()
	await _frames(1)

func _test_soldier_retarget() -> void:
	DayNightManager.reset()
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	ResourceManager.reset()
	ResourceManager.add(Const.RES_AMMO, 100)
	var um := UNIT_MANAGER_SCENE.instantiate()
	um.spawn_start_units = false
	add_child(um)
	await get_tree().process_frame
	var s: Unit = um.spawn_unit(Const.ROLE_SOLDIER, Vector2(0, 0))
	var zfar := _make_target(Const.GROUP_ZOMBIES, 120.0, 10000.0)
	await _frames(3)
	check(s.target == zfar, "asker menzildeki zombiyi hemen hedefler")
	var zclose := _make_target(Const.GROUP_ZOMBIES, -60.0, 10000.0)
	await _frames(int(ceil(s.retarget_interval * Engine.physics_ticks_per_second)) + 3)
	check(s.target == zclose, "asker aralık dolunca daha yakın zombiye geçer")
	zclose.queue_free()
	await _frames(2)
	check(s.target == zfar, "hedef silinince hemen sıradakine geçer")
	zfar.queue_free()
	um.queue_free()
	DayNightManager.reset()
	ResourceManager.reset()
	await _frames(2)

# --- Nesne havuzu ---
func _test_pool() -> void:
	var pool := NodePool.get_pool(self, &"perf_test_acid", func() -> Node: return AcidProjectile.new(), 2)
	check(NodePool.get_pool(self, &"perf_test_acid", func() -> Node: return null) == pool, "aynı anahtar aynı havuz")
	var a := pool.acquire() as AcidProjectile
	check(a != null and pool.created == 1, "ilk alışta yeni düğüm")
	var victim := _make_target(Const.GROUP_UNITS, 5000.0)
	a.target = victim
	a.damage = 99.0
	a.speed = 1.0
	a.source = victim
	a.global_position = Vector2(123, -45)
	NodePool.release_or_free(a)
	check(pool.idle_count() == 1 and not a.visible and a.process_mode == Node.PROCESS_MODE_DISABLED, "bırakılan düğüm gizli ve işlemsiz")
	var b := pool.acquire() as AcidProjectile
	check(b == a and pool.created == 1, "havuzdan aynı düğüm döner")
	check(b.target == null and b.source == null and is_equal_approx(b.damage, 6.0) and is_equal_approx(b.speed, 260.0), "havuzdan gelen nesne temiz")
	check(b.visible and b.process_mode == Node.PROCESS_MODE_INHERIT, "havuzdan gelen nesne etkin")
	# Hedefi yoksa ilk fizik karesinde havuza döner (silinmez).
	await _frames(2)
	check(is_instance_valid(b) and pool.idle_count() == 1, "işi biten asit topu havuza döner")
	# Kapasite: fazlası silinir.
	var c1 := pool.acquire()
	var c2 := pool.acquire()
	var c3 := pool.acquire()
	pool.release(c1)
	pool.release(c2)
	pool.release(c3)
	check(pool.idle_count() == 2 and c3.is_queued_for_deletion(), "havuz sınırı aşılınca fazlası silinir")
	var loose := Node2D.new()
	add_child(loose)
	NodePool.release_or_free(loose)
	check(loose.is_queued_for_deletion(), "havuzdan olmayan düğüm silinir")
	victim.queue_free()
	pool.queue_free()
	await get_tree().process_frame

# --- Kalite yardımcısı ---
func _test_quality() -> void:
	var old := Settings.quality
	check(not PerfQuality.lights_enabled(0) and PerfQuality.lights_enabled(1) and PerfQuality.lights_enabled(2), "ışıklar düşükte kapalı")
	check(not PerfQuality.shadows_enabled(1) and PerfQuality.shadows_enabled(2), "gölge yalnız yüksekte")
	check(PerfQuality.parallax_layers(0) < PerfQuality.parallax_layers(2), "parallax katmanı seviyeyle artar")
	check(PerfQuality.max_effects(0) < PerfQuality.max_effects(1) and PerfQuality.max_effects(1) < PerfQuality.max_effects(2), "efekt sınırı seviyeyle artar")
	check(PerfQuality.particle_amount(20, 2) == 20 and PerfQuality.particle_amount(20, 0) == 7, "parçacık miktarı ölçeklenir")
	check(PerfQuality.particle_amount(1000, 0) == int(PerfQuality.PROFILES[&"particle_max"][0]), "parçacık üst sınırı")
	check(PerfQuality.particle_amount(1, 0) == 1, "parçacık en az 1")
	check(PerfQuality.low_res_render(0) and not PerfQuality.low_res_render(2), "düşükte düşük çözünürlük çizimi")
	for key in PerfQuality.PROFILES:
		check((PerfQuality.PROFILES[key] as Array).size() == 3, "%s üç seviye" % key)
	check(PerfQuality.estimate_level(2, 2.0) == Settings.Quality.LOW, "2 çekirdek/2 GB → düşük")
	check(PerfQuality.estimate_level(8, 2.0) == Settings.Quality.LOW, "az bellek → düşük")
	check(PerfQuality.estimate_level(6, 4.0) == Settings.Quality.MEDIUM, "6 çekirdek/4 GB → orta")
	check(PerfQuality.estimate_level(8, 8.0) == Settings.Quality.HIGH, "8 çekirdek/8 GB → yüksek")
	check(PerfQuality.estimate_level(8, -1.0) == Settings.Quality.HIGH, "bellek bilinmezse çekirdeğe bakılır")
	check(PerfQuality.estimate_level() in [0, 1, 2], "bu cihazın tahmini geçerli")
	# İlk açılış: dosyada kalite varsa dokunulmaz, yoksa tahmin kurulur.
	var path := "user://perf_test_settings.cfg"
	var cf := ConfigFile.new()
	cf.set_value("video", "quality", 1)
	cf.save(path)
	check(not PerfQuality.ensure_default(path), "kayıtlı kalite varsa tahmin yapılmaz")
	DirAccess.remove_absolute(path)
	check(PerfQuality.ensure_default(path) and Settings.quality == PerfQuality.estimate_level(), "ilk açılışta tahmini seviye")
	# Uygulayıcılar.
	var light := PointLight2D.new()
	light.add_to_group(PerfQuality.GROUP_LIGHTS)
	add_child(light)
	var parts := CPUParticles2D.new()
	parts.amount = 20
	parts.add_to_group(PerfQuality.GROUP_PARTICLES)
	add_child(parts)
	var layer := Node2D.new()
	layer.set_meta(PerfQuality.META_LAYER_INDEX, 3)
	layer.add_to_group(PerfQuality.GROUP_PARALLAX)
	add_child(layer)
	Settings.set_quality(Settings.Quality.LOW)
	PerfQuality.apply_groups(get_tree())
	check(not light.enabled and not light.shadow_enabled, "düşük: ışık kapalı")
	check(parts.amount == 7, "düşük: parçacık azaldı")
	check(not layer.visible, "düşük: ön parallax katmanı gizli")
	Settings.set_quality(Settings.Quality.HIGH)
	PerfQuality.apply_groups(get_tree())
	check(light.enabled and light.shadow_enabled, "yüksek: ışık ve gölge açık")
	check(parts.amount == 20, "yüksek: parçacık temel miktarda")
	check(layer.visible, "yüksek: tüm katmanlar")
	PerfQuality.apply_engine(get_tree(), Settings.Quality.LOW)
	check(Engine.max_physics_steps_per_frame == 4, "düşük: fizik adımı üst sınırı")
	check(get_tree().root.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT, "düşük: düşük çözünürlük çizimi")
	PerfQuality.apply_engine(get_tree(), Settings.Quality.HIGH)
	check(get_tree().root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "yüksek: keskin çizim")
	light.queue_free()
	parts.queue_free()
	layer.queue_free()
	Settings.set_quality(old)
	PerfQuality.apply_engine(get_tree())

# --- Ölçüm sahnesi ---
func _test_bench() -> void:
	var b := (load("res://scenes/bench/bench.tscn") as PackedScene).instantiate() as PerfBench
	b.quit_when_done = false
	b.warmup_sec = 0.3
	b.measure_sec = 1.0
	b.zombie_count = 20
	b.unit_count = 10
	add_child(b)
	var done := [false]
	b.finished.connect(func(_r: Dictionary) -> void: done[0] = true)
	for i in 600:
		if done[0]:
			break
		await get_tree().process_frame
	check(done[0], "ölçüm sahnesi kısa koşuyu bitirir")
	var r := b.result
	check(int(r.get("frames", 0)) > 0 and float(r.get("physics_avg_ms", -1.0)) >= 0.0, "ölçüm kare ve fizik süresi verir")
	check(int(r.get("buildings", 0)) >= 9, "tüm binalar kurulu (%s)" % r.get("buildings"))
	check(int(r.get("units_alive", 0)) >= 10, "birlikler doğdu (%s)" % r.get("units_alive"))
	check(int(r.get("zombies_alive", 0)) >= 20, "zombiler doğdu (%s)" % r.get("zombies_alive"))
	check(not bool(r.get("game_over", true)), "ölçüm sırasında Game Over yok")
	check(int(r.get("nodes_peak", 0)) > 0 and float(r.get("memory_static_mb", 0.0)) > 0.0, "düğüm ve bellek ölçülür")
	b.cleanup()
	b.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES).is_empty(), "temizlikten sonra zombi kalmaz")
