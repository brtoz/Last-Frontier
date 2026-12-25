extends Node
## A1. Moral ve Sağlık testleri. Çalıştır: tools/test.sh
## Moral olayları, kademe çarpanları, enfeksiyon (zar, davranış, tedavi, ölüm, kayıt), RESTING / REPAIRING /
## FOLLOWING durumları, eşlik sınırı ve `soldier_range`. Zemin, zombiler ve oyuncu yerine geçen düğüm test
## içinde kurulur.

const UM_SCENE := preload("res://scenes/systems/unit_manager.tscn")
const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const WALKER := preload("res://data/zombies/walker.tres")
const SPITTER := preload("res://data/zombies/spitter.tres")

const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER
const D := Const.ROLE_DOCTOR

var failures := 0
var _ground: StaticBody2D

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (moral_saglik): ", msg)

func run() -> int:
	DayNightManager.reset()
	DayNightManager.running = false
	JobBoard.reset()
	ResourceManager.reset()
	Settlement.reset()
	Weather.reset()
	await get_tree().process_frame
	_ground = _make_ground()
	await _test_morale_events()
	await _test_tier_multipliers()
	await _test_infection_roll()
	await _test_infected_behaviour()
	await _test_infection_death()
	await _test_save_load()
	await _test_states()
	await _test_escort_limit()
	_ground.queue_free()
	for k in [&"soldier_range", &"spitter_infection", &"build_speed"]:
		TechManager.set_modifier(k, 1.0)
	Settlement.reset()
	Weather.reset()
	TechManager.notify_changed([&"build_speed", &"repair_speed", &"production_speed", &"soldier_damage", &"soldier_range"])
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

## Hızlı birlikli, başlangıç birliği doğurmayan yönetici; veri kopyaları test içinde değiştirilebilir.
func _make_manager() -> UnitManager:
	var um := UM_SCENE.instantiate() as UnitManager
	um.spawn_start_units = false
	um.unit_container = self
	var st := (um.unit_stats as UnitStats).duplicate() as UnitStats
	st.move_speed = 240.0
	st.rest_heal_rate = 0.0
	st.rest_after_night = 0.3
	st.rest_after_heal = 0.3
	um.unit_stats = st
	var setup := (um.setup as UnitSetup).duplicate() as UnitSetup
	setup.home_spread = 0.0
	um.setup = setup
	um.infection_config = (um.infection_config as InfectionConfig).duplicate() as InfectionConfig
	add_child(um)
	(um.get_node("MoraleEvents") as MoraleEvents).reset()
	return um

func _free_manager(um: UnitManager) -> void:
	for u: Unit in um.get_units():
		u.remove_silently()
	um.queue_free()
	JobBoard.reset()
	await _frames(2)

func _make_zombie(x: float, stats: ZombieStats) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var st := stats.duplicate() as ZombieStats
	st.move_speed = 0.0
	st.damage = 0.0
	st.max_health = 1000.0
	z.stats = st
	z.settlement_x = x
	z.spawn_x = x
	z.position = Vector2(x, 0)
	add_child(z)
	return z

func _set_night(night: bool) -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT if night else DayNightManager.Phase.DAY

## Gün doğumunu taklit eder (DayNightManager.day ilerler, day_started yayılır).
func _sunrise() -> void:
	_set_night(false)
	DayNightManager.phase_time = 0.0
	DayNightManager.day += 1
	EventBus.day_started.emit(DayNightManager.day)

## Son moral olayında bu gerekçe ve miktar var mı.
func _recent_has(reason: String, delta: float) -> bool:
	for e in Settlement.recent:
		if e.reason == reason and is_equal_approx(float(e.delta), delta):
			return true
	return false

func _count_reason(reason: String) -> int:
	var n := 0
	for e in Settlement.recent:
		if e.reason == reason:
			n += 1
	return n

# --- 1. Moral olayları ---
func _test_morale_events() -> void:
	_set_night(false)
	var um := _make_manager()
	var me := um.get_node("MoraleEvents") as MoraleEvents
	var cfg := me.config
	check(cfg != null and cfg.resource_path == MoraleEvents.CONFIG_PATH, "olay değerleri data/units/morale_events.tres")
	check(is_equal_approx(cfg.unit_died, -8.0) and is_equal_approx(cfg.hungry_day, -5.0) \
			and is_equal_approx(cfg.lossless_night, 4.0) and is_equal_approx(cfg.survivor_rescued, 3.0) \
			and is_equal_approx(cfg.quest_completed, 2.0) and is_equal_approx(cfg.rainy_day, -1.0), "KARARLAR 56 değerleri")
	Settlement.reset()
	var m0 := Settlement.morale

	# İlk hafta moral düşmez, yükselir (KARARLAR 108).
	check(cfg.loss_from_day == 8, "moral 8. günden önce düşmez")
	DayNightManager.day = cfg.loss_from_day - 1
	um.spawn_unit(W, Vector2(0, 0)).health.take_damage(1000.0)
	EventBus.food_distributed.emit(3, 2)
	EventBus.weather_changed.emit(Weather.RAIN)
	check(is_equal_approx(Settlement.morale, m0) and Settlement.recent.is_empty(), "ilk hafta kayıp, açlık, yağmur moral düşürmez (%s)" % Settlement.morale)
	EventBus.quest_completed.emit(&"test_gorevi")
	check(is_equal_approx(Settlement.morale, m0 + 2.0), "ilk hafta görev moral yükseltir")
	Settlement.reset()
	me.reset()
	DayNightManager.day = cfg.loss_from_day

	var u := um.spawn_unit(W, Vector2(0, 0))
	u.health.take_damage(1000.0)
	check(is_equal_approx(Settlement.morale, m0 - 8.0), "birlik ölümü −8 (%s)" % Settlement.morale)
	check(_recent_has(cfg.reason_unit_died, -8.0), "ölüm gerekçesi listede")

	m0 = Settlement.morale
	EventBus.food_distributed.emit(3, 2)
	check(is_equal_approx(Settlement.morale, m0 - 5.0), "aç gün −5")
	EventBus.food_distributed.emit(3, 2)
	check(is_equal_approx(Settlement.morale, m0 - 5.0), "aynı gün ikinci kez sayılmaz")
	EventBus.food_distributed.emit(5, 0)
	check(is_equal_approx(Settlement.morale, m0 - 5.0), "herkes doyunca olay yok")

	m0 = Settlement.morale
	EventBus.survivor_rescued.emit(null)
	check(is_equal_approx(Settlement.morale, m0 + 3.0), "kurtarma +3")
	m0 = Settlement.morale
	EventBus.quest_completed.emit(&"test_gorevi")
	check(is_equal_approx(Settlement.morale, m0 + 2.0), "görev tamamlama +2")

	m0 = Settlement.morale
	EventBus.weather_changed.emit(Weather.FOG)
	check(is_equal_approx(Settlement.morale, m0), "sis moral değiştirmez")
	EventBus.weather_changed.emit(Weather.RAIN)
	check(is_equal_approx(Settlement.morale, m0 - 1.0), "yağmurlu gün −1")
	EventBus.weather_changed.emit(Weather.RAIN)
	check(is_equal_approx(Settlement.morale, m0 - 1.0), "yağmur aynı gün bir kez")

	# Kayıpsız gece (+4) ve kayıplı gece.
	_set_night(true)
	EventBus.night_started.emit(DayNightManager.day)
	_sunrise()
	check(_count_reason(cfg.reason_lossless_night) == 1 and _recent_has(cfg.reason_lossless_night, 4.0), "kayıpsız gece +4")
	EventBus.day_started.emit(DayNightManager.day)
	check(_count_reason(cfg.reason_lossless_night) == 1, "aynı gün doğumu iki kez sayılmaz")
	_set_night(true)
	EventBus.night_started.emit(DayNightManager.day)
	var u2 := um.spawn_unit(W, Vector2(0, 0))
	u2.health.take_damage(1000.0)
	_sunrise()
	check(_count_reason(cfg.reason_lossless_night) == 1, "ölüm olan gece bonus yok")

	# Gerekçeler Türkçe kaynak metin; çeviri anahtarı olarak kullanılabilir.
	check(cfg.reason_unit_died == "Bir hayatta kalan öldü", "gerekçe metni")
	# Kayıt gidiş-dönüşü.
	me.last_rain_day = 9
	me.night_active = true
	me.night_deaths = 2
	var data: Dictionary = JSON.parse_string(JSON.stringify(me.get_save_data()))
	me.reset()
	me.load_save_data(data)
	check(me.last_rain_day == 9 and me.night_active and me.night_deaths == 2, "moral olay durumu kayıttan geri gelir")
	me.load_save_data({})
	check(me.last_rain_day == 0 and me.night_deaths == 0, "boş kayıtta varsayılanlar")
	await _free_manager(um)
	Settlement.reset()

# --- 2. Kademe çarpanları birlikte ---
func _test_tier_multipliers() -> void:
	_set_night(false)
	Settlement.reset()
	Weather.reset()
	var w := Unit.new()  # yalnız çarpan okuma; sahneye eklenmez
	var dummy := Node2D.new()
	add_child(dummy)
	var um := _make_manager()
	var sol := um.spawn_unit(S, Vector2(0, 0))
	var base_dmg := um.unit_stats.damage
	check(is_equal_approx(sol.attack.damage, base_dmg), "normal kademede hasar ×1")

	TechManager.set_modifier(&"build_speed", 1.2)
	Settlement.set_morale(20.0)
	check(Settlement.morale_tier() == Settlement.TIER_LOW, "düşük kademe")
	check(is_equal_approx(sol.attack.damage, base_dmg * 0.9), "düşük moral hasar ×0,9 (%s)" % sol.attack.damage)
	Weather.set_current(Weather.RAIN)
	var b := TechManager.modifier(&"build_speed")
	check(is_equal_approx(b, 1.2 * 0.85 * 0.85), "araştırma × moral × yağmur birlikte (%s)" % b)
	w.role = W
	var bj := Job.new(Job.Type.BUILD, dummy, 1.0)
	var rj := Job.new(Job.Type.REPAIR, dummy, 1.0)
	check(is_equal_approx(w._job_speed_mult(bj), 1.2 * 0.85 * 0.85), "işçi inşa hızı build_speed ile")
	check(is_equal_approx(w._job_speed_mult(rj), 0.85 * 0.85), "işçi onarım hızı repair_speed ile")
	check(is_equal_approx(TechManager.modifier(&"production_speed"), 0.85 * 0.85), "üretim (bina) production_speed")

	Settlement.set_morale(90.0)
	check(Settlement.morale_tier() == Settlement.TIER_HIGH, "yüksek kademe")
	check(is_equal_approx(sol.attack.damage, base_dmg * 1.05), "yüksek moral hasar ×1,05 (%s)" % sol.attack.damage)
	check(is_equal_approx(w._job_speed_mult(bj), 1.2 * 1.10 * 0.85), "yüksek moral × yağmur × araştırma")
	Weather.set_current(Weather.CLEAR)
	check(is_equal_approx(w._job_speed_mult(rj), 1.10), "açık havada yalnız moral")

	# soldier_range: sis/Dürbün anahtarı asker menzilini çarpar.
	var r0 := sol.attack.attack_range
	TechManager.set_modifier(&"soldier_range", 0.5)
	check(is_equal_approx(sol.attack.attack_range, r0 * 0.5), "soldier_range menzili çarpar (%s)" % sol.attack.attack_range)
	await _frames(2)
	check(is_equal_approx(sol.attack.attack_range, r0 * 0.5), "soldier_range her karede de okunur")
	TechManager.set_modifier(&"soldier_range", 1.0)
	_set_night(true)
	Weather.set_current(Weather.FOG)
	await _frames(2)
	check(is_equal_approx(sol.attack.attack_range, r0 * 0.75), "sisli gece menzil ×0,75 (%s)" % sol.attack.attack_range)
	Weather.reset()
	Weather.set_current(Weather.CLEAR)
	_set_night(false)
	TechManager.set_modifier(&"build_speed", 1.0)
	Settlement.reset()
	TechManager.notify_changed([&"soldier_damage"])
	w.free()
	dummy.queue_free()
	await _free_manager(um)
	Settlement.reset()

# --- 3. Enfeksiyon zarı ---
func _test_infection_roll() -> void:
	_set_night(false)
	var um := _make_manager()
	# Aynı tohum aynı diziyi verir.
	um.seed_infection(1234)
	var a: Array[bool] = []
	for i in 200:
		a.append(um.roll_infection(0.25))
	um.seed_infection(1234)
	var same := true
	var hits := 0
	for i in 200:
		var r := um.roll_infection(0.25)
		same = same and r == a[i]
		hits += 1 if r else 0
	check(same, "tohumla deterministik")
	check(hits > 25 and hits < 75, "%%25 civarı (%d/200)" % hits)
	check(not um.roll_infection(0.0), "olasılık 0 hiç bulaştırmaz")

	# Spitter isabeti: her isabette %35 × spitter_infection (Gaz Maskesi yarıya indirir).
	var spit := _make_zombie(600.0, SPITTER)
	# Hastane kurulana kadar enfeksiyon başlamaz (KARARLAR 108): zar bile atılmaz.
	var walker0 := _make_zombie(600.0, WALKER)
	um.infection_config.melee_chance = 1.0
	um.infection_config.spitter_chance = 1.0
	var early := um.spawn_unit(W, Vector2(0, 0))
	early.health.take_damage(1.0, spit)
	early.health.take_damage(early.health.max_health * 0.8, walker0)
	check(early.injured and not early.infected, "Hastane yokken enfeksiyon yok")
	early.remove_silently()
	walker0.queue_free()
	um.infection_config.melee_chance = 0.25
	um.infection_config.spitter_chance = 0.35
	var hosp := Node2D.new()
	hosp.add_to_group(um.setup.hospital_group)
	add_child(hosp)
	check((load(Unit.INFECTION_PATH) as InfectionConfig).needs_hospital, "şart veride")
	check(um.infection_config.spitter_chance == 0.35 and um.infection_config.melee_chance == 0.25, "KARARLAR 57 olasılıkları veride")
	for mult in [1.0, 0.5]:
		TechManager.set_modifier(&"spitter_infection", mult)
		um.seed_infection(77)
		var ref := RandomNumberGenerator.new()
		ref.seed = 77
		var got := 0
		var want := 0
		for i in 40:
			var u := um.spawn_unit(W, Vector2(0, 0))
			u.health.take_damage(1.0, spit)
			got += 1 if u.infected else 0
			want += 1 if ref.randf() < 0.35 * mult else 0
			u.remove_silently()
		check(got == want and got > 0, "spitter ×%s: %d enfekte (beklenen %d)" % [mult, got, want])
	TechManager.set_modifier(&"spitter_infection", 0.0)
	var safe := um.spawn_unit(W, Vector2(0, 0))
	for i in 10:
		safe.health.take_damage(1.0, spit)
	check(not safe.infected, "spitter_infection 0 iken bulaşmaz")
	TechManager.set_modifier(&"spitter_infection", 1.0)
	safe.remove_silently()

	# Yakın saldırı: zar yalnız yaralayan darbede (olasılık 1 yapılarak).
	var walker := _make_zombie(600.0, WALKER)
	um.infection_config.melee_chance = 1.0
	var events := [0]
	var on_inf := func(_u: Node) -> void: events[0] += 1
	EventBus.unit_infected.connect(on_inf)
	var m := um.spawn_unit(W, Vector2(0, 0))
	m.health.take_damage(5.0, walker)
	check(not m.infected, "yaralamayan yakın darbe bulaştırmaz")
	m.health.take_damage(m.health.max_health * 0.6, walker)
	check(m.injured and m.infected, "yaralayan yakın darbe zarı atar (olasılık 1)")
	check(events[0] == 1, "unit_infected yayıldı")
	var n := um.spawn_unit(W, Vector2(0, 0))
	n.health.take_damage(n.health.max_health * 0.8, null)
	check(n.injured and not n.infected, "zombisiz hasar bulaştırmaz")
	EventBus.unit_infected.disconnect(on_inf)
	um.infection_config.melee_chance = 0.25
	hosp.free()
	spit.queue_free()
	walker.queue_free()
	await _free_manager(um)

# --- 4. Enfekte birlik çalışmaz, savaşmaz; tedavi ilaç harcar ---
func _test_infected_behaviour() -> void:
	_set_night(false)
	ResourceManager.reset()
	var um := _make_manager()
	um.infection_config.cure_time = 0.5
	var target := Node2D.new()
	target.position = Vector2(200, 0)
	add_child(target)
	var job := Job.new(Job.Type.BUILD, target, 1000.0)
	JobBoard.post(job)
	var w := um.spawn_unit(W, Vector2(150, 0))
	w.set_infected(true)
	await _frames(45)
	check(job.worker != w and w.job == null, "enfekte işçi iş almaz")
	check(w.state == Unit.State.INJURED, "enfekte birlik bakım durumunda")
	check(absf(w.global_position.x - um.setup.settlement_x) < 20.0, "bakım noktasına (merkez) çekildi (%s)" % w.global_position.x)

	var s := um.spawn_unit(S, Vector2(-100, 0))
	s.set_infected(true)
	var z := _make_zombie(-60.0, WALKER)
	var hp0 := HealthComponent.of(z).health
	await _frames(30)
	check(not s.attack.enabled and is_equal_approx(HealthComponent.of(z).health, hp0), "enfekte asker savaşmaz")
	check(not um._fit_soldiers().has(s), "enfekte asker savunma dağılımında yok")
	z.queue_free()
	check(um.get_infected().size() == 2, "get_infected")

	# İlaçsız: doktor enfekteyi üstlenir ama iyileşme çok yavaştır.
	ResourceManager.spend({Const.RES_MEDICINE: ResourceManager.get_amount(Const.RES_MEDICINE)})
	var d := um.spawn_unit(D, Vector2(0, 0))
	await _frames(10)
	var cfg := um.infection_config
	check(d.patient != null and d.patient.infected, "ilaç yokken de bakar")
	w.cure_progress = 0.0
	d.treat(w, 0.1)
	var slow_gain := w.cure_progress
	ResourceManager.add(Const.RES_MEDICINE, 1)
	w.cure_progress = 0.0
	d.treat(w, 0.1)
	check(slow_gain > 0.0 and w.cure_progress > slow_gain * 4.0 and is_equal_approx(w.cure_progress / slow_gain, cfg.cure_time_no_medicine / cfg.cure_time), "ilaçsız iyileşme yavaş (%s, %s)" % [slow_gain, w.cure_progress])
	check(w.cure_medicated and ResourceManager.get_amount(Const.RES_MEDICINE) == 0, "ilaç gelince harcanır, hızlanır")
	check(d.cures_quickly(w) and not d.cures_quickly(s), "ilacı verilmiş hasta öndedir")
	w.cure_medicated = false
	w.cure_progress = 0.0
	s.cure_progress = 0.0
	# İlaçla: doktor + 1 ilaç.
	ResourceManager.add(Const.RES_MEDICINE, 5)
	var cured := [0]
	var on_cured := func(_u: Node) -> void: cured[0] += 1
	EventBus.unit_cured.connect(on_cured)
	for i in 120:
		await _frames(1)
		if not w.infected and not s.infected:
			break
	EventBus.unit_cured.disconnect(on_cured)
	check(not w.infected and not s.infected, "doktor iki enfekteyi iyileştirdi")
	check(cured[0] == 2, "unit_cured yayıldı (%d)" % cured[0])
	check(ResourceManager.get_amount(Const.RES_MEDICINE) == 3, "tedavi başına 1 ilaç (kalan %d)" % ResourceManager.get_amount(Const.RES_MEDICINE))
	await _frames(5)
	check(w.state != Unit.State.INJURED, "iyileşen birlik bakımdan çıkar")

	# Hastane hızlandırır.
	var p := um.spawn_unit(W, Vector2(0, 0))
	p.set_infected(true)
	d.treat(p, 0.1)
	var slow := p.cure_progress
	var hosp := Node2D.new()
	hosp.add_to_group(um.setup.hospital_group)
	add_child(hosp)
	p.cure_progress = 0.0
	d.treat(p, 0.1)
	check(um.has_hospital() and is_equal_approx(p.cure_progress, slow * um.infection_config.hospital_cure_mult), \
			"Hastane tedaviyi hızlandırır (%s / %s)" % [p.cure_progress, slow])
	check(ResourceManager.get_amount(Const.RES_MEDICINE) == 2, "aynı enfeksiyon için ilaç bir kez")
	# Yara da Hastane varken hızlı iyileşir.
	var gains: Array[float] = []
	for with_hosp: bool in [true, false]:
		if not with_hosp:
			hosp.free()
		var hurt := um.spawn_unit(W, Vector2(0, 0))
		hurt.health.health = 5.0
		hurt.medicated = true
		d.treat(hurt, 0.1)
		gains.append(hurt.health.health - 5.0)
		hurt.remove_silently()
	check(is_equal_approx(gains[0], gains[1] * um.unit_stats.hospital_heal_mult) and um.unit_stats.hospital_heal_mult > 1.0, "Hastane yarayı da hızlı iyileştirir (%s)" % [gains])
	# medicine_per_treatment çarpanı.
	var p2 := um.spawn_unit(W, Vector2(0, 0))
	p2.set_infected(true)
	TechManager.set_modifier(&"medicine_per_treatment", 2.0)
	d.treat(p2, 0.01)
	check(ResourceManager.get_amount(Const.RES_MEDICINE) == 0 and p2.cure_medicated, "medicine_per_treatment ×2 → 2 ilaç")
	TechManager.set_modifier(&"medicine_per_treatment", 1.0)
	target.queue_free()
	await _free_manager(um)
	ResourceManager.reset()

# --- 5. Tedavisiz 3 gün: 1 gün önce uyarı, sonra ölüm ---
func _test_infection_death() -> void:
	_set_night(false)
	DayNightManager.day = 10
	var um := _make_manager()
	var u := um.spawn_unit(W, Vector2(0, 0))
	u.set_infected(true)
	var warns: Array = []
	var deaths := [0]
	var on_warn := func(unit: Node, left: int) -> void: warns.append([unit, left])
	var on_die := func(unit: Node) -> void: deaths[0] += 1 if unit == u else 0
	EventBus.unit_infection_warning.connect(on_warn)
	EventBus.unit_died.connect(on_die)
	_sunrise()
	check(u.infected_days == 1 and warns.is_empty() and u.is_alive(), "1. gün doğumu")
	check(u.infection_days_left() == 2, "kalan gün 2")
	EventBus.day_started.emit(DayNightManager.day)
	check(u.infected_days == 1, "aynı gün doğumu tekrar sayılmaz")
	_sunrise()
	check(u.infected_days == 2 and warns.size() == 1 and warns[0][0] == u and warns[0][1] == 1, "2. gün doğumunda uyarı (1 gün kaldı)")
	check(u.is_alive(), "uyarıda hâlâ canlı")
	_sunrise()
	check(not u.is_alive() and deaths[0] == 1, "3. gün doğumunda ölür")
	check(warns.size() == 1, "uyarı bir kez")
	# Süresi dolanlar aynı sabah topluca ölmez: ötekiler ertesi sabaha uyarılır.
	var many: Array[Unit] = []
	for i in 3:
		many.append(um.spawn_unit(W, Vector2(20.0 * i, 0)))
		many[i].set_infected(true)
	for left: int in [3, 3, 2, 1, 0]:
		_sunrise()
		check(many.filter(func(m: Unit) -> bool: return is_instance_valid(m) and m.is_alive()).size() == left, "sabah en çok bir ölüm (%d kalmalı)" % left)
	check(warns.size() >= 6, "kalanlar yeniden uyarılır (%d)" % warns.size())
	# Tedavi edilen birlik ölmez.
	var v := um.spawn_unit(W, Vector2(0, 0))
	v.set_infected(true)
	_sunrise()
	_sunrise()
	v.set_infected(false)
	_sunrise()
	_sunrise()
	check(v.is_alive() and not v.infected and v.infected_days == 0, "tedavi edilen ölmez")
	EventBus.unit_infection_warning.disconnect(on_warn)
	EventBus.unit_died.disconnect(on_die)
	await _frames(30)
	await _free_manager(um)
	DayNightManager.day = 1
	Settlement.reset()

# --- 6. Kayıt ---
func _test_save_load() -> void:
	_set_night(false)
	var um := _make_manager()
	var u := um.spawn_unit(W, Vector2(-20, 0))
	u.set_infected(true)
	u.infected_days = 2
	u.cure_medicated = true
	u.cure_progress = 1.5
	var s := um.spawn_unit(S, Vector2(30, 0))
	um.set_escort(s, true)
	var data: Dictionary = JSON.parse_string(JSON.stringify(um.get_save_data()))
	um.load_save_data({"units": [], "rescued": []})
	var events := [0]
	var on_ev := func(_u: Node) -> void: events[0] += 1
	EventBus.unit_infected.connect(on_ev)
	EventBus.unit_cured.connect(on_ev)
	um.load_save_data(data)
	EventBus.unit_infected.disconnect(on_ev)
	EventBus.unit_cured.disconnect(on_ev)
	check(events[0] == 0, "yüklemede enfeksiyon sinyali yayılmaz")
	var u2 := um.get_units(W)[0] as Unit
	var s2 := um.get_units(S)[0] as Unit
	check(u2.infected and u2.infected_days == 2 and u2.cure_medicated and is_equal_approx(u2.cure_progress, 1.5), "enfeksiyon geri yüklendi")
	check(u2.state == Unit.State.INJURED and not s2.infected, "enfekte durumda yüklendi")
	check(s2.escort and um.escorts() == [s2], "eşlik ayarı geri yüklendi")
	# 1.0.0 kaydı (yeni alanlar yok).
	um.load_save_data({"units": [{"role": "soldier", "x": 0.0, "y": 0.0, "health": 50.0, "injured": false}], "rescued": []})
	var o := um.get_units()[0] as Unit
	check(not o.infected and o.infected_days == 0 and not o.escort, "eski kayıt varsayılanlarla açılır")
	# Elle düzenlenmiş kayıt: eşlik sınırı korunur.
	var many: Array = []
	for i in um.setup.max_escorts + 2:
		many.append({"role": "soldier", "x": float(i), "y": 0.0, "health": 50.0, "escort": true})
	um.load_save_data({"units": many, "rescued": []})
	check(um.escorts().size() == um.setup.max_escorts, "yüklemede eşlik sınırı")
	await _free_manager(um)

# --- 7. RESTING, REPAIRING, FOLLOWING ---
func _test_states() -> void:
	_set_night(false)
	DayNightManager.phase_time = 0.0
	var um := _make_manager()

	# REPAIRING: onarım işinde çalışma kendi durumu.
	var target := Node2D.new()
	target.position = Vector2(120, 0)
	add_child(target)
	var rj := Job.new(Job.Type.REPAIR, target, 1000.0)
	JobBoard.post(rj)
	var w := um.spawn_unit(W, Vector2(100, 0))
	var saw_repair := false
	for i in 30:
		await _frames(1)
		saw_repair = saw_repair or w.state == Unit.State.REPAIRING
	check(saw_repair and rj.worker == w, "onarımda REPAIRING (%s)" % w.state)
	var bt := Node2D.new()
	bt.position = Vector2(110, 0)
	add_child(bt)
	JobBoard.cancel(rj)
	var bj := Job.new(Job.Type.BUILD, bt, 1000.0)
	JobBoard.post(bj)
	await _frames(20)
	check(w.state == Unit.State.WORKING, "inşada WORKING kalır (%s)" % w.state)
	JobBoard.cancel(bj)

	# RESTING: gece savaşan asker gün doğumunda dinlenir.
	var s := um.spawn_unit(S, Vector2(0, 0))
	_set_night(true)
	var z := _make_zombie(60.0, WALKER)
	await _frames(10)
	check(s.fought_tonight, "gece savaştı")
	z.queue_free()
	await _frames(2)
	_sunrise()
	check(s.state == Unit.State.RESTING and s.rest_left > 0.0, "gün doğumunda RESTING (%s)" % s.state)
	var idle_soldier := um.spawn_unit(S, Vector2(-40, 0))
	check(idle_soldier.state != Unit.State.RESTING, "savaşmayan asker dinlenmez")
	await _frames(40)
	check(s.state != Unit.State.RESTING and s.rest_left <= 0.0, "dinlenme bitince göreve döner (%s)" % s.state)
	# İyileşen yaralı dinlenir.
	s.health.take_damage(s.health.max_health * 0.8)
	check(s.injured, "yaralandı")
	s.health.heal(1000.0)
	check(not s.injured and s.state == Unit.State.RESTING, "iyileşen yaralı RESTING")
	await _frames(40)

	# FOLLOWING: emirli asker lideri yerleşimin içinde de dışında da izler.
	var player := Node2D.new()
	player.add_to_group(Const.GROUP_PLAYER)
	player.position = Vector2(100, 0)
	add_child(player)
	check(um.set_escort(s, true), "eşlik açıldı")
	await _frames(10)
	check(s.state == Unit.State.FOLLOWING, "lider duvar içindeyken de izler (%s)" % s.state)
	player.position = Vector2(900, 0)
	var saw_follow := false
	# Gündüz duvarın dışında liderin önünde yürür (KARARLAR 114).
	var goal := 900.0 + um.unit_stats.escort_lead
	for i in 300:
		await _frames(1)
		saw_follow = saw_follow or s.state == Unit.State.FOLLOWING
		if absf(s.global_position.x - goal) <= um.unit_stats.escort_slack and s.velocity.x == 0.0:
			break
	check(saw_follow, "duvar dışındaki oyuncuya FOLLOWING")
	check(absf(s.global_position.x - goal) <= um.unit_stats.escort_slack + 6.0, "dışarıda oyuncunun önünde durur (%s ~ %s)" % [s.global_position.x, goal])
	var z2 := _make_zombie(s.global_position.x + 60.0, WALKER)
	var zhp := HealthComponent.of(z2).health
	await _frames(10)
	check(HealthComponent.of(z2).health < zhp, "eşlikçi yakındaki zombiye ateş eder")
	z2.queue_free()
	# Gece öncesi dönüş payı: gündüz bitmek üzereyken duvarın içine çekilir, lider dışarıdaysa orada bekler.
	var inner := um.wall_inner_x(1.0)
	check(s.escort_goal() > inner, "gündüz duvar dışına çıkar")
	DayNightManager.phase_time = DayNightManager.day_length - 1.0
	check(is_equal_approx(s.escort_goal(), inner), "gece öncesi duvarın içine döner")
	DayNightManager.phase_time = 0.0
	_set_night(true)
	check(is_equal_approx(s.escort_goal(), inner), "gece sınırın dışına çıkmaz")
	_set_night(false)
	player.queue_free()
	target.queue_free()
	bt.queue_free()
	await _free_manager(um)

# --- 8. Eşlik sınırı ---
func _test_escort_limit() -> void:
	_set_night(false)
	var um := _make_manager()
	um.setup = um.setup.duplicate()
	um.setup.max_escorts = 2
	var s1 := um.spawn_unit(S, Vector2(0, 0))
	var s2 := um.spawn_unit(S, Vector2(5, 0))
	var s3 := um.spawn_unit(S, Vector2(10, 0))
	var w := um.spawn_unit(W, Vector2(15, 0))
	check(um.escorts().is_empty(), "varsayılan kapalı")
	check(um.set_escort(s1, true) and um.set_escort(s2, true), "iki asker eşlik eder")
	check(not um.set_escort(s3, true) and not s3.escort, "üçüncü asker reddedilir")
	check(um.escorts().size() == 2, "en çok 2 eşlikçi")
	check(um.set_escort(s1, true), "zaten eşlik eden yeniden açılabilir")
	check(not um.set_escort(w, true), "işçi eşlik edemez")
	check(s1.escort_slot == 0 and s2.escort_slot == 1, "eşlik sıraları")
	check(um.set_escort(s1, false) and um.set_escort(s3, true), "biri kapanınca yer açılır")
	check(s2.escort_slot == 0 and s3.escort_slot == 1, "sıralar yenilenir")
	um.change_role(S, W)
	var still := um.escorts()
	check(still.size() <= 2 and still.all(func(u: Unit) -> bool: return u.role == S), "işçiye dönen askerin eşliği kapanır")
	await _free_manager(um)
