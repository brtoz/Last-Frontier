extends Node
## Denge ölçümü (Z): sim_story.gd ile birlikte ikinci autoload olarak eklenir; oyunu değiştirmez, yalnız kaydeder.
##   printf "[autoload]\nSimStory=\"*res://tools/sim/sim_story.gd\"\nSimDenge=\"*res://tools/sim/sim_denge.gd\"\n" > override.cfg
## Komut satırı (oyun argümanlarından sonra): seed=N (rastgele tohum).
## Her gecenin sonunda (gün doğumunda) bir "GECE_OZET" satırı yazar:
##   gün, dalga sayısı, gece başı birlik (rol dağılımı), ölümler (rol/öldüren tür/konum: içeride|duvarda|dışarıda),
##   duvar canı (gece başı → gece sonu, en düşük), yaralanma/iyileşme sayısı, mühimmat/ilaç tükenmesi.
## Bittiğinde "DENGE_SONUC" satırı (JSON).

var _night := false
var _day := 0
var _wave := 0
var _deaths: Array = []
var _injured := 0
var _healed := 0
var _wall_start := {}
var _wall_min := {}
var _start_counts := {}
var _ammo_out := false
var _med_out := false
var _outside_samples := 0
var _samples := 0
var _summary: Array = []
var _last_hit: Dictionary = {}  # unit instance_id -> zombi tür id
var _zombie_kills := {}
var _soldier_melee_samples := 0
## trace=N: N. gecede 2 sn'de bir ayrıntılı durum yazar (duvarlar, duvar yakınındaki zombiler, askerler).
var _trace_night := -1
var _trace_left := 0.0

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
	EventBus.unit_injured.connect(func(_u: Node) -> void: if _night: _injured += 1)
	EventBus.unit_healed.connect(func(_u: Node) -> void: if _night: _healed += 1)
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
			out["L" if bld.global_position.x < 0 else "R"] = [hc.health if hc else -1.0, hc.max_health if hc else -1.0]
	return out

func _um() -> Node:
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)

func _on_night(d: int) -> void:
	_night = true
	_day = d
	_deaths.clear()
	_injured = 0
	_healed = 0
	_ammo_out = false
	_med_out = false
	_outside_samples = 0
	_samples = 0
	_soldier_melee_samples = 0
	_wall_start = _walls()
	_wall_min = {}
	for k in _wall_start:
		_wall_min[k] = _wall_start[k][0]
	var um := _um()
	_start_counts = um.get_counts() if um else {}
	# Kayıt yüklemesinde kancası olmayan birlikler.
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		_hook_unit(u)

func _process(delta: float) -> void:
	if not _night:
		return
	if _day == _trace_night:
		_trace_left -= delta
		if _trace_left <= 0.0:
			_trace_left = 2.0
			_trace()
	var w := _walls()
	for k in w:
		_wall_min[k] = minf(float(_wall_min.get(k, w[k][0])), w[k][0])
	for k in _wall_start:
		if not w.has(k):
			_wall_min[k] = 0.0
	if ResourceManager.get_amount(Const.RES_AMMO) <= 0:
		_ammo_out = true
	if ResourceManager.get_amount(Const.RES_MEDICINE) <= 0:
		_med_out = true
	_samples += 1
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		var unit := u as Unit
		if unit and unit.is_alive() and absf(unit.global_position.x) > 360.0:
			_outside_samples += 1
		if unit and unit.role == Const.ROLE_SOLDIER and unit.melee:
			_soldier_melee_samples += 1

func _where(x: float) -> String:
	var ax := absf(x)
	if ax > 362.0:
		return "dis"
	if ax > 300.0:
		return "duvar"
	return "ic"

func _on_unit_died(u: Node) -> void:
	var unit := u as Unit
	var kind: String = _last_hit.get(u.get_instance_id(), "?")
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
		"bas": _start_counts,
		"son": um.get_counts() if um else {},
		"olum": _deaths.size(),
		"olumler": _deaths.duplicate(),
		"duvar": walls,
		"yaralanan": _injured,
		"iyilesen": _healed,
		"mermi_bitti": _ammo_out,
		"ilac_bitti": _med_out,
		"disarida_oran": snappedf(float(_outside_samples) / maxf(_samples, 1), 0.01),
		"yakin_dovus": _soldier_melee_samples,
	}
	_summary.append(row)
	print("GECE_OZET ", JSON.stringify(row))

func _finish(result: String) -> void:
	var per := []
	for r in _summary:
		per.append([r["gun"], r["dalga"], r["olum"]])
	print("DENGE_SONUC ", JSON.stringify({"sonuc": result, "gun": DayNightManager.day, "geceler": per}))

func _trace() -> void:
	var zs := []
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		var zz := z as Zombie
		if zz and absf(zz.global_position.x) < 700.0:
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
