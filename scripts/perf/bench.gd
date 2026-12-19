class_name PerfBench
extends Node
## Ölçüm sahnesi (T, GDD 17.6). Sahne: scenes/bench/bench.tscn, koşturucu: tools/bench/run_bench.sh.
##
## Gerçek haritayı (`test_map.tscn`) açar ve en ağır gece senaryosunu kurar:
##   - tüm inşa noktalarında binalar hazır,
##   - `unit_count` birlik (işçi, asker, doktor, mühendis karışık),
##   - `zombie_count` zombi (tüm türler; ölen zombinin yerine yenisi doğar, sayı sabit kalır),
##   - gece (sabah gelmez), oyuncu ve binalar ölmez, mühimmat bitmez (senaryo koşu boyunca aynı kalsın diye).
## `warmup_sec` ısınmadan sonra `measure_sec` boyunca ölçer ve sonucu yazdırır (isteğe bağlı JSON).
##
## Komut satırı (Godot'tan sonra `--` ile): `--seconds=15 --warmup=2 --out=/yol/sonuc.json --quality=0..2`
## `--uncapped` (varsayılan açık): FPS sınırı ve dikey eşitleme kapatılır, kare süresi gerçek maliyeti gösterir.
## B3 ekleri:
##   `--scenario=night|explore`: `explore` gündüz keşfi: dalga yok, oyuncu `--from` ile `--to` arasında
##     (varsayılan Sanayi-Şehir, 6600..12000) koşu hızında gidip gelir; bölge içerikleri uyanır/uyur.
##   `--regions=chunk|region|off`: bölgesel yükleme (B3 parça düzeyi) / yalnız bölge düzeyi (önceki) / kapalı.
## Sonuçta `active_nodes_avg` (işlem gören düğüm), `visible_items_avg`, `physics_active_avg` de yazılır.

const MAP_SCENE := "res://scenes/world/test_map.tscn"
const KINDS: Array[StringName] = [&"walker", &"runner", &"brute", &"spitter"]
## Tür karışımı (zombie_count'a oranlanır): yürüyen ağırlıklı, her türden en az bir tane.
const KIND_WEIGHTS := {&"walker": 0.5, &"runner": 0.25, &"brute": 0.1, &"spitter": 0.15}
const ROLE_MIX := {Const.ROLE_WORKER: 0.4, Const.ROLE_SOLDIER: 0.4, Const.ROLE_DOCTOR: 0.1, Const.ROLE_ENGINEER: 0.1}

@export var zombie_count := 60
@export var unit_count := 25
@export var warmup_sec := 2.0
@export var measure_sec := 15.0
## true: ölçüm bitince oyundan çıkar (koşturucu ve test için).
@export var quit_when_done := true
## Zombiler duvarların dışında bu aralıkta doğar (|x|), çatışma hemen başlasın diye.
@export var spawn_min_x := 420.0
@export var spawn_max_x := 1300.0

signal finished(result: Dictionary)

## true: T optimizasyonları kapalı (hedef önbelleği yok, her karede arama). Önce/sonra karşılaştırması için.
var legacy := false
var scenario := "night"
var regions_mode := "chunk"
var explore_from := 6600.0
var explore_to := 12000.0
var explore_speed := 150.0
var _explore_dir := 1.0
var _active_nodes: PackedFloat32Array = []
var _visible_items: PackedFloat32Array = []
var _physics_active: PackedFloat32Array = []
var _sample_timer := 0.0

var map: Node = null
var _prev_scene: Node = null
var result: Dictionary = {}
var out_path := ""
var _wave: WaveManager = null
var _units: Node = null
var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0
var _measuring := false
var _done := false
var _last_usec := 0
var _frame_ms: PackedFloat32Array = []
var _physics_ms: PackedFloat32Array = []
var _process_ms: PackedFloat32Array = []
var _last_physics_frame := 0
var _peak_nodes := 0
var _peak_objects := 0
var _peak_mem := 0.0
var _draw_calls: PackedFloat32Array = []
var _respawned := 0
var _heal_timer := 0.0

var _default_chunk_margin := 900.0

func _ready() -> void:
	_rng.seed = 7
	_default_chunk_margin = RegionManager.chunk_margin
	_parse_args()
	if legacy:
		TargetIndex.enabled = false
		get_tree().node_added.connect(_on_node_added)
	# Kayıt dosyasına dokunma: ölçüm ayrı klasöre yazar (zaten ana sahne değil, otomatik kayıt yapılmaz).
	SaveManager.save_dir = "user://bench_save"
	SaveManager.delete_save()
	_setup.call_deferred()

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		var key := kv[0]
		var val := kv[1] if kv.size() > 1 else ""
		match key:
			"seconds":
				measure_sec = maxf(float(val), 0.5)
			"warmup":
				warmup_sec = maxf(float(val), 0.0)
			"out":
				out_path = val
			"zombies":
				zombie_count = maxi(int(val), 0)
			"units":
				unit_count = maxi(int(val), 0)
			"quality":
				Settings.set_quality(int(val))
			"legacy":
				legacy = true
			"scenario":
				scenario = val
			"regions":
				regions_mode = val
			"from":
				explore_from = float(val)
			"to":
				explore_to = float(val)

func _setup() -> void:
	Engine.max_fps = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# Önceki sahnelerden kalan genel durum (test içinden koşunca) senaryoyu bozmasın.
	_reset_globals()
	map = (load(MAP_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child(map)
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = map
	await get_tree().process_frame
	await get_tree().process_frame
	_wave = map.get_node_or_null("Systems/WaveManager") as WaveManager
	_units = map.get_node_or_null("Systems/UnitManager")
	RegionManager.enabled = regions_mode != "off"
	RegionManager.chunk_margin = 0.0 if regions_mode == "region" else _default_chunk_margin
	PerfQuality.apply_engine(get_tree())
	PerfQuality.apply_groups(get_tree())
	_build_all()
	_spawn_units()
	if scenario == "explore":
		# Gündüz, akşam gelmesin; dalga yok. Oyuncu bölgeler arasında koşar.
		DayNightManager.phase = DayNightManager.Phase.DAY
		DayNightManager.phase_time = 0.0
		DayNightManager.day_length = 1.0e9
		var p := _player()
		if p:
			p.global_position.x = explore_from
		RegionManager.refresh()
	else:
		# Gece, sabah gelmesin; dalga yöneticisi kendi dalgasını başlatmasın (sayıyı biz tutarız).
		DayNightManager.phase = DayNightManager.Phase.NIGHT
		DayNightManager.phase_time = 0.0
		DayNightManager.night_length = 1.0e9
		for i in zombie_count:
			_spawn_zombie(i)
	EventBus.zombie_died.connect(_on_zombie_died)
	_last_usec = Time.get_ticks_usec()

## Tüm inşa noktalarına binayı hemen kurar.
func _build_all() -> void:
	for s in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var site := s as BuildSite
		if site and site.building == null and site.building_data and site.building_data.scene:
			site._spawn_building(-1.0)

func _spawn_units() -> void:
	if _units == null or not _units.has_method("spawn_unit"):
		return
	var have: int = _units.get_units().size()
	var roles: Array[StringName] = []
	for r: StringName in ROLE_MIX:
		for i in int(round(unit_count * float(ROLE_MIX[r]))):
			roles.append(r)
	while roles.size() < unit_count:
		roles.append(Const.ROLE_WORKER)
	for i in range(have, unit_count):
		var x := _rng.randf_range(-250.0, 250.0)
		_units.spawn_unit(roles[i % roles.size()], Vector2(x, 0.0))

func _kind_for(i: int) -> StringName:
	# Ağırlıklara göre deterministik sıra.
	var n := maxi(zombie_count, 1)
	var acc := 0.0
	var f := (float(i % n) + 0.5) / float(n)
	for k in KINDS:
		acc += float(KIND_WEIGHTS[k])
		if f <= acc:
			return k
	return &"walker"

func _spawn_zombie(i: int) -> void:
	if _wave == null:
		return
	var side := i % 2
	var z := _wave._spawn_one(_wave.config.stats_for(_kind_for(i)), side)
	var dir := -1.0 if side == 0 else 1.0
	var x := dir * _rng.randf_range(spawn_min_x, spawn_max_x)
	z.global_position = Vector2(x, 0.0)
	z.set_meta(&"bench_index", i)

func _on_node_added(n: Node) -> void:
	if n is Zombie or n is Unit:
		n.set(&"retarget_interval", 0.0)

func _on_zombie_died(z: Node) -> void:
	if _done or not is_instance_valid(z):
		return
	_respawned += 1
	_spawn_zombie.call_deferred(int(z.get_meta(&"bench_index", _respawned)))

func _process(delta: float) -> void:
	if map == null or _done:
		return
	var now := Time.get_ticks_usec()
	var frame := float(now - _last_usec) / 1000.0
	_last_usec = now
	_elapsed += delta
	_keep_alive(delta)
	if scenario == "explore":
		_move_player(delta)
	if not _measuring:
		if _elapsed >= warmup_sec:
			_measuring = true
			_elapsed = 0.0
		return
	_frame_ms.append(frame)
	_process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	var pf := Engine.get_physics_frames()
	if pf != _last_physics_frame:
		_last_physics_frame = pf
		_physics_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_peak_nodes = maxi(_peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	_peak_objects = maxi(_peak_objects, int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	_peak_mem = maxf(_peak_mem, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	_draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_physics_active.append(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS))
	# Düğüm sayımı pahalı (tüm ağaç): saniyede 2 kez örneklenir.
	_sample_timer -= delta
	if _sample_timer <= 0.0:
		_sample_timer = 0.5
		var acc := [0, 0]
		_count_nodes(map, acc)
		_active_nodes.append(acc[0])
		_visible_items.append(acc[1])
	if _elapsed >= measure_sec:
		_finish()

## Oyuncu ve binalar ölmesin, mühimmat bitmesin: senaryo ölçüm boyunca aynı kalır (Game Over, AI'yı durdururdu).
func _keep_alive(delta: float) -> void:
	_heal_timer -= delta
	if _heal_timer > 0.0:
		return
	_heal_timer = 0.5
	# Mühimmat bitmesin: askerler hep ateş etsin (geç oyun gecesi; öldürme sayısı karşılaştırılabilir kalsın).
	if ResourceManager.get_amount(Const.RES_AMMO) < 50:
		ResourceManager.add(Const.RES_AMMO, 50)
	for g in [Const.GROUP_PLAYER, Const.GROUP_BUILDINGS]:
		for n in get_tree().get_nodes_in_group(g):
			var hc := HealthComponent.of(n)
			if hc and not hc.is_dead:
				hc.set_health(hc.max_health)

func _finish() -> void:
	_done = true
	var frames := _frame_ms.size()
	result = {
		"display": DisplayServer.get_name(),
		"legacy": legacy,
		"quality": int(Settings.quality),
		"seconds": snappedf(measure_sec, 0.01),
		"frames": frames,
		"fps": snappedf(frames / maxf(measure_sec, 0.001), 0.1),
		"frame_avg_ms": _avg(_frame_ms),
		"frame_p99_ms": _pct(_frame_ms, 0.99),
		"frame_max_ms": _max(_frame_ms),
		"process_avg_ms": _avg(_process_ms),
		"physics_avg_ms": _avg(_physics_ms),
		"physics_p99_ms": _pct(_physics_ms, 0.99),
		"physics_max_ms": _max(_physics_ms),
		"physics_ticks": _physics_ms.size(),
		"draw_calls_avg": _avg(_draw_calls),
		"nodes_peak": _peak_nodes,
		"objects_peak": _peak_objects,
		"memory_static_mb": snappedf(_peak_mem, 0.1),
		"zombies_alive": get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES).size(),
		"units_alive": get_tree().get_nodes_in_group(Const.GROUP_UNITS).size(),
		"buildings": get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS).size(),
		"zombies_respawned": _respawned,
		"game_over": GameState.is_game_over,
		"scenario": scenario,
		"regions": regions_mode,
		"active_nodes_avg": _avg(_active_nodes),
		"visible_items_avg": _avg(_visible_items),
		"physics_active_avg": _avg(_physics_active),
		"sleeping_chunks": RegionManager.sleeping_chunks,
	}
	print("BENCH ", JSON.stringify(result))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(result, "\t"))
	finished.emit(result)
	if quit_when_done:
		get_tree().quit()

func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D

## Keşif senaryosu: oyuncu iki nokta arasında koşu hızında gidip gelir (girdi yerine doğrudan konum).
func _move_player(delta: float) -> void:
	var p := _player()
	if p == null:
		return
	var x := p.global_position.x + _explore_dir * explore_speed * delta
	if x >= explore_to:
		x = explore_to
		_explore_dir = -1.0
	elif x <= explore_from:
		x = explore_from
		_explore_dir = 1.0
	p.global_position.x = x

## İşlem gören düğüm ve ağaçta görünür çizim öğesi sayısı.
static func _count_nodes(n: Node, acc: Array) -> void:
	if n.can_process():
		acc[0] += 1
	var ci := n as CanvasItem
	if ci:
		if not ci.visible:
			return
		acc[1] += 1
	for c in n.get_children():
		_count_nodes(c, acc)

## Haritayı kaldırır ve değiştirilen genel durumu geri yükler (test içinden kısa koşu için).
func cleanup() -> void:
	_done = true
	if EventBus.zombie_died.is_connected(_on_zombie_died):
		EventBus.zombie_died.disconnect(_on_zombie_died)
	if is_instance_valid(map):
		if get_tree().current_scene == map:
			get_tree().current_scene = _prev_scene if is_instance_valid(_prev_scene) else null
		# Hemen ağaçtan çıkar: aradaki karede RegionManager vb. silinecek düğümleri yeniden görmesin.
		map.get_parent().remove_child(map)
		map.queue_free()
	map = null
	TargetIndex.enabled = true
	_reset_globals()
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	DayNightManager.reset()
	DayNightManager.night_length = Balance.NIGHT_LENGTH_SEC
	DayNightManager.day_length = Balance.DAY_LENGTH_SEC
	RegionManager.enabled = true
	RegionManager.chunk_margin = _default_chunk_margin
	SaveManager.save_dir = "user://save"
	Settings.apply()
	PerfQuality.apply_engine(get_tree())

func _reset_globals() -> void:
	ResourceManager.reset()
	GameState.reset()
	JobBoard.reset()
	RegionManager.reset()
	StoryState.reset()
	TechManager.reset()

static func _avg(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for v in a:
		s += v
	return snappedf(s / a.size(), 0.001)

static func _max(a: PackedFloat32Array) -> float:
	var m := 0.0
	for v in a:
		m = maxf(m, v)
	return snappedf(m, 0.001)

static func _pct(a: PackedFloat32Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return snappedf(s[clampi(int(p * (s.size() - 1)), 0, s.size() - 1)], 0.001)
