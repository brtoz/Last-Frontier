extends Node
## Denge ölçümü (Z): sim_story.gd ile birlikte ikinci autoload olarak eklenir; oyunu değiştirmez, yalnız kaydeder.
##   printf "[autoload]\nSimStory=\"*res://tools/sim/sim_story.gd\"\nSimDenge=\"*res://tools/sim/sim_denge.gd\"\n" > override.cfg
## Komut satırı (oyun argümanlarından sonra): seed=N (rastgele tohum).
## Her gecenin sonunda (gün doğumunda) bir "GECE_OZET" satırı yazar:
##   gün, dalga sayısı, gece başı birlik (rol dağılımı), ölümler (rol/öldüren tür/konum: içeride|duvarda|dışarıda),
##   duvar canı (gece başı → gece sonu, en düşük), Karargâh'ın en düşük canı ve oranı, yaralanma/iyileşme sayısı, ilaç tükenmesi, mermi stoğunun harcanması (`mermi_harcanan`; gece 0 olmalı).
## Bittiğinde "DENGE_SONUC" satırı (JSON).
## B3 ekleri (Aşama 9 sistemleri): her gün doğumunda "GUN_OZET" (moral, hava, nüfus/sınır, bölüm, stok, aç),
## sonuçta toplamlar: enfeksiyon (bulaşma/iyileşme/enfeksiyondan ölüm), moral kademelerinde geçen süre (oyun sn),
## hava günleri, aç kalınan günler, kaynakların sıfırda geçirdiği süre, gündüz/gece ölümleri.
## Aşama 1b: GUN_OZET'te biten günün geliri: `bos_isci` (gündüz işsiz duran köylülerin oranı), `dolu` (kaynağın
## deposu doluyken geçen gündüz oranı), `gelir` (stoğa giren miktar).

const GATHER: GatherConfig = preload("res://data/economy/gather.tres")

var _night := false
var _day := 0
var _wave := 0
var _deaths: Array = []
var _injured := 0
var _healed := 0
var _wall_start := {}
var _wall_min := {}
## Karargâh'ın bu geceki en düşük canı ve en yüksek canı (yoksa 0).
var _hq_min := 0.0
var _hq_max := 0.0
var _start_counts := {}
var _ammo_spent := 0
var _med_out := false
var _outside_samples := 0
var _samples := 0
var _summary: Array = []
var _last_hit: Dictionary = {}  # unit instance_id -> zombi tür id
var _zombie_kills := {}
## trace=N: N. gecede 2 sn'de bir ayrıntılı durum yazar (duvarlar, duvar yakınındaki zombiler, askerler).
var _trace_night := -1
var _trace_left := 0.0
# B3 toplamları
var _infected := 0
var _cured := 0
var _infection_deaths := 0
var _deaths_total := 0
## Kademeli kayıp (KARARLAR 109): silahını düşüren asker, kampa kaçan kişi (bu gece / toplam).
var _disarmed := 0
var _disarmed_total := 0
var _fled := 0
var _fled_total := 0
var _deaths_day := 0
var _tier_time := {}
var _weather_days := {}
var _hungry_days := 0
var _hungry_total := 0
var _zero_time := {}
var _morale_min := 100.0
var _morale_max := 0.0
var _days: Array = []
var _last_day_logged := 0
## Bu gecenin süresi (oyun saniyesi).
var _night_sec := 0.0
var _wall_x := Vector2(-360.0, 360.0)
var _worker_time := 0.0
var _idle_time := 0.0
var _day_time := 0.0
var _full_time := {}
var _income := {}
var _last_stock := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed(int(a.substr(5)))
			print("SIM_DENGE tohum=", a.substr(5))
		if a.begins_with("trace="):
			_trace_night = int(a.substr(6))
	EventBus.night_started.connect(_on_night)
	EventBus.day_started.connect(_on_day)
	EventBus.wave_started.connect(func(_d: int, n: int) -> void: _wave = n)
	EventBus.unit_spawned.connect(_hook_unit)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.unit_disarmed.connect(func(_u: Node) -> void:
		_disarmed_total += 1
		_disarmed += 1)
	EventBus.unit_fled.connect(func(_u: Node) -> void:
		_fled_total += 1
		_fled += 1)
	EventBus.unit_injured.connect(func(_u: Node) -> void: if _night: _injured += 1)
	EventBus.unit_healed.connect(func(_u: Node) -> void: if _night: _healed += 1)
	EventBus.unit_infected.connect(func(_u: Node) -> void: _infected += 1)
	EventBus.unit_cured.connect(func(_u: Node) -> void: _cured += 1)
	EventBus.food_distributed.connect(func(_f: int, h: int) -> void:
		if h > 0:
			_hungry_days += 1
			_hungry_total += h)
	EventBus.day_started.connect(_on_day_log)
	EventBus.resource_changed.connect(_on_stock)
	EventBus.story_ending_reached.connect(func(id: StringName, _t: String, _e: String) -> void: _finish(String(id)))
	EventBus.game_over.connect(func(_a: Variant = null) -> void: _finish("game_over"))

func _hook_unit(u: Node) -> void:
	var hc := HealthComponent.of(u)
	if hc and not hc.damaged.is_connected(_on_unit_damaged.bind(u)):
		hc.damaged.connect(_on_unit_damaged.bind(u))

func _on_unit_damaged(_amount: float, source: Node, u: Node) -> void:
	var kind := "?"
	if is_instance_valid(source):
		var st: Variant = source.get("stats")
		if st is ZombieStats:
			kind = String((st as ZombieStats).id)
		elif source is AcidProjectile:
			kind = "spitter"
		else:
			kind = source.get_class()
	_last_hit[u.get_instance_id()] = kind

func _walls() -> Dictionary:
	var out := {}
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		var bld := b as Building
		if bld and bld.data and bld.data.id == "wall":
			var hc := HealthComponent.of(bld)
			# L/R: yakın halka, L_dis/R_dis: dış duvar.
			var key := "L" if bld.global_position.x < 0 else "R"
			if not String(bld.name).contains("WallNear"):
				key += "_dis"
			out[key] = [hc.health if hc else -1.0, hc.max_health if hc else -1.0]
	return out

func _hq_health() -> HealthComponent:
	return HealthComponent.of(SettlementBounds.headquarters(get_tree()))

func _um() -> Node:
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)

func _on_night(d: int) -> void:
	_night = true
	_day = d
	_update_wall_x()
	_deaths.clear()
	_injured = 0
	_disarmed = 0
	_fled = 0
	_healed = 0
	_ammo_spent = 0
	_med_out = false
	_outside_samples = 0
	_night_sec = 0.0
	_samples = 0
	_wall_start = _walls()
	var hq := _hq_health()
	_hq_min = hq.health if hq != null else 0.0
	_hq_max = hq.max_health if hq != null else 0.0
	_wall_min = {}
	for k in _wall_start:
		_wall_min[k] = _wall_start[k][0]
	var um := _um()
	_start_counts = um.get_counts() if um else {}
	# Kayıt yüklemesinde kancası olmayan birlikler.
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		_hook_unit(u)

func _process(delta: float) -> void:
	_track(delta)
	if not _night:
		return
	_night_sec += delta * DayNightManager.time_scale
	if _day == _trace_night:
		_trace_left -= delta
		if _trace_left <= 0.0:
			_trace_left = 2.0
			_trace()
	var hq := _hq_health()
	_hq_min = minf(_hq_min, hq.health if hq != null else 0.0)
	var w := _walls()
	for k in w:
		_wall_min[k] = minf(float(_wall_min.get(k, w[k][0])), w[k][0])
	for k in _wall_start:
		if not w.has(k):
			_wall_min[k] = 0.0
	if ResourceManager.get_amount(Const.RES_MEDICINE) <= 0:
		_med_out = true
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		var unit := u as Unit
		if unit and unit.is_alive():
			_samples += 1
			if _where(unit.global_position.x) == "dis":
				_outside_samples += 1

## Moral kademesi, kaynakların sıfırda kaldığı süre (oyun saniyesi; duraklamada sayılmaz).
func _track(delta: float) -> void:
	if get_tree().paused or get_tree().current_scene == null or get_tree().current_scene.name != "TestMap":
		return
	var tier := String(Settlement.morale_tier())
	_tier_time[tier] = float(_tier_time.get(tier, 0.0)) + delta
	_morale_min = minf(_morale_min, Settlement.morale)
	_morale_max = maxf(_morale_max, Settlement.morale)
	for k in [Const.RES_FOOD, Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL, Const.RES_WOOD, Const.RES_METAL]:
		if ResourceManager.get_amount(k) <= 0:
			_zero_time[String(k)] = float(_zero_time.get(String(k), 0.0)) + delta

	if not DayNightManager.is_night():
		_track_income(delta)

## Gündüz: boş duran köylüler ve dolu depolar.
func _track_income(delta: float) -> void:
	_day_time += delta
	for t in GATHER.types:
		var free := ResourceManager.free_space(t)
		if free >= 0 and free < GATHER.carry_amount:
			_full_time[String(t)] = float(_full_time.get(String(t), 0.0)) + delta
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		var unit := u as Unit
		if unit == null or unit.role != Const.ROLE_WORKER or not unit.is_alive() or unit.needs_care() or unit.rest_left > 0.0:
			continue
		_worker_time += delta
		if unit.job == null and unit.cargo_amount <= 0 and not unit.has_pending_role():
			_idle_time += delta

func _on_stock(type: StringName, amount: int) -> void:
	var gain := amount - int(_last_stock.get(type, amount))
	_last_stock[type] = amount
	if type == Const.RES_AMMO and _night and gain < 0:
		_ammo_spent -= gain
	if gain > 0:
		_income[String(type)] = int(_income.get(String(type), 0)) + gain

## Biten günün gelir ölçümü; sayaçları sıfırlar.
func _take_income() -> Dictionary:
	var full := {}
	for k in _full_time:
		full[k] = snappedf(float(_full_time[k]) / maxf(_day_time, 0.01), 0.01)
	var out := {"bos_isci": snappedf(_idle_time / maxf(_worker_time, 0.01), 0.01), "dolu": full, "gelir": _income.duplicate()}
	_worker_time = 0.0
	_idle_time = 0.0
	_day_time = 0.0
	_full_time.clear()
	_income.clear()
	return out

## Yerleşimin o anki sınırı (oyunla aynı tanım: `SettlementBounds`).
func _update_wall_x() -> void:
	_wall_x = SettlementBounds.edges(get_tree())

func _where(x: float) -> String:
	if x < _wall_x.x - 12.0 or x > _wall_x.y + 12.0:
		return "dis"
	if x < _wall_x.x + 60.0 or x > _wall_x.y - 60.0:
		return "duvar"
	return "ic"

func _on_day_log(d: int) -> void:
	if d == _last_day_logged:
		return
	_last_day_logged = d
	_update_wall_x()
	var w := String(Weather.current)
	_weather_days[w] = int(_weather_days.get(w, 0)) + 1
	var stock := {}
	for k in ResourceManager.get_all():
		stock[String(k)] = ResourceManager.get_amount(k)
	var row := {
		"gun": d,
		"bolum": StoryState.chapter,
		"moral": snappedf(Settlement.morale, 0.1),
		"kademe": String(Settlement.morale_tier()),
		"hava": w,
		"nufus": Settlement.population(),
		"sinir": Settlement.population_cap(),
		"stok": stock,
		"enfekte_simdi": _count_infected(),
	}
	row.merge(_take_income())
	_days.append(row)
	print("GUN_OZET ", JSON.stringify(row))

func _count_infected() -> int:
	var n := 0
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		if u.get("infected") == true:
			n += 1
	return n

func _on_unit_died(u: Node) -> void:
	var unit := u as Unit
	var kind: String = _last_hit.get(u.get_instance_id(), "?")
	_deaths_total += 1
	if not _night:
		_deaths_day += 1
	var infected_death: bool = unit != null and unit.get("infected") == true and not _night
	if infected_death:
		_infection_deaths += 1
		kind = "enfeksiyon"
	var rec := {
		"rol": String(unit.role) if unit else "?",
		"tur": kind,
		"x": int(unit.global_position.x) if unit else 0,
		"yer": _where(unit.global_position.x) if unit else "?",
		"durum": Unit.State.keys()[unit.state] if unit else "?",
		"gece": _night,
		"yarali": unit.injured if unit else false,
	}
	if _night:
		_deaths.append(rec)
	else:
		print("GUNDUZ_OLUM gün=%d %s" % [DayNightManager.day, JSON.stringify(rec)])

func _on_day(_d: int) -> void:
	if not _night:
		return
	_night = false
	var end_w := _walls()
	var walls := {}
	for k in _wall_start:
		walls[k] = "%d/%d→%d (min %d)" % [_wall_start[k][0], _wall_start[k][1], end_w[k][0] if end_w.has(k) else 0, _wall_min.get(k, 0)]
	var um := _um()
	var row := {
		"gun": _day,
		"dalga": _wave,
		"sure": snappedf(_night_sec, 0.1),
		"bas": _start_counts,
		"son": um.get_counts() if um else {},
		"olum": _deaths.size(),
		"olumler": _deaths.duplicate(),
		"silah_dusuren": _disarmed,
		"kampa_kacan": _fled,
		"duvar": walls,
		"karargah_min": roundi(_hq_min),
		"karargah_oran": snappedf(_hq_min / maxf(_hq_max, 1.0), 0.01),
		"yaralanan": _injured,
		"iyilesen": _healed,
		"mermi_harcanan": _ammo_spent,
		"ilac_bitti": _med_out,
		"disarida_oran": snappedf(float(_outside_samples) / maxf(_samples, 1), 0.01),
	}
	_summary.append(row)
	print("GECE_OZET ", JSON.stringify(row))

var _finished := false

func _exit_tree() -> void:
	# Süre dolunca (SimStory çıkar) da özet yazılsın.
	if not _finished:
		_finish("sure_doldu")

func _finish(result: String) -> void:
	if _finished:
		return
	_finished = true
	# Final temizlenince oyun sabah olmadan biter: son gecenin özeti burada yazılır.
	if _night:
		print("YARIM_GECE")
		_on_day(_day)
	var per := []
	for r in _summary:
		per.append([r["gun"], r["dalga"], r["olum"]])
	var tiers := {}
	for k in _tier_time:
		tiers[k] = int(_tier_time[k])
	var zero := {}
	for k in _zero_time:
		zero[k] = int(_zero_time[k])
	print("DENGE_SONUC ", JSON.stringify({"sonuc": result, "gun": DayNightManager.day, "bolum": StoryState.chapter,
		"olum": _deaths_total, "olum_gunduz": _deaths_day, "silah_dusuren": _disarmed_total, "kampa_kacan": _fled_total, "enfekte": _infected, "iyilesen_enf": _cured,
		"enf_olum": _infection_deaths, "moral_kademe_sn": tiers, "moral_min": snappedf(_morale_min, 0.1),
		"moral_max": snappedf(_morale_max, 0.1), "moral_son": snappedf(Settlement.morale, 0.1), "hava_gun": _weather_days,
		"ac_gun": _hungry_days, "ac_toplam": _hungry_total, "sifir_sn": zero, "geceler": per}))

func _trace() -> void:
	var zs := []
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		var zz := z as Zombie
		if zz and SettlementBounds.contains(get_tree(), zz.global_position.x, 250.0):
			zs.append("%s@%d:%d%s" % [String(zz.stats.id).substr(0, 3), int(zz.global_position.x), int(zz.health.health), "B" if zz.target and zz.target.is_in_group(Const.GROUP_BUILDINGS) else ""])
	var us := []
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		var uu := u as Unit
		if uu == null:
			continue
		var tk := ""
		if uu.target and is_instance_valid(uu.target) and uu.target.get("stats"):
			tk = String(uu.target.stats.id).substr(0, 3)
		us.append("%s@%d:%d%s%s%s" % [String(uu.role).substr(0, 3), int(uu.global_position.x), int(uu.health.health), "Y" if uu.injured else "", ">" + tk if tk else "", "" if uu.state != Unit.State.FIGHTING else "F"])
	print("IZ t=%.0f duvar=%s z=%s u=%s" % [DayNightManager.phase_time, str(_walls()), str(zs), str(us)])
