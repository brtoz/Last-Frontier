extends Node
## Z. Denge testleri. Çalıştır: tools/test.sh
## 1. Değiştirilen denge değerleri veriden okunur (sabit kod yok).
## 2. Dalga eğrisi hedef aralıkta (gün başına sayı tablosu).
## 3. Düzeltilen birlik davranışı hataları: gece duvar dışında kalma, yaralının yavaş çekilmesi,
##    tehlikedeki hastane yatağı, Spitter'ın askerden uzun menzili.

const UM_SCENE := preload("res://scenes/systems/unit_manager.tscn")
const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WALKER := preload("res://data/zombies/walker.tres")
const SPITTER := preload("res://data/zombies/spitter.tres")
const DENEK0 := preload("res://data/zombies/denek0.tres")
const UNIT_STATS := preload("res://data/units/unit_stats.tres")
const UNIT_SETUP := preload("res://data/units/unit_setup.tres")
const WAVES := preload("res://data/zombies/wave_config.tres")

const W := Const.ROLE_WORKER

## Gün → [en az, en çok] dalga boyu (bölüm, botun o gün tipik olarak ulaştığı bölüm). İlk 6 gün Z'den
## önceki eğriyle aynı kalır. Z eğriyi değiştirmedi (kolaylaşma Denek 0 ve davranış düzeltmelerinden);
## geç günlerin aralığı eğrinin kaymasını yakalar.
## KARARLAR 77: dalga günde 1,5 zombi büyür (önce 2).
const WAVE_TABLE := {
	1: [2, 2], 2: [8, 8], 3: [10, 10], 4: [11, 11], 5: [13, 13], 6: [18, 18],
	7: [21, 25], 8: [22, 26], 9: [25, 29], 10: [27, 31], 11: [30, 34], 12: [32, 36],
}
const WAVE_CHAPTERS := {1: 1, 2: 3, 3: 3, 4: 3, 5: 3, 6: 7, 7: 10, 8: 10, 9: 10, 10: 10, 11: 10, 12: 10}

var failures := 0
var _ground: StaticBody2D

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (denge): ", msg)

func run() -> int:
	DayNightManager.running = false
	DayNightManager.reset()
	DayNightManager.running = false
	JobBoard.reset()
	ResourceManager.reset()
	await get_tree().process_frame
	_ground = _make_ground()
	_test_data()
	_test_wave_curve()
	await _test_dusk_return()
	await _test_injured_outside_speed()
	await _test_care_point_danger()
	_ground.queue_free()
	JobBoard.reset()
	DayNightManager.reset()
	ResourceManager.reset()
	return failures

# --- Yardımcılar ---
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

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

func _make_manager() -> UnitManager:
	var um := UM_SCENE.instantiate() as UnitManager
	um.spawn_start_units = false
	um.unit_container = self
	var setup := (um.setup as UnitSetup).duplicate() as UnitSetup
	setup.home_spread = 0.0
	um.setup = setup
	add_child(um)
	return um

func _free_manager(um: UnitManager) -> void:
	for u: Unit in um.get_units():
		u.remove_silently()
	um.queue_free()
	JobBoard.reset()
	await _frames(2)

func _make_zombie(x: float) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var st := WALKER.duplicate() as ZombieStats
	st.move_speed = 0.0
	st.damage = 0.0
	z.stats = st
	z.settlement_x = x
	z.spawn_x = x
	z.position = Vector2(x, 0)
	add_child(z)
	return z

# --- 1. Veri ---
func _test_data() -> void:
	# Spitter askerden kısa menzilli olmalı: yoksa duvarın arkasındaki askeri vurur, asker ona ulaşamaz.
	check(SPITTER.attack_range < UNIT_STATS.attack_range,
		"Spitter menzili (%.0f) asker menzilinden (%.0f) kısa" % [SPITTER.attack_range, UNIT_STATS.attack_range])
	check(SPITTER.hold_distance < SPITTER.attack_range, "Spitter menzilinin içinde durur")
	# Dalga Denek 0'ı verideki değerlerle doğurur (Z: can ve binaya hasar çarpanı veride).
	check(WAVES.denek0_stats == DENEK0, "dalga Denek 0 verisini kullanır")
	var dz := ZOMBIE_SCENE.instantiate() as Zombie
	dz.stats = DENEK0
	dz.position = Vector2(5000, 0)
	add_child(dz)
	check(is_equal_approx(dz.health.max_health, DENEK0.max_health), "Denek 0 canı veriden")
	check(is_equal_approx(dz.attack.building_multiplier, DENEK0.building_damage_mult), "Denek 0 bina çarpanı veriden")
	check(DENEK0.max_health < 1500.0 and DENEK0.building_damage_mult < 3.0, "Denek 0 Z'nin yumuşattığı değerlerde")
	dz.queue_free()
	# Birlikler değerleri yüklenen veriden okur.
	var um := _make_manager()
	check(um.unit_stats.dusk_return_margin == UNIT_STATS.dusk_return_margin, "dusk_return_margin veriden")
	check(um.setup.care_danger_radius == UNIT_SETUP.care_danger_radius and UNIT_SETUP.care_danger_radius > 0.0,
		"care_danger_radius veriden")
	um.queue_free()

# --- 2. Dalga eğrisi ---
func _test_wave_curve() -> void:
	var rows: Array[String] = []
	for day: int in WAVE_CHAPTERS:
		var ch: int = WAVE_CHAPTERS[day]
		var n := WAVES.wave_size(day, ch)
		rows.append("%d:%d" % [day, n])
		if WAVE_TABLE.has(day):
			var r: Array = WAVE_TABLE[day]
			check(n >= int(r[0]) and n <= int(r[1]), "gün %d dalgası %d, beklenen %s" % [day, n, str(r)])
	print("  dalga eğrisi (gün:sayı) ", " ".join(rows))
	# Dalga hep büyür ve final en büyük gece kalır (KARARLAR 37).
	var prev := 0
	for day in range(1, 31):
		var n := WAVES.wave_size(day, 10)
		check(n >= prev, "dalga %d. günde küçülmedi" % day)
		check(n < WAVES.final_count, "normal dalga (%d. gün %d) finalden küçük" % [day, n])
		prev = n

# --- 3a. Gece bastırmadan dönüş ---
func _test_dusk_return() -> void:
	var um := _make_manager()
	var w := um.spawn_unit(W, Vector2(1500, 0))
	var far := Node2D.new()
	far.position = Vector2(1600, 0)
	add_child(far)
	var job := Job.new(Job.Type.CLEAR, far, 1000.0)
	JobBoard.post(job)
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0
	await _frames(20)
	check(w.job == job, "gündüzün başında uzak işi alır")
	# Gündüzün sonu: dönüş süresi + pay kalmadı → işi bırakır, merkeze yönelir.
	var st := um.unit_stats
	var travel := 1500.0 / (st.move_speed * st.outside_speed_mult) * DayNightManager.time_scale
	DayNightManager.phase_time = DayNightManager.day_length - travel - st.dusk_return_margin * 0.5
	await _frames(20)
	check(w.job == null, "gün biterken uzak işi bıraktı")
	check(w.state == Unit.State.RETURNING and w.velocity.x < 0.0, "merkeze dönüyor")
	check(not job.is_done and job.worker == null, "iş panoda kaldı")
	# Duvar içindeki iş gün sonunda da yapılır.
	var near := Node2D.new()
	near.position = Vector2(100, 0)
	add_child(near)
	var job2 := Job.new(Job.Type.BUILD, near, 1000.0)
	JobBoard.post(job2)
	w.global_position.x = 90.0
	await _frames(20)
	check(w.job == job2, "duvar içindeki işi gün sonunda da alır")
	DayNightManager.phase_time = 0.0
	far.queue_free()
	near.queue_free()
	await _free_manager(um)

# --- 3b. Yaralı duvar dışında hızlı çekilir ---
func _test_injured_outside_speed() -> void:
	var um := _make_manager()
	var u := um.spawn_unit(W, Vector2(1500, 0))
	await _frames(2)
	u.health.take_damage(u.health.max_health * (1.0 - u.stats.injury_ratio) + 1.0)
	await _frames(5)
	check(u.injured, "yaralandı")
	var st := um.unit_stats
	check(absf(u.velocity.x) >= st.move_speed * st.outside_speed_mult - 0.1,
		"duvar dışında yaralı hızlı çekiliyor (%.0f)" % u.velocity.x)
	u.global_position.x = 100.0
	await _frames(3)
	check(absf(u.velocity.x) <= st.move_speed + 0.1, "duvar içinde normal hız")
	await _free_manager(um)

# --- 3c. Tehlikedeki hastane yatağı ---
func _test_care_point_danger() -> void:
	var um := _make_manager()
	var hosp := Node2D.new()
	hosp.position = Vector2(270, 0)
	hosp.add_to_group(um.setup.hospital_group)
	var bed := Marker2D.new()
	bed.name = "BedPoint"
	bed.position = Vector2(12, 0)
	hosp.add_child(bed)
	add_child(hosp)
	var u := um.spawn_unit(W, Vector2(0, 0))
	await _frames(2)
	u.health.take_damage(u.health.max_health * (1.0 - u.stats.injury_ratio) + 1.0)
	await _frames(2)
	check(is_equal_approx(um.care_x(u), 282.0), "zombi yokken yaralı Hastane yatağına gider")
	var z := _make_zombie(282.0 + um.setup.care_danger_radius - 20.0)
	await _frames(40)  # önbellek süresi dolsun
	check(is_equal_approx(um.care_x(u), um.setup.settlement_x), "zombi yatağa yakınken merkeze çekilir")
	z.queue_free()
	await _frames(40)
	check(is_equal_approx(um.care_x(u), 282.0), "tehlike geçince yatağa döner")
	hosp.queue_free()
	await _free_manager(um)
