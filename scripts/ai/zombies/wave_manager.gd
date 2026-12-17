class_name WaveManager
extends Node
## Gece dalgaları (GDD 4.2, 4.3). Sahne: scenes/systems/wave_manager.tscn, test haritasında `Systems` altında.
##
## - `night_started(day)` gelince dalga başlar: `wave_started(day, sayı)` yayılır.
## - Zombiler iki doğum noktasından sırayla (sol/sağ), gecenin ilk `spawn_window_fraction` kısmına
##   yayılarak doğar. Sayı ve Runner oranı güne göre artar (WaveConfig).
## - Dalganın tüm zombileri doğup öldürülünce `wave_cleared(day)` yayılır.
## - Gün doğunca kalan doğumlar iptal edilir; hayattakiler kendileri çekilir (Zombie.retreat).
##   Bu durumda `wave_cleared` yayılmaz (dalga temizlenmedi, atlatıldı).
## `zombie_died` sinyalini zombinin kendisi yayar (MIMARI: ölen nesne kendi sinyalini yollar).

@export var config: WaveConfig
@export var zombie_scene: PackedScene
@export var enemy_container_path := NodePath("../../Enemies")
@export var spawn_left_path := NodePath("../../ZombieSpawnLeft")
@export var spawn_right_path := NodePath("../../ZombieSpawnRight")
## Doğum noktaları bulunamazsa kullanılacak x değerleri (MIMARI: -1900 / +1900).
@export var fallback_spawn_x := 1900.0

## Doğum konumları; sırayla dönülür. _ready'de işaretçilerden doldurulur, testte elle verilebilir.
var spawn_points: Array[Vector2] = []
## Zombilerin ekleneceği düğüm.
var enemy_container: Node = null

var current_day := 0
var wave_active := false
var spawned_count := 0
## Bu dalganın hâlâ sahnede olan zombileri (önceki gecelerden çekilmekte olanlar sayılmaz).
var alive_count := 0
var _wave_zombies: Array[Zombie] = []
var _queue: Array[ZombieStats] = []
var _spawn_interval := 1.0
var _spawn_timer := 0.0
var _next_point := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	if config == null:
		config = load("res://data/zombies/wave_config.tres")
	if zombie_scene == null:
		zombie_scene = load("res://scenes/enemies/zombie.tscn")
	if spawn_points.is_empty():
		for path in [spawn_left_path, spawn_right_path]:
			var m := get_node_or_null(path) as Node2D
			if m:
				spawn_points.append(m.global_position)
		if spawn_points.is_empty():
			spawn_points = [Vector2(-fallback_spawn_x, 0), Vector2(fallback_spawn_x, 0)]
	if enemy_container == null:
		enemy_container = get_node_or_null(enemy_container_path)
		if enemy_container == null:
			enemy_container = get_parent()
	_rng.randomize()
	EventBus.night_started.connect(start_wave)
	EventBus.day_started.connect(_on_day_started)

func wave_size_for_day(day: int) -> int:
	return config.wave_size(day)

func runner_count_for_day(day: int) -> int:
	return config.runner_count(day)

## Dalgayı başlatır. Normalde night_started ile çağrılır; test için doğrudan çağrılabilir.
## `spawn_window_sec` < 0 ise gece süresinden hesaplanır.
func start_wave(day: int, spawn_window_sec := -1.0) -> void:
	current_day = day
	var count := wave_size_for_day(day)
	var runners := runner_count_for_day(day)
	_queue.clear()
	for i in count:
		_queue.append(config.runner_stats if i < runners else config.walker_stats)
	_shuffle(_queue)
	if spawn_window_sec < 0.0:
		spawn_window_sec = DayNightManager.night_length * config.spawn_window_fraction
	_spawn_interval = spawn_window_sec / float(count)
	_spawn_timer = 0.0
	spawned_count = 0
	alive_count = 0
	_wave_zombies.clear()
	wave_active = true
	EventBus.wave_started.emit(day, count)

func _process(delta: float) -> void:
	if not wave_active or _queue.is_empty():
		return
	_spawn_timer -= delta * DayNightManager.time_scale
	while _spawn_timer <= 0.0 and not _queue.is_empty():
		_spawn_one(_queue.pop_front())
		_spawn_timer += _spawn_interval

func _spawn_one(stats: ZombieStats) -> Zombie:
	var z := zombie_scene.instantiate() as Zombie
	z.stats = stats
	var p := spawn_points[_next_point % spawn_points.size()]
	_next_point += 1
	z.position = p
	z.spawn_x = p.x
	z.tree_exiting.connect(_on_zombie_gone.bind(z))
	enemy_container.add_child(z)
	z.global_position = p
	spawned_count += 1
	_wave_zombies.append(z)
	alive_count = _wave_zombies.size()
	return z

## Zombi sahneden çıkarken. Dalga yalnızca son zombisi ÖLDÜRÜLÜRSE temizlenmiş sayılır;
## çekilme veya sahne kapanışı (DEAD olmayan çıkış) wave_cleared yaymaz.
func _on_zombie_gone(z: Zombie) -> void:
	if not _wave_zombies.has(z):
		return
	_wave_zombies.erase(z)
	alive_count = _wave_zombies.size()
	if wave_active and _queue.is_empty() and alive_count == 0 and z.state == Zombie.State.DEAD:
		wave_active = false
		EventBus.wave_cleared.emit(current_day)

func _on_day_started(_day: int) -> void:
	# Gün doğdu: doğmamış zombiler iptal, yaşayanlar kendileri çekilir (Zombie._on_day_started).
	wave_active = false
	_queue.clear()
	_wave_zombies.clear()
	alive_count = 0

func _shuffle(arr: Array[ZombieStats]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := arr[i]
		arr[i] = arr[j]
		arr[j] = t
