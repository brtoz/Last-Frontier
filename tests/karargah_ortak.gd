extends Node
## Karargâh testlerinin ortak kısmı: harita kurma, bekleme, gece oynatma. Alt sınıf `_tests()` yazar. Gerçek
## geceler uzun sürdüğü için her biri kendi dosyasındadır (`test_karargah_gece_*.gd`), birbirinden bağımsız koşar.

const MAP := "res://scenes/world/test_map.tscn"
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const WALLS := ["Headquarters", "WallNearLeft", "WallNearRight"]
const SAVE_DIR := "user://test_karargah"
## Karargâh noktasının yeri.
const HQ_X := 78.0
## Gerçek gecelerin hız çarpanı.
const SPEED := 4

var failures := 0
var _overs := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (karargâh): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame

func _wait(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()

func _reset() -> void:
	# "Sığınak düştü" ekranı oyunu duraklatır.
	get_tree().paused = false
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	Equipment.reset()
	DayNightManager.reset()

func _new_map(built: Array) -> Node:
	_reset()
	_overs = 0
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	for nm: String in built:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	map.refresh_reveals()
	await _physics()
	return map

func _night() -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.phase_time = 0.0

func _player() -> Player:
	return get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player

func _hq() -> Building:
	return SettlementBounds.headquarters(get_tree())

func _zombie(x: float) -> Zombie:
	var z := ZOMBIE.instantiate() as Zombie
	z.position = Vector2(x, 0)
	z.spawn_x = x
	z.settlement_x = SettlementBounds.hq_x(get_tree())
	add_child(z)
	return z

func _clear_zombies() -> void:
	for z in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		z.free()

# --- Gerçek geceler ---
## Askersiz geceleri oynatır; oyun `days`. gecede ya da öncesinde biterse biten geceyi, bitmezse 0 döndürür.
## `day_sec`: her gecenin önünde oynanan gündüz (sn; uzunsa hasar gündüz onarılır).
func _play_nights(built: Array, leader_x: float, days: int, day_sec := 0.5) -> int:
	var map := await _new_map(built)
	var p := _player()
	# Fizik adımı oyun saatiyle hep 4/60 sn'dir; SPEED yalnız gerçek saniyeye kaç adım sığdığını artırır (sonuç değişmez).
	var old := [Engine.time_scale, Engine.physics_ticks_per_second, Engine.max_fps]
	Engine.time_scale = 4.0 * SPEED
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_fps = 0
	var log: Array = []
	for d in days:
		DayNightManager.phase_time = DayNightManager.day_length - day_sec
		await _wait(func() -> bool: return DayNightManager.is_night(), day_sec + 5.0)
		while DayNightManager.is_night() and not GameState.is_game_over:
			if not is_nan(leader_x) and not p.is_dead:
				p.global_position.x = leader_x
			await get_tree().physics_frame
		log.append("%.0f" % (_hq().health.health if _hq() != null else 0.0))
		if GameState.is_game_over:
			break
	Engine.time_scale = old[0]
	Engine.physics_ticks_per_second = old[1]
	Engine.max_fps = old[2]
	var ended := DayNightManager.day if GameState.is_game_over else 0
	print("  %s, lider x=%s: gece sonu Karargâh canı %s, %s" % ["duvarlı" if built.size() > 1 else "duvarsız", leader_x, ", ".join(log), "%d. gece düştü" % ended if ended > 0 else "ayakta"])
	_clear_zombies()
	map.free()
	await _physics()
	return ended

## Alt sınıfın testleri.
func _tests() -> void:
	pass

func run() -> int:
	var sm := SaveManager
	var old := [sm.save_dir, sm.require_main_scene, sm.reload_scene_on_load, sm.min_autosave_interval_sec]
	sm.save_dir = SAVE_DIR
	sm.reload_scene_on_load = false
	sm.min_autosave_interval_sec = 1000000.0
	var on_over := func(_s: Dictionary) -> void: _overs += 1
	EventBus.game_over.connect(on_over)
	await _physics()
	await _tests()
	EventBus.game_over.disconnect(on_over)
	sm.delete_save()
	sm.save_dir = old[0]
	sm.require_main_scene = old[1]
	sm.reload_scene_on_load = old[2]
	sm.min_autosave_interval_sec = old[3]
	_reset()
	return failures
