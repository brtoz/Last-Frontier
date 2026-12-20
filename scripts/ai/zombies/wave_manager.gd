class_name WaveManager
extends Node
## Gece dalgaları (GDD 4.2, 4.3). Sahne: scenes/systems/wave_manager.tscn, test haritasında `Systems` altında.
##
## - `night_started(day)` gelince dalga başlar: `wave_started(day, sayı)` yayılır.
## - Zombiler iki doğum noktasından (0: sol, 1: sağ), gecenin ilk `spawn_window_fraction` kısmına
##   yayılarak, birden çok GRUP hâlinde doğar. Sayı, tür karışımı (Walker/Runner/Brute/Spitter), iki
##   yönden geliş oranı ve grup sayısı güne ve hikâye bölümüne göre artar (WaveConfig).
## - `denek0_gecesi` bayrağı varsa ve `denek0_olduruldu` yoksa dalgaya Denek 0 katılır.
## - `final_gecesi` bayrağı varsa (ve `final_gecesi_tamam` yoksa) o gece en büyük dalga gelir (iki yönden,
##   tüm türler); dalga temizlenince `final_gecesi_tamam` bayrağı konur. Final gecesi temizlenene kadar
##   sabah olmaz (`DayNightManager.night_hold`, güvenlik sınırı aşılırsa ertesi gece tekrar).
## - Dalganın tüm zombileri doğup öldürülünce `wave_cleared(day)` yayılır.
## - Gün doğunca kalan doğumlar iptal edilir; hayattakiler kendileri çekilir (Zombie.retreat).
##   Bu durumda `wave_cleared` yayılmaz (dalga temizlenmedi, atlatıldı).
## `zombie_died` sinyalini zombinin kendisi yayar (MIMARI: ölen nesne kendi sinyalini yollar).

## GDD 9.4: sıradan dalga yerleşim nüfusuna göre ölçeklensin mi (WaveConfig.settlement_factor).
@export var scale_with_settlement := true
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
## Bu dalga final dalgası mı?
var is_final := false
## Son başlatılan dalganın planı: [{stats, side, time}] (time: dalga başından sn, oyun süresiyle).
var plan: Array[Dictionary] = []
var denek0_in_wave := false
## Bu dalgaya `add_extra` ile eklenen zombi sayısı (X2).
var extra_count := 0
## Henüz başlamamış dalgaya bekleyen ek saldırılar: [{kinds, side, delay_frac}] (X2).
var _pending_extra: Array[Dictionary] = []
var _wave_zombies: Array[Zombie] = []
var _elapsed := 0.0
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
	return config.wave_size(day, StoryState.chapter)

func runner_count_for_day(day: int) -> int:
	return config.runner_count(day, StoryState.chapter)

## Denek 0 bu gece gelir mi (bayrak kondu, henüz öldürülmedi)?
func denek0_due() -> bool:
	return StoryState.has_flag(&"denek0_gecesi") and not StoryState.has_flag(&"denek0_olduruldu")

## Bu gece final dalgası mı?
func final_due() -> bool:
	return StoryState.has_flag(&"final_gecesi") and not StoryState.has_flag(&"final_gecesi_tamam")

## Dalga planını kurar (saf hesap; sahneye dokunmaz). Normal dalga: gün + bölüm; final: en büyük dalga.
## Karışık tür listesini katsayıya göre kısaltır ya da (rastgele türleri yineleyerek) uzatır; en az 1.
func _scale_kinds(kinds: Array[StringName], factor: float) -> void:
	if kinds.is_empty() or is_equal_approx(factor, 1.0):
		return
	var want := maxi(1, roundi(float(kinds.size()) * factor))
	while kinds.size() > want:
		kinds.pop_back()
	var i := 0
	while kinds.size() < want:
		kinds.append(kinds[i % kinds.size()])
		i += 1

func build_plan(day: int, chapter: int, final: bool, with_denek0: bool, window_sec: float) -> Array[Dictionary]:
	var comp: Dictionary = config.final_composition() if final else config.composition(day, chapter)
	var kinds: Array[StringName] = []
	for kind in [&"walker", &"runner", &"brute", &"spitter"]:
		for i in int(comp.get(kind, 0)):
			kinds.append(kind)
	_shuffle_kinds(kinds)
	if not final and scale_with_settlement:
		_scale_kinds(kinds, config.settlement_factor(Settlement.population()))
	var groups := config.final_groups if final else config.group_count(day)
	groups = clampi(groups, 1, maxi(kinds.size(), 1))
	var second := 0.5 if final else config.second_side_ratio(day, chapter)
	var out: Array[Dictionary] = []
	var group_len := window_sec / float(groups)
	var per_group := int(ceil(float(kinds.size()) / float(groups)))
	for g in groups:
		var members := kinds.slice(g * per_group, mini((g + 1) * per_group, kinds.size()))
		var n_second := int(round(float(members.size()) * second))
		var primary := (day + g) % 2
		for i in members.size():
			var side := (1 - primary) if i < n_second else primary
			# Grup üyeleri grup süresinin ilk yarısında art arda doğar.
			var t := float(g) * group_len + group_len * 0.5 * float(i) / float(maxi(members.size(), 1))
			out.append({"stats": config.stats_for(members[i]), "side": side, "time": t})
	if with_denek0:
		out.append({"stats": config.stats_for(&"denek0"), "side": day % 2, "time": window_sec * 0.5})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["time"]) < float(y["time"]))
	return out

## A4 (Telsiz Yükselticisi): bugünün gecesindeki dalganın geleceği doğum noktaları (0 sol, 1 sağ),
## zombi sayısı çoktan aza (ilk eleman ana yön). Gece de bu gecenin dalgasını verir. Saf hesap, zar
## atmaz: `build_plan`'ın yön kuralıyla aynı (final, Denek 0 ve henüz başlamamış ek saldırılar dahil).
func next_wave_sides() -> Array[int]:
	var day := DayNightManager.day
	var counts := wave_side_counts(day, StoryState.chapter, final_due(), denek0_due())
	for e in _pending_extra:
		var side := int(e["side"]) % 2
		for k in e["kinds"]:
			counts[side] += int(e["kinds"][k])
	var out: Array[int] = []
	for s in [0, 1]:
		if counts[s] > 0:
			out.append(s)
	if out.size() == 2 and counts[1] > counts[0]:
		out.reverse()
	return out

## Dalganın yönlere göre zombi sayısı [sol, sağ] (build_plan ile aynı dağılım, karıştırmasız).
func wave_side_counts(day: int, chapter: int, final: bool, with_denek0: bool) -> Array[int]:
	var comp: Dictionary = config.final_composition() if final else config.composition(day, chapter)
	var total := 0
	for kind in [&"walker", &"runner", &"brute", &"spitter"]:
		total += int(comp.get(kind, 0))
	var groups := clampi(config.final_groups if final else config.group_count(day), 1, maxi(total, 1))
	var second := 0.5 if final else config.second_side_ratio(day, chapter)
	var per_group := int(ceil(float(total) / float(groups)))
	var counts: Array[int] = [0, 0]
	for g in groups:
		var n := maxi(mini((g + 1) * per_group, total) - g * per_group, 0)
		var n_second := int(round(float(n) * second))
		var primary := (day + g) % 2
		counts[1 - primary] += n_second
		counts[primary] += n - n_second
	if with_denek0:
		counts[day % 2] += 1
	return counts

## Dalgayı başlatır. Normalde night_started ile çağrılır; test için doğrudan çağrılabilir.
## `spawn_window_sec` < 0 ise gece süresinden hesaplanır.
func start_wave(day: int, spawn_window_sec := -1.0) -> void:
	current_day = day
	if spawn_window_sec < 0.0:
		spawn_window_sec = DayNightManager.night_length * config.spawn_window_fraction
	is_final = final_due()
	denek0_in_wave = denek0_due()
	plan = build_plan(day, StoryState.chapter, is_final, denek0_in_wave, spawn_window_sec)
	extra_count = 0
	for e in _pending_extra:
		extra_count += _append_extra(e["kinds"], int(e["side"]), float(e["delay_frac"]), spawn_window_sec, 0.0)
	_pending_extra.clear()
	_elapsed = 0.0
	spawned_count = 0
	alive_count = 0
	_wave_zombies.clear()
	wave_active = true
	# KARARLAR 38: final gecesi, dalga temizlenene kadar sabaha geçmez.
	DayNightManager.night_hold = is_final
	EventBus.wave_started.emit(day, plan.size())

## Resmî ek saldırı (X2, Q isteği): `kinds` = {"walker": 6, "runner": 4, ...}, `side` doğum noktası
## (0 sol, 1 sağ), `delay_frac` gece doğum penceresinin hangi oranında başladığı (zombiler pencerenin
## %30'una yayılır). Dalga henüz başlamadıysa bir sonraki `start_wave`'e eklenir ve `wave_started`
## sayısına girer; bu gecenin dalgası sürüyorsa (ya da bu gece başlayıp temizlendiyse) hemen plana eklenir.
## Döner: eklenen zombi sayısı.
func add_extra(kinds: Dictionary, side: int, delay_frac: float) -> int:
	var n := 0
	for k in kinds:
		n += maxi(int(kinds[k]), 0)
	if n == 0:
		return 0
	var tonight := DayNightManager.is_night() and current_day == DayNightManager.day and current_day > 0
	if not (wave_active or tonight):
		_pending_extra.append({"kinds": kinds.duplicate(), "side": side, "delay_frac": delay_frac})
		return n
	var window := DayNightManager.night_length * config.spawn_window_fraction
	n = _append_extra(kinds, side, delay_frac, window, _elapsed)
	extra_count += n
	wave_active = true
	return n

## Bekleyen (henüz başlamamış dalgaya eklenecek) ek zombi sayısı.
func pending_extra_count() -> int:
	var n := 0
	for e in _pending_extra:
		for k in e["kinds"]:
			n += maxi(int(e["kinds"][k]), 0)
	return n

func _append_extra(kinds: Dictionary, side: int, delay_frac: float, window: float, now: float) -> int:
	var list: Array[StringName] = []
	for k in kinds:
		for i in maxi(int(kinds[k]), 0):
			list.append(StringName(k))
	var start := maxf(window * delay_frac, now)
	for i in list.size():
		var t := start + window * 0.3 * float(i) / float(maxi(list.size(), 1))
		plan.append({"stats": config.stats_for(list[i]), "side": side, "time": t})
	plan.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["time"]) < float(y["time"]))
	return list.size()

func _process(delta: float) -> void:
	if not wave_active or plan.is_empty():
		return
	_elapsed += delta * DayNightManager.time_scale
	while not plan.is_empty() and float(plan[0]["time"]) <= _elapsed:
		var e: Dictionary = plan.pop_front()
		_spawn_one(e["stats"], int(e["side"]))

func _spawn_one(stats: ZombieStats, side := 0) -> Zombie:
	var z := zombie_scene.instantiate() as Zombie
	z.stats = stats
	var p := spawn_points[side % spawn_points.size()]
	z.position = p
	z.spawn_x = p.x
	z.tree_exiting.connect(_on_zombie_gone.bind(z))
	enemy_container.add_child(z)
	# GDD 4.3: gün ilerledikçe hafif dayanıklılık artışı (Denek 0 hariç; onun canı veriden).
	var hm := config.health_mult(current_day)
	if hm > 1.0 and z.health != null and String(stats.id) != "denek0":
		z.health.max_health = stats.max_health * hm
		z.health.health = z.health.max_health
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
	if wave_active and plan.is_empty() and alive_count == 0 and z.state == Zombie.State.DEAD:
		wave_active = false
		if is_final:
			DayNightManager.night_hold = false
			StoryState.set_flag(&"final_gecesi_tamam")
		EventBus.wave_cleared.emit(current_day)

func _on_day_started(_day: int) -> void:
	# Gün doğdu: doğmamış zombiler iptal, yaşayanlar kendileri çekilir (Zombie._on_day_started).
	wave_active = false
	DayNightManager.night_hold = false
	plan.clear()
	_wave_zombies.clear()
	alive_count = 0

func _shuffle_kinds(arr: Array[StringName]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := arr[i]
		arr[i] = arr[j]
		arr[j] = t
