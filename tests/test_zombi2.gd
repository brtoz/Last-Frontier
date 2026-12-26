extends Node
## O. Yeni Zombiler ve Zorluk testleri (Brute, Spitter, Denek 0, final gecesi, ölçekleme). Çalıştır: tools/test.sh

const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")
const WALKER := preload("res://data/zombies/walker.tres")
const RUNNER := preload("res://data/zombies/runner.tres")
const BRUTE := preload("res://data/zombies/brute.tres")
const SPITTER := preload("res://data/zombies/spitter.tres")
const DENEK0 := preload("res://data/zombies/denek0.tres")

var failures := 0
var _ground: StaticBody2D

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (zombi2): ", msg)

func run() -> int:
	DayNightManager.running = false
	await get_tree().process_frame
	await get_tree().process_frame
	StoryState.reset()
	_ground = _make_ground()
	_test_stats()
	_test_scaling()
	_test_encounter_config()
	await _test_brute_building_damage()
	await _test_brute_unit_priority()
	await _test_spitter_hits_behind_wall()
	await _test_spitter_holds_distance()
	await _test_spitter_charges()
	await _test_roaming_spitter_ignores_units()
	await _test_denek0_flag_and_death()
	await _test_roar()
	await _test_final_night()
	_ground.free()
	StoryState.reset()
	DayNightManager.reset()
	return failures

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _make_ground() -> StaticBody2D:
	var g := StaticBody2D.new()
	g.collision_layer = Const.layer_bit(Const.LAYER_WORLD)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8000, 64)
	cs.shape = rect
	cs.position = Vector2(0, 32)
	g.add_child(cs)
	add_child(g)
	return g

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

## Birlik kuklası: units grubunda, canlı, çarpışmasız.
func _make_unit(x: float, hp: float) -> Node2D:
	var u := Node2D.new()
	u.add_to_group(Const.GROUP_UNITS)
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = hp
	u.add_child(hc)
	u.position = Vector2(x, 0)
	add_child(u)
	return u

func _make_zombie(stats: ZombieStats, x: float, settlement_x: float) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	z.stats = stats
	z.settlement_x = settlement_x
	z.spawn_x = x
	z.position = Vector2(x, 0)
	add_child(z)
	return z

func _health(n: Node) -> float:
	return HealthComponent.of(n).health

# --- Veri ---
func _test_stats() -> void:
	check(BRUTE.max_health >= WALKER.max_health * 5.0, "Brute canı çok yüksek")
	check(BRUTE.move_speed < WALKER.move_speed, "Brute yavaş")
	check(BRUTE.building_damage_mult > 2.0, "Brute binalara ağır hasar çarpanı")
	check(BRUTE.unit_detect_range >= 0.0 and BRUTE.unit_detect_range < WALKER.detect_range, "Brute birliklere düşük öncelik")
	check(BRUTE.body_size.y > WALKER.body_size.y, "Brute görseli daha büyük")
	check(SPITTER.ranged and SPITTER.attack_range > 100.0, "Spitter menzilli")
	check(SPITTER.hold_distance < SPITTER.attack_range, "Spitter menzilinin içinde durur")
	check(DENEK0.max_health > BRUTE.max_health and DENEK0.roar_interval > 0.0, "Denek 0 güçlü ve kükrer")
	check(DENEK0.death_flag == &"denek0_olduruldu", "Denek 0 ölüm bayrağı")

func _test_scaling() -> void:
	var cfg: WaveConfig = load("res://data/zombies/wave_config.tres")
	# Tür karışımı gün ve bölümle değişir.
	var c1 := cfg.composition(1, 0)
	check(c1["brute"] == 0 and c1["spitter"] == 0, "gün 1: Brute/Spitter yok")
	var c5 := cfg.composition(5, 0)
	check(c5["brute"] > 0, "gün 5: Brute var")
	check(c5["spitter"] == 0, "gün 5: Spitter henüz yok")
	check(cfg.composition(9, 0)["spitter"] > 0, "gün 9: Spitter var")
	check(cfg.composition(2, 3)["brute"] > 0, "bölüm 3: erken günde bile Brute")
	check(cfg.composition(2, 5)["spitter"] > 0, "bölüm 5: erken günde bile Spitter")
	check(cfg.composition(2, 0)["brute"] == 0, "bölüm 0, gün 2: Brute yok")
	check(cfg.brute_ratio(12, 6) > cfg.brute_ratio(5, 3), "Brute oranı artar")
	# Üst sınır kullanıcının onayladığı 0,18'dir (KARARLAR 121); finalin oranı ayrıdır.
	check(is_equal_approx(cfg.brute_ratio_max, 0.18), "Brute üst sınırı 0,18")
	for d in range(5, 31):
		for ch in range(0, 11):
			check(cfg.brute_ratio(d, ch) <= 0.18 + 0.0001, "gün %d bölüm %d: Brute payı sınırı aşmaz" % [d, ch])
	check(cfg.composition(5, 3)["brute"] == roundi(cfg.wave_size(5, 3) * 0.08), "5. gece sınırdan etkilenmez")
	for d in range(16, 20):
		check(cfg.composition(d, 7)["brute"] == roundi(cfg.wave_size(d, 7) * 0.18), "%d. gece Brute payı 0,18" % d)
	for d in [1, 3, 5, 8, 10, 15, 25]:
		for ch in [0, 3, 6, 10]:
			var c := cfg.composition(d, ch)
			var total := int(c["walker"]) + int(c["runner"]) + int(c["brute"]) + int(c["spitter"])
			check(total == cfg.wave_size(d, ch), "karışım toplamı dalga boyuna eşit (gün %d bölüm %d)" % [d, ch])
			check(int(c["walker"]) >= 0, "Walker sayısı negatif değil (gün %d bölüm %d)" % [d, ch])
	check(cfg.wave_size(5, 6) > cfg.wave_size(5, 0), "bölüm dalga boyunu artırır")
	# 8. günden sonra baskı artar: artış hızlanır.
	var early := cfg.wave_size(8) - cfg.wave_size(7)
	var late := cfg.wave_size(10) - cfg.wave_size(9)
	check(late > early, "8. günden sonra dalga büyümesi hızlanır")
	check(cfg.wave_size(10) > cfg.wave_size(7) + 4, "gün 10 dalgası gün 7'den belirgin büyük")
	# İki yön ve grup sayısı.
	check(cfg.second_side_ratio(10, 6) > cfg.second_side_ratio(1, 0), "zıt yönden geliş oranı artar")
	check(cfg.second_side_ratio(1000, 10) <= cfg.side_ratio_max, "yön oranı üst sınırda kalır")
	check(cfg.group_count(1) == 1 and cfg.group_count(9) > cfg.group_count(1), "dalga içi grup sayısı artar")
	check(cfg.group_count(1000) == cfg.max_groups, "grup sayısı üst sınırda")
	# Zorluk can artırarak yükselmez.
	check(cfg.brute_stats.max_health == BRUTE.max_health and cfg.walker_stats.max_health == WALKER.max_health, "canlar güne bağlı değil")
	# Final.
	var f := cfg.final_composition(20)
	check(f["walker"] > 0 and f["runner"] > 0 and f["brute"] > 0 and f["spitter"] > 0, "final: tüm türler")
	var ftotal := int(f["walker"]) + int(f["runner"]) + int(f["brute"]) + int(f["spitter"])
	check(ftotal == cfg.final_count, "final karışımı toplamı")
	check(cfg.final_count > cfg.wave_size(1000, 10) , "final en büyük dalga")
	# Brute oranı kullanıcının onayladığı 0,12'dir (KARARLAR 67) ve güne bakmaz; hızlı oyuncunun finali hafif karışımla gelir.
	var soon := cfg.final_composition(cfg.final_early_day - 2)
	check(is_equal_approx(cfg.final_brute_ratio, 0.12) and f["brute"] == roundi(cfg.final_count * 0.12) and soon["brute"] == f["brute"], "finalde Brute oranı 0,12")
	check(soon["spitter"] < f["spitter"] and cfg.final_group_count(cfg.final_early_day) > cfg.final_group_count(cfg.final_late_day), "erken final daha hafif karışım, daha çok grup")
	var last := 0
	for d in range(1, 31):
		var c := cfg.final_composition(d)
		check(c["walker"] + c["runner"] + c["brute"] + c["spitter"] == cfg.final_count and c["spitter"] >= last, "final %d. gün: toplam aynı, ağırlaşarak" % d)
		last = c["spitter"]

func _test_encounter_config() -> void:
	var ec: EncounterConfig = load("res://data/encounters/encounters.tres")
	for d in [0, 1, 2]:
		check(ec.brute_count_for_danger(d) == 0 and ec.spitter_count_for_danger(d) == 0, "tehlike %d: Brute/Spitter yok" % d)
	for d in [3, 4, 5]:
		var b := ec.brute_count_for_danger(d)
		var s := ec.spitter_count_for_danger(d)
		check(b > 0 and s > 0, "tehlike %d: Brute ve Spitter var" % d)
		check(b + s + ec.runner_count_for_danger(d) <= ec.size_for_danger(d), "tehlike %d: tür sayıları gruptan büyük değil" % d)

# --- Brute ---
func _test_brute_building_damage() -> void:
	var wall := _make_wall(40.0, 2000.0)
	var brute := _make_zombie(BRUTE, 0.0, 500.0)
	var walker := _make_zombie(WALKER, -200.0, 500.0)
	check(brute.attack.damage_against(wall) == BRUTE.damage * BRUTE.building_damage_mult, "Brute binaya çarpanlı hasar")
	check(walker.attack.damage_against(wall) == WALKER.damage, "Walker binaya normal hasar")
	check(brute.attack.damage_against(wall) > 4.0 * walker.attack.damage_against(wall), "Brute binaya çok daha ağır vurur")
	walker.queue_free()
	await _frames(240)
	var lost := 2000.0 - _health(wall)
	check(lost >= BRUTE.damage * BRUTE.building_damage_mult, "Brute duvara ağır hasar verdi (%.0f)" % lost)
	check(brute.target == wall, "Brute duvarı hedefliyor")
	brute.queue_free()
	wall.queue_free()
	await _frames(1)

func _test_brute_unit_priority() -> void:
	# Birlik 60 px ötede: Walker (algı 80) yönelir, Brute (birlik algısı 24) umursamaz.
	var unit := _make_unit(60.0, 100.0)
	var brute := _make_zombie(BRUTE, 0.0, -500.0)
	var walker := _make_zombie(WALKER, 0.0, -500.0)
	await _frames(3)
	check(walker.target == unit, "Walker 60 px'teki birliğe yönelir")
	check(brute.target == null, "Brute 60 px'teki birliği hedeflemez (düşük öncelik)")
	# Çok yakındaysa vurur.
	unit.position.x = -(brute.global_position.x) + brute.global_position.x + 10.0
	await _frames(3)
	check(brute.target == unit, "Brute yanındaki birliğe saldırır")
	brute.queue_free()
	walker.queue_free()
	unit.queue_free()
	await _frames(1)

# --- Spitter ---
func _test_spitter_hits_behind_wall() -> void:
	# Spitter x=200, duvar x=100, birlik duvarın arkasında x=70 (130 px, menzil 150).
	var wall := _make_wall(100.0, 1000.0)
	var unit := _make_unit(70.0, 100.0)
	var sp := _make_zombie(SPITTER, 200.0, 0.0)
	await _frames(150)
	check(_health(unit) < 100.0, "Spitter duvarın arkasındaki birliği vurdu (can %.0f)" % _health(unit))
	check(sp.target == unit, "Spitter birliği hedefledi")
	check(_health(wall) == 1000.0, "Duvara değil birliğe vurdu")
	check(absf(sp.global_position.x - 200.0) < 3.0, "Menzildeki birlik varken yerinde durdu")
	sp.queue_free()
	unit.queue_free()
	wall.queue_free()
	await _frames(1)

func _test_spitter_holds_distance() -> void:
	# Tek hedef duvar: menzile girince atış başlar, hold_distance'ta durur, duvara dayanmaz.
	var wall := _make_wall(0.0, 1000.0)
	var sp := _make_zombie(SPITTER, 400.0, -500.0)
	await _frames(60 * 14)
	var dist := absf(sp.global_position.x - wall.global_position.x)
	check(dist <= SPITTER.hold_distance + 4.0 and dist >= SPITTER.hold_distance - 12.0, "Spitter duvardan hold_distance'ta durdu (%.0f)" % dist)
	check(dist > 60.0, "Spitter duvara yaklaşmadı")
	check(_health(wall) < 1000.0, "Spitter duvara menzilden hasar verdi")
	check(sp.state == Zombie.State.ATTACK, "Spitter ATTACK durumunda")
	sp.queue_free()
	wall.queue_free()
	await _frames(1)

## Final gecesinin sonunda hücuma kalkan tükürücü yolunu kesmeyen binanın önünde durmaz.
func _test_spitter_charges() -> void:
	var wall := _make_wall(100.0, 1000.0)
	wall.collision_layer = 0  # atölye gibi: yolu kesmez
	var sp := _make_zombie(SPITTER, 200.0, -400.0)
	sp.charging = true
	await _frames(60 * 2)
	check(absf(sp.global_position.x - 100.0) < SPITTER.hold_distance - 12.0, "hücumdaki Spitter binanın önünde durmadı (%.0f)" % sp.global_position.x)
	check(is_equal_approx(_health(wall), 1000.0), "hücumdaki Spitter yolunu kesmeyen binaya vurmadı")
	sp.queue_free()
	wall.queue_free()
	await _frames(2)

func _test_roaming_spitter_ignores_units() -> void:
	# KARARLAR 22: dolaşan zombiler yalnızca oyuncuyu hedefler.
	var unit := _make_unit(60.0, 100.0)
	var sp := _make_zombie(SPITTER, 0.0, 0.0)
	sp.enable_roam(0.0, 40.0, 110.0, 200.0, 4.0)
	var brute := _make_zombie(BRUTE, 0.0, 0.0)
	brute.enable_roam(0.0, 40.0, 110.0, 200.0, 4.0)
	await _frames(120)
	check(_health(unit) == 100.0, "dolaşan Spitter/Brute birliği hedeflemez")
	sp.queue_free()
	brute.queue_free()
	unit.queue_free()
	await _frames(1)

# --- Denek 0 ---
func _make_wave() -> WaveManager:
	var wm := WAVE_SCENE.instantiate() as WaveManager
	wm.spawn_points = [Vector2(-300, 0), Vector2(300, 0)]
	wm.enemy_container = self
	add_child(wm)
	return wm

func _plan_has(wm: WaveManager, id: StringName) -> bool:
	for e in wm.plan:
		if (e["stats"] as ZombieStats).id == id:
			return true
	return false

func _kill_all_zombies() -> void:
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		HealthComponent.of(z).take_damage(100000.0)

func _test_denek0_flag_and_death() -> void:
	StoryState.reset()
	var wm := _make_wave()
	wm.start_wave(3, 5.0)
	check(not _plan_has(wm, &"denek0"), "bayrak yokken Denek 0 gelmez")
	check(not wm.denek0_in_wave, "denek0_in_wave false")
	StoryState.set_flag(&"denek0_gecesi")
	wm.start_wave(3, 5.0)
	check(_plan_has(wm, &"denek0"), "denek0_gecesi bayrağıyla Denek 0 dalgada")
	var n := 0
	for e in wm.plan:
		if (e["stats"] as ZombieStats).id == &"denek0":
			n += 1
	check(n == 1, "tek Denek 0")
	check(wm.plan.size() == wm.config.wave_size(3, 0) + 1, "Denek 0 dalgaya eklenir (boyut + 1)")
	# Gerçekten doğar.
	var started := [-1]
	var on_started := func(_d: int, c: int) -> void: started[0] = c
	EventBus.wave_started.connect(on_started)
	wm.start_wave(3, 0.1)
	EventBus.wave_started.disconnect(on_started)
	check(started[0] == wm.config.wave_size(3, 0) + 1, "wave_started sayısı Denek 0'ı içerir")
	await _frames(40)
	var found: Zombie = null
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		if (z as Zombie).stats.id == &"denek0":
			found = z
	check(found != null, "Denek 0 sahnede doğdu")
	check(not StoryState.has_flag(&"denek0_olduruldu"), "ölmeden bayrak yok")
	if found:
		HealthComponent.of(found).take_damage(100000.0)
	check(StoryState.has_flag(&"denek0_olduruldu"), "Denek 0 ölünce denek0_olduruldu bayrağı")
	# Öldürüldükten sonraki gece gelmez.
	_kill_all_zombies()
	await get_tree().create_timer(1.0).timeout
	wm.start_wave(4, 5.0)
	check(not _plan_has(wm, &"denek0"), "öldürüldükten sonra Denek 0 gelmez")
	_kill_all_zombies()
	wm.queue_free()
	await get_tree().create_timer(1.0).timeout
	StoryState.reset()

func _test_roar() -> void:
	var denek := _make_zombie(DENEK0, 0.0, 500.0)
	var near := _make_zombie(WALKER, 100.0, 500.0)
	var far := _make_zombie(WALKER, 1000.0, 500.0)
	var roaming := _make_zombie(WALKER, 50.0, 500.0)
	roaming.enable_roam(50.0, 40.0, 110.0, 200.0, 4.0)
	var n := denek.roar()
	check(n == 1, "kükreme yalnız yakındaki dolaşmayan zombiyi etkiler (%d)" % n)
	check(near.is_hasted() and not far.is_hasted() and not roaming.is_hasted() and not denek.is_hasted(), "hız artışı doğru zombilerde")
	check(near._speed() > WALKER.move_speed * 1.5, "hızlanan zombi daha hızlı")
	# Zamanlayıcıyla kendiliğinden kükrer.
	far.global_position.x = 150.0
	denek._roar_timer = 0.0
	await _frames(3)
	check(far.is_hasted(), "zamanlayıcı kükremeyi tetikler")
	await get_tree().create_timer(DENEK0.roar_duration + 0.5).timeout
	check(not near.is_hasted() or denek._roar_timer < DENEK0.roar_interval, "hız artışı süreli")
	for z in [denek, near, far, roaming]:
		z.queue_free()
	await _frames(1)

# --- Final gecesi ---
func _test_final_night() -> void:
	StoryState.reset()
	var wm := _make_wave()
	wm.start_wave(12, 5.0)
	check(not wm.is_final, "bayrak yokken final değil")
	StoryState.set_flag(&"final_gecesi")
	check(wm.final_due(), "final_gecesi bayrağı → final bekleniyor")
	var cfg := wm.config
	# KARARLAR 117: lider uzaktayken final başlamaz, o gece sıradan dalga gelir; lider evdeyken başlar.
	var leader := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if leader != null and SettlementBounds.headquarters(get_tree()) != null:
		var at := leader.global_position.x
		leader.global_position.x = SettlementBounds.hq_x(get_tree()) + DayTrip.CONFIG.trip_home_px + 500.0
		wm.start_wave(12, 0.2)
		check(not wm.is_final and wm.plan.size() < cfg.final_count and not DayNightManager.night_hold, "lider uzaktayken final başlamaz (%d)" % wm.plan.size())
		check(wm.final_due(), "final lider dönene kadar bekler")
		leader.global_position.x = at
	else:
		printerr("UYARI (zombi2): sahnede lider ya da Karargâh yok, uzaktaki lider sınanmadı")
	wm.start_wave(12, 0.2)
	check(wm.is_final, "final dalgası")
	check(wm.plan.size() == cfg.final_count, "final dalgası en büyük boyutta")
	var kinds := {}
	var sides := {}
	for e in wm.plan:
		kinds[(e["stats"] as ZombieStats).id] = true
		sides[int(e["side"])] = int(sides.get(int(e["side"]), 0)) + 1
	check(kinds.has(&"walker") and kinds.has(&"runner") and kinds.has(&"brute") and kinds.has(&"spitter"), "final: tüm türler")
	check(sides.size() == 2, "final iki yönden")
	check(absi(int(sides.get(0, 0)) - int(sides.get(1, 0))) <= cfg.final_count / 4, "final yönleri dengeli")
	check(cfg.final_count > cfg.wave_size(12, 10), "final normal dalgadan büyük")
	# Brute'lar önden, iki yan birlikte gelir; ok sayısı planla aynıdır.
	for d in [10, 20]:
		var plan := wm.build_plan(d, 10, true, false, 20.0)
		var n := cfg.final_group_count(d)
		var lead := plan.slice(0, ceili(cfg.final_count / float(n)))
		var brutes := lead.filter(func(e: Dictionary) -> bool: return (e["stats"] as ZombieStats).id == &"brute").size()
		check(brutes == 0 or lead.slice(0, brutes).all(func(e: Dictionary) -> bool: return (e["stats"] as ZombieStats).id == &"brute"), "final %d. gün: grubun önünde Brute'lar" % d)
		check(int(lead[0]["side"]) != int(lead[1]["side"]), "final %d. gün: iki yan birlikte" % d)
		var left := plan.filter(func(e: Dictionary) -> bool: return int(e["side"]) == 0).size()
		check(wm.wave_side_counts(d, 10, true, false) == [left, plan.size() - left], "final %d. gün: yön sayıları planla aynı" % d)
	await _frames(60)
	check(wm.spawned_count == cfg.final_count, "final dalgasının tamamı doğdu (%d)" % wm.spawned_count)
	check(not StoryState.has_flag(&"final_gecesi_tamam"), "dalga sürerken final_gecesi_tamam yok")
	# Şafak vakti geçince kalanlar hücuma kalkar; önce ve sıradan gecede kalkmaz.
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	wm._elapsed = DayNightManager.night_length * 0.5
	check(not wm.final_charge_due(), "gece yarısı hücum yok")
	DayNightManager.phase_time = DayNightManager.night_length * 0.99
	check(not wm.final_charge_due(), "gecenin sonunda yüklenip baştan kurulan dalga hemen hücuma kalkmaz")
	wm._elapsed = DayNightManager.night_length * cfg.final_charge_fraction
	check(wm.final_charge_due(), "şafak vakti geçince hücum")
	wm.is_final = false
	check(not wm.final_charge_due(), "sıradan gecede hücum yok")
	wm.is_final = true
	await _frames(2)
	check(wm.living_zombies().all(func(z: Zombie) -> bool: return z.charging), "kalan zombiler hücumda")
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0
	var cleared := [-1]
	var on_cleared := func(d: int) -> void: cleared[0] = d
	EventBus.wave_cleared.connect(on_cleared)
	_kill_all_zombies()
	await get_tree().create_timer(1.2).timeout
	EventBus.wave_cleared.disconnect(on_cleared)
	check(cleared[0] == 12, "final temizlenince wave_cleared")
	check(StoryState.has_flag(&"final_gecesi_tamam"), "final temizlenince final_gecesi_tamam")
	# Tamamlandıktan sonra normal dalga.
	wm.start_wave(13, 5.0)
	check(not wm.is_final, "final_gecesi_tamam sonrası normal dalga")
	_kill_all_zombies()
	wm.queue_free()
	await get_tree().create_timer(1.0).timeout
	StoryState.reset()
