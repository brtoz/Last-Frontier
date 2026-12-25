class_name WaveManager
extends Node
## Gece dalgaları (GDD 4.2, 4.3). Sahne: scenes/systems/wave_manager.tscn, test haritasında `Systems` altında.
##
## - `night_started(day)` gelince dalga başlar: `wave_started(day, sayı)` yayılır.
## - Zombiler iki yandan (0: sol, 1: sağ), yerleşim sınırının (`SettlementBounds`) `spawn_distance` px
##   ötesinde, ekran dışında; gecenin ilk `spawn_window_fraction` kısmına
##   yayılarak, birden çok GRUP hâlinde doğar. Sayı, tür karışımı (Walker/Runner/Brute/Spitter), iki
##   yönden geliş oranı ve grup sayısı güne ve hikâye bölümüne göre artar (WaveConfig).
## - `denek0_gecesi` bayrağı varsa ve `denek0_olduruldu` yoksa dalgaya Denek 0 katılır.
## - `final_gecesi` bayrağı varsa (ve `final_gecesi_tamam` yoksa) o gece final dalgası gelir (iki yönden,
##   tüm türler); dalga temizlenince `final_gecesi_tamam` bayrağı konur. Final gecesi temizlenene kadar
##   sabah olmaz (`DayNightManager.night_hold`, güvenlik sınırı aşılırsa ertesi gece tekrar).
## - Büyük dalga (`WaveConfig.is_big_day`): 5. gece ve sonra her 5 gecede bir; ertesi gece hafiftir. Final
##   gecesinde yalnız final dalgası gelir; Denek 0 gecesinde büyük dalganın yerini Denek 0 alır. Denek 0'ın
##   geldiği gecenin ertesi günü büyük güne denk gelirse o gece de sıradan boyda gelir (`is_plain_night`).
## - Dalganın tüm zombileri doğup öldürülünce `wave_cleared(day)` yayılır ve gece erken biter
##   (`DayNightManager.end_night_early`). Final ve Denek 0 gecelerinde erken şafak yoktur.
## - İlk gece (`WaveConfig.two_sided_from_day` öncesi) dalga tek yandan gelir.
## - Gün doğunca kalan doğumlar iptal edilir; hayattakiler kendileri çekilir (Zombie.retreat).
##   Bu durumda `wave_cleared` yayılmaz (dalga temizlenmedi, atlatıldı).
## `zombie_died` sinyalini zombinin kendisi yayar (MIMARI: ölen nesne kendi sinyalini yollar).

## Arayüz ve hikâye dalga yöneticisini bu gruptan bulur.
const GROUP := &"wave_manager"

## GDD 9.4: sıradan dalga yerleşim nüfusuna göre ölçeklensin mi (WaveConfig.settlement_factor).
@export var scale_with_settlement := true
@export var config: WaveConfig
@export var zombie_scene: PackedScene
@export var enemy_container_path := NodePath("../../Enemies")

## Sabit doğum konumları (testler için; sırayla dönülür). Boşken konum ortak yerleşim sınırından hesaplanır.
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
## Denek 0'ın dalgaya katıldığı son gece (0: hiç). Kayda yazılır.
var last_denek0_day := 0
## Bu dalgaya `add_extra` ile eklenen zombi sayısı (X2).
var extra_count := 0
## Henüz başlamamış dalgaya bekleyen ek saldırılar: [{kinds, side, delay_frac}] (X2).
var _pending_extra: Array[Dictionary] = []
var _wave_zombies: Array[Zombie] = []
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	if config == null:
		config = load("res://data/zombies/wave_config.tres")
	if zombie_scene == null:
		zombie_scene = load("res://scenes/enemies/zombie.tscn")
	if enemy_container == null:
		enemy_container = get_node_or_null(enemy_container_path)
		if enemy_container == null:
			enemy_container = get_parent()
	_rng.randomize()
	EventBus.night_started.connect(start_wave)
	EventBus.day_started.connect(_on_day_started)

## Günün dalgası (büyük ve hafif gece dahil; yerleşim ölçeği, final ve Denek 0 hariç).
func wave_size_for_day(day: int) -> int:
	return config.night_count(config.wave_size(day, StoryState.chapter), day, is_plain_night(day))

func runner_count_for_day(day: int) -> int:
	return config.runner_count(day, StoryState.chapter)

## Denek 0 bu gece gelir mi (bayrak kondu, henüz öldürülmedi)?
func denek0_due() -> bool:
	return StoryState.has_flag(&"denek0_gecesi") and not StoryState.has_flag(&"denek0_olduruldu")

## Bu gece Denek 0'ın gecesi mi: gelecek ya da bu gecenin dalgasındaydı (öldürülünce gece büyük sürüye dönmez).
## Dalga başladıktan sonra konan bayrak bu geceyi değiştirmez: Denek 0 ertesi gece gelir.
func is_denek0_night() -> bool:
	if last_denek0_day == DayNightManager.day:
		return true
	var started := DayNightManager.is_night() and current_day == DayNightManager.day
	return denek0_due() and not started

## Takvimde büyük de olsa sıradan boyda gelen gece: Denek 0 o gece ya da bir gece önce gelmiştir (ya da gelecektir).
func is_plain_night(day: int, with_denek0 := false) -> bool:
	return with_denek0 or _denek0_on(day) or _denek0_on(day - 1)

## Bayrak bu gecenin dalgası başladıktan sonra konduysa Denek 0'ın gecesi yarındır.
func _denek0_on(day: int) -> bool:
	if day == DayNightManager.day:
		return is_denek0_night()
	if day == DayNightManager.day + 1 and denek0_due() and not is_denek0_night():
		return true
	return day > 0 and day == last_denek0_day

## Bu gece final dalgası mı?
func final_due() -> bool:
	return is_final_due()

## Lider yerleşimin çevresinde mi; lider ya da Karargâh yoksa (testler) evde sayılır.
func _leader_home() -> bool:
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	return player == null or SettlementBounds.headquarters(get_tree()) == null or DayTrip.is_home(get_tree(), player.global_position.x)

static func is_final_due() -> bool:
	return StoryState.has_flag(&"final_gecesi") and not StoryState.has_flag(&"final_gecesi_tamam")

## Dalga planını kurar (saf hesap; sahneye dokunmaz). Normal dalga: gün + bölüm; final: en büyük dalga.
## Karışık tür listesini `want` uzunluğuna kısaltır ya da (türleri yineleyerek) uzatır.
func _scale_kinds(kinds: Array[StringName], want: int) -> void:
	if kinds.is_empty():
		return
	while kinds.size() > want:
		kinds.pop_back()
	var i := 0
	while kinds.size() < want:
		kinds.append(kinds[i % kinds.size()])
		i += 1

func build_plan(day: int, chapter: int, final: bool, with_denek0: bool, window_sec: float) -> Array[Dictionary]:
	var comp: Dictionary = config.final_composition(day) if final else config.composition(day, chapter)
	var kinds: Array[StringName] = []
	for kind in [&"walker", &"runner", &"brute", &"spitter"]:
		for i in int(comp.get(kind, 0)):
			kinds.append(kind)
	_shuffle_kinds(kinds)
	if not final and scale_with_settlement:
		_scale_kinds(kinds, config.scaled_count(kinds.size(), Settlement.population()))
	if not final:
		_scale_kinds(kinds, config.night_count(kinds.size(), day, is_plain_night(day, with_denek0)))
	var groups := config.final_group_count(day) if final else config.group_count(day)
	groups = clampi(groups, 1, maxi(kinds.size(), 1))
	var second := 0.5 if final else config.second_side_ratio(day, chapter)
	var out: Array[Dictionary] = []
	var group_len := window_sec / float(groups)
	var per_group := int(ceil(float(kinds.size()) / float(groups)))
	for g in groups:
		var members := kinds.slice(g * per_group, mini((g + 1) * per_group, kinds.size()))
		if final:
			members = _brutes_first(members)
		var n_second := int(round(float(members.size()) * second))
		var primary := (day + g) % 2
		for i in members.size():
			# Finalde iki yan birlikte dolar; sıradan gecede grubun ikinci yanı önce doğar.
			var is_second := i % 2 == 0 if final else i < n_second
			var side := (1 - primary) if is_second else primary
			# Grup üyeleri grup süresinin ilk yarısında art arda doğar.
			var t := float(g) * group_len + group_len * 0.5 * float(i) / float(maxi(members.size(), 1))
			out.append({"stats": config.stats_for(members[i]), "side": side, "time": t})
	if with_denek0:
		out.append({"stats": config.stats_for(&"denek0"), "side": day % 2, "time": window_sec * 0.5})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["time"]) < float(y["time"]))
	return out

## Finalde yavaş Brute'lar grubun önünde doğar: tükürücülerle birlikte varır, askerlerin ateşini üstlerine çekerler.
## Yoksa hızlılar önden gelip ölüyor, 60 zombilik final son büyük geceden kolay geçiyordu.
static func _brutes_first(members: Array[StringName]) -> Array[StringName]:
	var out := members.filter(func(k: StringName) -> bool: return k == &"brute")
	out.append_array(members.filter(func(k: StringName) -> bool: return k != &"brute"))
	return out

## Yön oku: bugünün gecesindeki dalganın geleceği doğum noktaları (0 sol, 1 sağ),
## zombi sayısı çoktan aza (ilk eleman ana yön). Gece de bu gecenin dalgasını verir. Saf hesap, zar
## atmaz: `build_plan`'ın yön kuralıyla aynı (final, Denek 0 ve henüz başlamamış ek saldırılar dahil).
func next_wave_sides() -> Array[int]:
	var counts := next_wave_counts()
	var out: Array[int] = []
	for s in [0, 1]:
		if counts[s] > 0:
			out.append(s)
	if out.size() == 2 and counts[1] > counts[0]:
		out.reverse()
	return out

## Bugünün gecesinde gelecek zombi sayısı [sol, sağ]: final, Denek 0 ve bekleyen ek saldırılar dahil.
func next_wave_counts() -> Array[int]:
	var counts := wave_side_counts(DayNightManager.day, StoryState.chapter, final_due(), is_denek0_night())
	for e in _pending_extra:
		var side := int(e["side"]) % 2
		for k in e["kinds"]:
			counts[side] += maxi(int(e["kinds"][k]), 0)
	return counts

## Bugünün gecesi büyük mü: takvim günü ya da final. Denek 0 yüzünden sıradan boyda gelecekse değil.
func is_big_tonight() -> bool:
	return final_due() or _is_big_night(DayNightManager.day)

func is_big_tomorrow() -> bool:
	return _is_big_night(DayNightManager.day + 1)

func _is_big_night(day: int) -> bool:
	return config.is_big_day(day) and not is_plain_night(day)

## Yarın gece beklenen zombi sayısı (bugünkü nüfus ve bölümle; hikâye baskınları bilinmez). Yarın geleceği
## bilinen Denek 0 dahil.
func tomorrow_count() -> int:
	var day := DayNightManager.day + 1
	var c := wave_side_counts(day, StoryState.chapter, false, _denek0_on(day))
	return c[0] + c[1]

## Bu geceden kalan zombi sayısı: doğmamışlar ve yaşayanlar. Dalga yokken 0.
func remaining_count() -> int:
	return plan.size() + living_zombies().size() if wave_active else 0

## Bu gecenin dalgasından henüz doğmamış zombi sayısı [sol, sağ].
func unspawned_counts() -> Array[int]:
	var counts: Array[int] = [0, 0]
	for e in plan:
		counts[int(e["side"]) % 2] += 1
	return counts

## Bu gecenin dalgasından sahnede yaşayan zombiler.
func living_zombies() -> Array[Zombie]:
	return _wave_zombies.filter(func(z: Zombie) -> bool: return Targeting.is_alive(z))

## Dalganın yönlere göre zombi sayısı [sol, sağ] (build_plan ile aynı dağılım, karıştırmasız).
func wave_side_counts(day: int, chapter: int, final: bool, with_denek0: bool) -> Array[int]:
	var comp: Dictionary = config.final_composition(day) if final else config.composition(day, chapter)
	var total := 0
	for kind in [&"walker", &"runner", &"brute", &"spitter"]:
		total += int(comp.get(kind, 0))
	if not final and scale_with_settlement:
		total = config.scaled_count(total, Settlement.population())
	if not final:
		total = config.night_count(total, day, is_plain_night(day, with_denek0))
	var groups := clampi(config.final_group_count(day) if final else config.group_count(day), 1, maxi(total, 1))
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
## `spawn_window_sec` < 0 ise gece süresinden hesaplanır. `allow_denek0` false ise Denek 0 bayrağı olsa da gelmez.
func start_wave(day: int, spawn_window_sec := -1.0, allow_denek0 := true) -> void:
	current_day = day
	if spawn_window_sec < 0.0:
		spawn_window_sec = DayNightManager.night_length * config.spawn_window_fraction
	# Final, liderin yerleşimde karşıladığı ilk gecedir (KARARLAR 117): karar akşamı uzaktaki lider geceyi yolda geçirirse
	# o gece sıradan dalga gelir, final lider dönünce başlar.
	is_final = final_due() and _leader_home()
	denek0_in_wave = allow_denek0 and denek0_due()
	if denek0_in_wave:
		last_denek0_day = day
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
	DayNightManager.cancel_early_dawn()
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
	if not wave_active:
		return
	_elapsed += delta * DayNightManager.time_scale
	if final_charge_due():
		for z in living_zombies():
			z.charging = true
	while not plan.is_empty() and float(plan[0]["time"]) <= _elapsed:
		var e: Dictionary = plan.pop_front()
		_spawn_one(e["stats"], int(e["side"]))

## Final gecesinde sabah, dalga bitmeden gelmez: şafak vakti geçince kalanlar hücuma kalkar. Yoksa dış duvarın dibinde,
## askerlerin menzili dışında kalan birkaç tükürücü geceyi güvenlik sınırına kadar uzatıyordu. Süre dalganın başından
## sayılır: gecenin sonunda alınan kayıt dalgayı baştan kurar, o dalga da hemen hücumla gelmez.
func final_charge_due() -> bool:
	return is_final and wave_active and DayNightManager.is_night() \
		and _elapsed >= DayNightManager.night_length * config.final_charge_fraction

## Yanın (0 sol, 1 sağ) doğum konumu: ortak yerleşim sınırının `config.spawn_distance` px ötesi. Oyuncu
## oranın yakınındaysa ekranında belirmesin diye daha dışarısı. Ek saldırılar da aynı kuralı kullanır.
func spawn_position(side: int) -> Vector2:
	if not spawn_points.is_empty():
		return spawn_points[side % spawn_points.size()]
	var dir := -1.0 if side % 2 == 0 else 1.0
	var x := SettlementBounds.edge_x(get_tree(), dir) + dir * config.spawn_distance
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if player != null and absf(player.global_position.x - x) < config.spawn_view_clearance:
		x = player.global_position.x + dir * config.spawn_view_clearance
	return Vector2(x, 0.0)

func _spawn_one(stats: ZombieStats, side := 0) -> Zombie:
	var z := zombie_scene.instantiate() as Zombie
	z.stats = stats
	var p := spawn_position(side)
	z.position = p
	z.spawn_x = p.x
	z.settlement_x = SettlementBounds.hq_x(get_tree())
	if current_day == 1 and config.first_night_climb_sec > 0.0:
		z.climb_delay_override = config.first_night_climb_sec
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
		elif not denek0_in_wave:
			DayNightManager.end_night_early(config.early_dawn_sec)
		EventBus.wave_cleared.emit(current_day)

func _on_day_started(_day: int) -> void:
	# Gün doğdu: doğmamış zombiler iptal, yaşayanlar kendileri çekilir (Zombie._on_day_started).
	wave_active = false
	DayNightManager.night_hold = false
	plan.clear()
	_wave_zombies.clear()
	alive_count = 0

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "wave_manager"

func get_save_data() -> Dictionary:
	return {"denek0_day": last_denek0_day, "wave_day": current_day}

## Gece kaydında dalga, hikâye bayrakları ve nüfus yüklenmeden başlamıştır: doğru değerlerle yeniden kurulur.
## Kayıttaki dalga Denek 0'sız başladıysa (bayrak gece ortasında kondu) Denek 0 o geceye karışmaz. `wave_day`'i
## olmayan eski kayıtta bayrağa bakılır.
func load_save_data(data: Dictionary) -> void:
	last_denek0_day = int(data.get("denek0_day", 0))
	var day := DayNightManager.day
	if DayNightManager.is_night() and wave_active and spawned_count == 0 and extra_count == 0:
		start_wave(day, -1.0, int(data.get("wave_day", 0)) != day or last_denek0_day == day)

## Alanı olmayan eski kayıt: Denek 0'ın hangi gece geldiği bilinmez, takvim geçerlidir.
func on_missing_from_save() -> void:
	load_save_data({})

func _shuffle_kinds(arr: Array[StringName]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := arr[i]
		arr[i] = arr[j]
		arr[j] = t
