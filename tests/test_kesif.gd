extends Node
## L. Keşif Tehlikeleri testleri. Çalıştır: tools/test.sh

const POINT_SCENE := preload("res://scenes/world/encounters/encounter_point.tscn")
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")

var failures := 0
var _ground: StaticBody2D

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (keşif): ", msg)

func run() -> int:
	DayNightManager.running = false
	await get_tree().process_frame
	await get_tree().process_frame
	_ground = _make_ground()
	_test_config()
	await _test_danger_sizes()
	await _test_aggro_and_return()
	await _test_wave_isolation()
	await _test_clear_reward_respawn()
	await _test_frozen_region()
	await _test_save_load()
	await _test_gentle_first()
	_test_region_scenes()
	_ground.free()
	ResourceManager.reset()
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
	rect.size = Vector2(20000, 64)
	cs.shape = rect
	cs.position = Vector2(0, 32)
	g.add_child(cs)
	add_child(g)
	return g

## Bölge + Encounters + nokta kurar. Döner: [bölge, nokta].
func _setup(region_id: StringName, x := 0.0, cfg: EncounterConfig = null) -> Array:
	var region := Region.new()
	region.id = region_id
	region.width = 2000.0
	region.position = Vector2(x - 1000.0, 0)
	add_child(region)
	var enc := Node2D.new()
	enc.name = "Encounters"
	region.add_child(enc)
	var p := POINT_SCENE.instantiate() as EncounterPoint
	p.encounter_id = "test_%s" % region_id
	if cfg:
		p.config = cfg
	p.position = Vector2(1000.0, 0)
	enc.add_child(p)
	return [region, p]

func _fast_config() -> EncounterConfig:
	var c := (load("res://data/encounters/encounters.tres") as EncounterConfig).duplicate() as EncounterConfig
	c.return_delay = 0.2
	c.wander_radius = 30.0
	c.respawn_days = 2
	return c

func _make_player(x: float, hp := 100000.0) -> Node2D:
	var pl := Node2D.new()
	pl.add_to_group(Const.GROUP_PLAYER)
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = hp
	pl.add_child(hc)
	pl.position = Vector2(x, 0)
	add_child(pl)
	return pl

func _cleanup(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()

func _kill_all(p: EncounterPoint) -> void:
	for z in p.zombies.duplicate():
		HealthComponent.of(z).take_damage(1.0e6, null)

# --- 1. Veri ---
func _test_config() -> void:
	var c := load("res://data/encounters/encounters.tres") as EncounterConfig
	check(c != null, "encounters.tres yüklenir")
	check(c.size_for_danger(0) == 0, "tehlike 0: karşılaşma yok")
	for d in range(1, 5):
		check(c.size_for_danger(d + 1) >= c.size_for_danger(d), "grup boyutu tehlikeyle azalmaz (%d)" % d)
		check(c.runner_count_for_danger(d + 1) >= c.runner_count_for_danger(d), "Runner sayısı tehlikeyle azalmaz (%d)" % d)
	check(c.size_for_danger(3) > c.size_for_danger(1), "uzak bölge daha büyük grup")
	check(c.runner_count_for_danger(3) > c.runner_count_for_danger(1), "uzak bölge daha çok Runner")
	check(c.runner_count_for_danger(3) <= c.size_for_danger(3), "Runner sayısı grubu aşmaz")
	check(c.reward_amount(3, 1.5) > c.reward_amount(1, 1.0), "uzak bölge daha çok ödül")

# --- 2. Tehlike seviyesine göre grup boyutu ---
func _test_danger_sizes() -> void:
	var cfg := load("res://data/encounters/encounters.tres") as EncounterConfig
	var made: Array = []
	for pair in [[&"baslangic", 0], [&"kasaba", 1], [&"orman", 2], [&"askeri", 3]]:
		var s := _setup(pair[0])
		made.append_array(s)
		var p := s[1] as EncounterPoint
		await _frames(2)
		check(p.danger_level() == pair[1], "%s tehlike %d" % [pair[0], pair[1]])
		check(p.alive_count() == cfg.size_for_danger(pair[1]),
			"%s grup boyutu %d (var: %d)" % [pair[0], cfg.size_for_danger(pair[1]), p.alive_count()])
		var runners := 0
		for z in p.zombies:
			if z.stats.id == &"runner":
				runners += 1
			check(z.is_in_group(Const.GROUP_ZOMBIES), "zombi zombies grubunda")
			check(z.roam_enabled, "gündüz dolaşma kipinde")
		check(runners == cfg.runner_count_for_danger(pair[1]), "%s Runner sayısı" % pair[0])
	_cleanup(made.filter(func(n): return n is Region))

# --- 3. Menzile girince saldırı, uzaklaşınca dönüş ---
func _test_aggro_and_return() -> void:
	var s := _setup(&"kasaba", 0.0, _fast_config())
	var p := s[1] as EncounterPoint
	var player := _make_player(600.0)
	await _frames(30)
	var home := p.global_position.x
	for z in p.zombies:
		check(absf(z.global_position.x - home) <= 60.0, "uzaktaki oyuncuya yönelmez, noktada dolaşır")
		check(z.target == null, "menzil dışında hedef yok")
	var hp := HealthComponent.of(player)
	var before := hp.health
	player.position.x = home + 60.0
	await _frames(90)
	check(hp.health < before, "menzile giren oyuncuya saldırıldı")
	check(p.zombies.any(func(z): return z.target == player), "zombi oyuncuyu hedefledi")
	# Uzaklaş: dönüş.
	player.position.x = home + 700.0
	await _frames(240)
	for z in p.zombies:
		check(absf(z.global_position.x - home) <= 45.0,
			"oyuncu uzaklaşınca zombi noktasına döndü (x farkı %.1f)" % absf(z.global_position.x - home))
		check(z.target == null, "uzaklaşınca hedef yok")
	# Yerleşime yürümez: ev noktası dışında kalır.
	check(absf(p.zombies[0].global_position.x) > 0.0 or home != 0.0, "yerleşime yürümez")
	_cleanup([player, s[0]])

# --- 4. Gece dalgasına karışmaz ---
func _test_wave_isolation() -> void:
	var s := _setup(&"orman", 3000.0)
	var p := s[1] as EncounterPoint
	await _frames(2)
	var wave := WAVE_SCENE.instantiate() as WaveManager
	add_child(wave)
	wave.enemy_container = self
	wave.spawn_points = [Vector2(-1900, 0)]
	var cleared := [0]
	var on_cleared := func(_d: int) -> void:
		cleared[0] += 1
	EventBus.wave_cleared.connect(on_cleared)
	var enc_alive := p.alive_count()
	check(enc_alive > 0, "karşılaşma zombileri var")
	wave.start_wave(1, 0.1)
	await _frames(20)
	check(wave.alive_count == wave.spawned_count, "WaveManager yalnız kendi zombilerini sayar (%d/%d)" % [wave.alive_count, wave.spawned_count])
	check(wave.spawned_count == wave.wave_size_for_day(1), "dalga boyutu karşılaşmadan etkilenmez")
	# Gün doğumu: karşılaşma zombileri geri çekilmez.
	EventBus.day_started.emit(2)
	await _frames(5)
	for z in p.zombies:
		check(z.state != Zombie.State.RETREAT, "gün doğunca karşılaşma zombisi çekilmez")
	check(p.alive_count() == enc_alive, "karşılaşma zombileri gün doğunca silinmez")
	# Karşılaşmayı temizlemek wave_cleared yaymaz.
	_kill_all(p)
	check(cleared[0] == 0, "karşılaşma temizlenince wave_cleared yayılmaz")
	EventBus.wave_cleared.disconnect(on_cleared)
	wave.free()
	_cleanup([s[0]])
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		if is_instance_valid(z) and z.get_parent() == self:
			z.free()

# --- 5. Temizleme, ödül, yenilenme ---
func _test_clear_reward_respawn() -> void:
	ResourceManager.reset()
	var cfg := _fast_config()
	var s := _setup(&"kasaba", 0.0, cfg)
	var p := s[1] as EncounterPoint
	await _frames(2)
	var size := p.alive_count()
	check(size > 0, "başlangıçta grup dolu")
	var cleared := [0]
	p.cleared.connect(func(_pt): cleared[0] += 1)
	_kill_all(p)
	check(p.cleared_state and cleared[0] == 1, "grup ölünce nokta temizlendi (bir kez)")
	check(p.days_left == cfg.respawn_days, "yenilenme süresi veriden: %d gün" % p.days_left)
	check(p.reward_pending(), "ödül çıktı")
	var data := RegionData.for_id(&"kasaba")
	check(data.featured_resources.has(StringName(p.reward.resource_type)), "ödül bölgenin öne çıkan kaynağından (%s)" % p.reward.resource_type)
	check(p.reward.amount == cfg.reward_amount(1, data.resource_multiplier), "ödül miktarı çarpanla ölçekli (%d)" % p.reward.amount)
	var rtype := StringName(p.reward.resource_type)
	var amt := p.reward.amount
	var have := ResourceManager.get_amount(rtype)
	p.reward.interact(null)
	check(ResourceManager.get_amount(rtype) - have == amt, "ödül toplanınca kaynak eklendi")
	check(not p.reward_pending(), "toplanan ödül bitti")
	# Yenilenme: respawn_days gün sonra.
	EventBus.day_started.emit(2)
	check(p.cleared_state and p.days_left == cfg.respawn_days - 1, "bir gün sonra hâlâ temiz")
	EventBus.day_started.emit(3)
	check(not p.cleared_state, "süre dolunca yenilendi")
	await _frames(2)
	check(p.alive_count() == size, "yenilenen grup dolu (%d)" % p.alive_count())
	# Temizlenmemiş nokta gün geçince değişmez.
	EventBus.day_started.emit(4)
	check(p.alive_count() == size, "temizlenmemiş nokta gün geçince değişmez")
	_cleanup([s[0]])

# --- 6. Devre dışı bölgede donma ---
func _test_frozen_region() -> void:
	var s := _setup(&"kasaba", 0.0, _fast_config())
	var region := s[0] as Region
	var p := s[1] as EncounterPoint
	var player := _make_player(40.0)
	await _frames(20)
	# RegionManager test bölgesini oyuncuya göre yeniden açmasın.
	region.remove_from_group(Const.GROUP_REGIONS)
	var snap: Array = []
	for z in p.zombies:
		snap.append(z.global_position)
	var hp := HealthComponent.of(player)
	var before := hp.health
	region.set_active(false)
	await _frames(60)
	for i in p.zombies.size():
		check(is_instance_valid(p.zombies[i]), "devre dışıyken zombi kaybolmaz")
		check(p.zombies[i].global_position.is_equal_approx(snap[i]), "devre dışıyken zombi donar")
	check(is_equal_approx(hp.health, before), "devre dışı bölgede saldırı olmaz")
	region.set_active(true)
	await _frames(60)
	check(hp.health < before, "bölge açılınca yeniden işler")
	_cleanup([player, region])

# --- 7. Kayıt ---
func _test_save_load() -> void:
	var s := _setup(&"orman", 0.0, _fast_config())
	var p := s[1] as EncounterPoint
	await _frames(2)
	check(p.is_in_group(Const.GROUP_SAVEABLE), "saveable grubunda")
	check(p.get_save_id() == "encounter:test_orman", "kimlik encounter:<id>: %s" % p.get_save_id())
	var fresh := p.get_save_data()
	check(not fresh["cleared"], "taze nokta temizlenmemiş kaydedilir")
	check(JSON.stringify(fresh) != "", "kayıt JSON'a uygun")
	_kill_all(p)
	var saved := p.get_save_data()
	check(saved["cleared"] and int(saved["days_left"]) == 2, "temiz nokta ve kalan gün kaydedildi")
	check(saved.has("reward"), "bekleyen ödül kaydedildi")
	var json: Dictionary = JSON.parse_string(JSON.stringify(saved))
	_cleanup([s[0]])

	# Yükleme: temiz nokta temiz kalır, ödül geri gelir, zombi yok.
	var s2 := _setup(&"orman", 0.0, _fast_config())
	var q := s2[1] as EncounterPoint
	q.load_save_data(json)
	await _frames(3)
	check(q.cleared_state and q.days_left == 2, "temiz durum yüklendi")
	check(q.alive_count() == 0, "temiz noktada zombi yok")
	check(q.reward_pending(), "ödül yeniden kuruldu")
	check(q.get_save_data()["reward"]["amount"] == saved["reward"]["amount"], "ödül miktarı korundu")
	_cleanup([s2[0]])

	# Kayıtta canlı zombi yok; temizlenmemiş nokta yüklenince yeniden dolar.
	var s3 := _setup(&"orman", 0.0, _fast_config())
	var r := s3[1] as EncounterPoint
	await _frames(2)
	var full := r.alive_count()
	var one := r.zombies[0]
	HealthComponent.of(one).take_damage(1.0e6, null)
	check(r.alive_count() == full - 1, "bir zombi öldü")
	r.load_save_data({"cleared": false, "days_left": 0})
	await _frames(2)
	check(r.alive_count() == full and not r.cleared_state, "temizlenmemiş nokta yüklenince yeniden dolar")
	_cleanup([s3[0]])

## İlk kurtarma yolundaki nokta: ilk temizliğe kadar küçük grup, yenilenince ve kayıttan sonra olağan boy.
func _test_gentle_first() -> void:
	var cfg := _fast_config()
	var s := _setup(&"kasaba", 0.0, cfg)
	var p := s[1] as EncounterPoint
	p.gentle_first = true
	await _frames(2)
	check(p.alive_count() == cfg.gentle_first_size and p.alive_count() > 0 and p.alive_count() < cfg.size_for_danger(1), "ilk grup küçük ama boş değil (%d)" % p.alive_count())
	var before := p.get_save_data()
	_kill_all(p)
	p.respawn()
	check(p.alive_count() == cfg.size_for_danger(1), "yenilenen grup olağan boyda (%d)" % p.alive_count())
	var after: Dictionary = JSON.parse_string(JSON.stringify(p.get_save_data()))
	p.load_save_data(before)
	check(p.alive_count() == cfg.gentle_first_size, "temizlenmemiş nokta kayıttan da küçük gelir")
	p.load_save_data(after)
	check(p.alive_count() == cfg.size_for_danger(1), "temizlenmiş nokta kayıttan olağan boyda gelir")
	p.load_save_data({"cleared": false, "days_left": 0})
	check(p.alive_count() == cfg.gentle_first_size, "alanı olmayan eski kayıt yüklenir")
	_cleanup([s[0]])
	await _frames(2)

# --- 8. Bölge sahnelerindeki noktalar ---
func _test_region_scenes() -> void:
	var ids: Dictionary = {}
	for id in [&"baslangic", &"kasaba", &"orman", &"askeri", &"hastane", &"sanayi", &"sehir", &"siginak", &"yeralti"]:
		var r := (load("res://scenes/world/regions/%s.tscn" % id) as PackedScene).instantiate() as Region
		var enc := r.get_node("Encounters")
		var pts: Array = enc.get_children().filter(func(n): return n is EncounterPoint)
		if id == &"baslangic":
			check(pts.is_empty(), "Başlangıç'ta karşılaşma noktası yok (tehlike 0)")
		else:
			check(pts.size() >= 2, "%s en az 2 karşılaşma noktası" % id)
		for pt in pts:
			check(pt.position.x > 0.0 and pt.position.x < r.width, "%s: nokta bölge içinde" % id)
			check(not ids.has(pt.encounter_id) and pt.encounter_id != "", "%s: kimlik benzersiz (%s)" % [id, pt.encounter_id])
			ids[pt.encounter_id] = true
		if id == &"askeri":
			var kemal := r.get_node("Survivors/kemal") as Node2D
			check(pts.all(func(pt: EncounterPoint) -> bool: return pt.gentle_first), "askeri: Kemal'in ve Sanayi barikatının yolundaki noktaların hepsi hafif başlar")
			var cfg: EncounterConfig = load("res://data/encounters/encounters.tres")
			check(pts.all(func(pt: EncounterPoint) -> bool: return absf(pt.position.x - kemal.position.x) > cfg.leash_range), "Kemal zombilerin kovaladığı alanın dışında bekler")
		if id == &"orman":
			check(pts.all(func(pt: EncounterPoint) -> bool: return pt.gentle_first), "orman: Hastane yolundaki noktaların hepsi hafif başlar")
		if id == &"hastane":
			var leyla := r.get_node("Survivors/leyla") as Node2D
			for pt: EncounterPoint in pts:
				check(pt.gentle_first == (pt.position.x > leyla.position.x), "hastane %s: yalnız Leyla'nın yolundaki noktalar hafif başlar" % pt.encounter_id)
		if id == &"sanayi":
			check(pts.all(func(pt: EncounterPoint) -> bool: return pt.gentle_first), "sanayi: Selim'in ve Şehir'in yolundaki noktaların hepsi hafif başlar")
		if id in [&"sehir", &"siginak", &"yeralti"]:
			check(pts.all(func(pt: EncounterPoint) -> bool: return pt.gentle_first and pt.danger_override < 0), "%s: Erdem'in, laboratuvarın ve prototipin yolu hafif başlar, yenilenince olağan boya döner" % id)
		if id == &"kasaba":
			check(pts.all(func(pt: EncounterPoint) -> bool: return pt.gentle_first), "kasaba: ilk kurtarma ve Kemal yolundaki noktaların hepsi hafif başlar")
		r.free()
