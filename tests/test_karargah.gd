extends Node
## Karargâh üssün kalbi (Aşama 1b, KARARLAR 82, 87): duvarı aşan zombi Karargâh'ı döver, oyun yalnız o
## yıkılınca biter; lider düşünce Karargâh'ta kalkar, çantası boşalır; Karargâhsız oyun kilitlenmez; kayıt
## yuvaları birbirini ezmez, sabah kaydından sürdürülür; tek asker yan değiştirip durmaz; gerçek geceler.

const MAP := "res://scenes/world/test_map.tscn"
const HUD := preload("res://scenes/ui/hud.tscn")
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const WALLS := ["Headquarters", "WallNearLeft", "WallNearRight"]
const SAVE_DIR := "user://test_karargah"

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

# --- Zombi Karargâh'ı döver; can çubuğu ve alarm; yalnız yıkılınca oyun sonu ---
func _test_siege() -> void:
	var map := await _new_map(["Headquarters"])
	var hud := HUD.instantiate() as Hud
	add_child(hud)
	await _physics()
	var hq := _hq()
	var bar := hq.get_node("HealthBar") as BuildingHealthBar
	check(not bar.visible and not hud.hq_alarm.is_active(), "hasarsız Karargâh'ta çubuk ve alarm yok")
	var p := _player()
	p.global_position.x = 1500.0
	_night()
	var z := _zombie(hq.global_position.x - 120.0)
	var full := hq.health.health
	check(await _wait(func() -> bool: return hq.health.health < full, 10.0), "zombi Karargâh'a yürüyüp vurur")
	check(absf(z.global_position.x - hq.global_position.x) < 60.0, "zombi Karargâh'ın dibinde durur")
	check(bar.visible and bar.ratio() < 1.0, "hasar alan Karargâh'ın can çubuğu görünür")
	check(hud.hq_alarm.is_active(), "Karargâh alarmı çalar")
	check(_noticed(hud, "Karargâh saldırıda!"), "Karargâh alarm bildirimi")
	check(await _wait(func() -> bool: return hud.hq_alarm.is_bar_visible(), 2.0), "Karargâh ekran dışındayken çubuğu HUD'da")
	# Şafak: duvar olmasa da içerideki zombi çıkıp gider.
	_clear_zombies()
	hq.health.set_health(full)
	check(not bar.visible, "onarılınca çubuk gizlenir")
	# Oyuncu ve köylü Karargâh'ın önünden geçebilir.
	p.global_position.x = hq.global_position.x - 60.0
	Input.action_press("move_right")
	check(await _wait(func() -> bool: return p.global_position.x > hq.global_position.x + 50.0, 4.0), "lider Karargâh'ın önünden geçer")
	Input.action_release("move_right")
	check(not GameState.is_game_over and _overs == 0, "Karargâh ayaktayken oyun sürer")
	hq.health.take_damage(1.0e6)
	check(GameState.is_game_over and _overs == 1, "Karargâh yıkılınca oyun biter")
	hud.free()
	map.free()
	await _physics()

func _noticed(hud: Hud, text: String) -> bool:
	for l in hud.find_children("*", "Label", true, false):
		if (l as Label).text.contains(text):
			return true
	return false

## Duvarın içinde kalan zombi gün doğunca duvara takılmadan çekilir.
func _test_retreat_through_wall() -> void:
	var map := await _new_map(WALLS)
	_player().global_position.x = -300.0
	var wall_x := (map.get_node("BuildSites/WallNearRight") as Node2D).global_position.x
	var z := _zombie(wall_x - 40.0)
	z.spawn_x = wall_x + 90.0
	z.retreat()
	check(await _wait(func() -> bool: return not is_instance_valid(z) or z.global_position.x > wall_x + 30.0, 8.0), "içerideki zombi duvardan çıkıp çekilir")
	_clear_zombies()
	map.free()
	await _physics()

# --- Lider düşer ve kalkar ---
func _test_leader_falls() -> void:
	var map := await _new_map(WALLS)
	var p := _player()
	# Duvarın dışında: içeride çanta kendiliğinden boşalırdı.
	p.global_position.x = 700.0
	_night()
	p.bag.add(Const.RES_WOOD, 3)
	check(not p.bag.is_empty(), "çantada yük var")
	var ammo := p.gun.total()
	var revived: Array = []
	var on_revived := func(lost: bool) -> void: revived.append(lost)
	EventBus.player_revived.connect(on_revived)
	p.health.take_damage(1.0e6)
	check(p.is_dead and p.bag.is_empty(), "düşen lider çantasındakileri kaybeder")
	check(not GameState.is_game_over and _overs == 0, "lider düşünce oyun bitmez")
	check(not DayNightManager.is_early_dawn(), "Karargâh varken gece sürer")
	await _physics(30)
	check(p.is_dead and p.global_position.x > 600.0, "lider bir süre düştüğü yerde kalır")
	check(await _wait(func() -> bool: return not p.is_dead, p.gun.config.down_sec + 1.0), "lider ayağa kalkar")
	check(absf(p.global_position.x - _hq().global_position.x) < 5.0, "Karargâh'ta kalkar")
	check(is_equal_approx(p.health.health, p.health.max_health * p.gun.config.revive_health_ratio) and p.gun.total() == ammo, "yarı canla, mermisi değişmeden")
	check(revived == [true], "kalkınca çantanın kaybı duyurulur")
	var anim := p.get_node("Animator") as CharacterAnimator
	check(not anim.is_dead(), "ölü animasyonu biter")
	p.health.take_damage(1.0e6)
	check(p.is_dead, "kalkan lider yeniden düşebilir")
	# Yerdeyken alınan kayıt ayakta açılır.
	var data := p.get_save_data()
	p.load_save_data(data)
	check(not p.is_dead and p.health.health > 0.0, "yerdeyken alınan kayıtta lider ayakta başlar")
	EventBus.player_revived.disconnect(on_revived)
	map.free()
	await _physics()

## Karargâh hiç kurulmadan düşen lider: gece biter, sabah iskelenin yanında kalkar; oyun sürer.
func _test_no_headquarters() -> void:
	var map := await _new_map([])
	var p := _player()
	p.global_position.x = 500.0
	_night()
	p.health.take_damage(1.0e6)
	check(not GameState.is_game_over and DayNightManager.is_early_dawn(), "Karargâhsız gecede lider düşünce gün erken doğar")
	check(await _wait(func() -> bool: return not p.is_dead, 12.0), "Karargâhsız da ayağa kalkar")
	check(not DayNightManager.is_night(), "kalktığında gündüzdür")
	check(absf(p.global_position.x - SettlementBounds.hq_x(get_tree())) < 5.0, "Karargâh iskelesinin yanında kalkar")
	# Gündüz de kilitlenmez.
	p.health.take_damage(1.0e6)
	check(await _wait(func() -> bool: return not p.is_dead, p.gun.config.down_sec + 1.0), "gündüz düşünce de kalkar")
	map.free()
	await _physics()

# --- Kayıt yuvaları ---
func _test_save_slots() -> void:
	var sm := SaveManager
	var map := await _new_map(["Headquarters"])
	var hq := _hq()
	sm.delete_save()
	EventBus.day_started.emit(1)
	await _physics()
	check(not sm.has_save(sm.SLOT_MORNING), "ilk gün sabah kaydı yok")
	DayNightManager.day = 2
	_set_wood(11)
	check(sm.save_game(sm.SLOT_MANUAL), "elle kayıt")
	var manual := FileAccess.get_file_as_string(sm.main_path(sm.SLOT_MANUAL))
	_set_wood(22)
	hq.health.set_health(hq.health.max_health * 0.5)
	EventBus.day_started.emit(2)
	await _physics()
	check(sm.has_save(sm.SLOT_MORNING) and not sm.has_save(sm.SLOT_AUTO), "gün doğunca sabah kaydı yazılır")
	_set_wood(33)
	sm.request_autosave(true)
	await _physics()
	check(sm.has_save(sm.SLOT_AUTO), "gün içi otomatik kayıt ayrı yuvada")
	check(_saved_wood(sm.SLOT_MORNING) == 22, "gün içi kayıt sabahı ezmez")
	check(FileAccess.get_file_as_string(sm.main_path(sm.SLOT_MANUAL)) == manual and _saved_wood(sm.SLOT_MANUAL) == 11, "elle alınan kaydın üzerine yazılmaz")
	check(_saved_wood(&"") == 33, "yuva verilmezse en yeni kayıt")
	# Gündüz kaydını yüklemek ("Devam") aynı günün sabah kaydına dokunmaz
	DayNightManager.phase_time = 150.0
	hq.health.set_health(hq.health.max_health * 0.1)
	sm.save_game(sm.SLOT_AUTO)
	var morning := FileAccess.get_file_as_string(sm.main_path(sm.SLOT_MORNING))
	check(await sm.load_game(sm.SLOT_AUTO) and DayNightManager.phase_time >= 149.0, "gündüz kaydı yüklenir")
	await _physics()
	check(FileAccess.get_file_as_string(sm.main_path(sm.SLOT_MORNING)) == morning, "gündüz kaydı yüklenince sabah kaydı değişmez")
	hq = _hq()
	# Sığınak düştü: ekran, sabahtan sürdürme
	var over := load("res://scenes/ui/game_over.tscn").instantiate() as GameOverScreen
	add_child(over)
	hq.health.take_damage(1.0e6)
	check(over.is_shown() and over.morning_button().visible, "Sığınak düştü ekranında sabah düğmesi")
	check(not sm.has_save(sm.SLOT_AUTO) and sm.has_save(sm.SLOT_MORNING) and sm.has_save(sm.SLOT_MANUAL), "oyun bitince yalnız gün içi otomatik kayıt silinir")
	over.morning_button().pressed.emit()
	await _physics()
	check(not get_tree().paused and not GameState.is_game_over, "sabah kaydından sürünce oyun açılır")
	check(DayNightManager.day == 2 and ResourceManager.get_amount(Const.RES_WOOD) == 22, "o günün sabahına dönülür")
	check(_hq() != null and absf(_hq().health.health - _hq().health.max_health * 0.5) < 1.0, "Karargâh sabahki canıyla ayakta")
	over.free()
	# Sabah kaydı yoksa düğme gizli
	sm.delete_save(sm.SLOT_MORNING)
	var over2 := load("res://scenes/ui/game_over.tscn").instantiate() as GameOverScreen
	add_child(over2)
	EventBus.game_over.emit({})
	check(over2.is_shown() and not over2.morning_button().visible, "sabah kaydı yoksa düğme gizli")
	over2.free()
	get_tree().paused = false
	# Başka günün kaydı yüklenince sabah yuvası o oyuna geçer
	sm.save_game(sm.SLOT_MORNING)
	DayNightManager.day = 5
	sm.save_game(sm.SLOT_MORNING)
	check(await sm.load_game(sm.SLOT_MANUAL), "elle kayıt yüklenir")
	check(_saved_wood(sm.SLOT_MORNING) == 11, "yüklenen oyunda 5. günün sabahına atlanamaz")
	# Yeniden başlarken elle kayıt durur
	sm._on_restart_requested()
	check(not sm.has_save(sm.SLOT_MORNING) and not sm.has_save(sm.SLOT_AUTO) and sm.has_save(sm.SLOT_MANUAL), "yeniden başlamak elle kaydı silmez")
	sm.delete_save()
	check(not sm.has_save(), "delete_save bütün yuvaları siler")
	map.free()
	await _physics()

func _set_wood(n: int) -> void:
	ResourceManager.spend({Const.RES_WOOD: ResourceManager.get_amount(Const.RES_WOOD)})
	ResourceManager.add(Const.RES_WOOD, n)

func _saved_wood(slot: StringName) -> int:
	var d := SaveManager.read_save(slot)
	return int(d.saveables.resources.get("wood", -1)) if not d.is_empty() else -1

# --- Tek asker ---
func _test_solo_side() -> void:
	var map := await _new_map(WALLS)
	var um := map.get_node("Systems/UnitManager") as UnitManager
	var left := SettlementBounds.edge_x(get_tree(), -1.0)
	var right := SettlementBounds.edge_x(get_tree(), 1.0)
	um.solo_side = 0.0
	# Sağdaki merkeze daha yakın değil ama duvarına daha yakın.
	var zr := _zombie(right + 60.0)
	var zl := _zombie(left - 80.0)
	check(um.threatened_side() == 1.0, "yan, duvarına en yakın zombiye göre seçilir")
	um.solo_side = 1.0
	zl.global_position.x = left - 5.0
	check(um.threatened_side() == 1.0, "seçilen yanda tehdit sürdükçe yan değişmez")
	zr.free()
	check(um.threatened_side() == -1.0, "seçilen yan temizlenince öteki yana geçilir")
	zl.roam_enabled = true
	check(um.threatened_side() == 0.0, "gündüz dolaşan zombi yan seçtirmez")
	zl.free()
	# Duvarı aşan zombiye asker gider
	var s := um.spawn_unit(Const.ROLE_SOLDIER, Vector2(left + 40.0, 0), -1.0, false)
	_night()
	_player().global_position.x = -1500.0
	var z := _zombie(_hq().global_position.x + 60.0)
	check(await _wait(func() -> bool: return z.health.health < z.health.max_health, 12.0), "asker Karargâh'ı döven zombiye yetişir")
	check(s.intercept == z or z.health.health <= 0.0, "asker o zombiyi üstlenir")
	_clear_zombies()
	map.free()
	await _physics()

# --- Gerçek geceler ---
## Askersiz geceleri oynatır; oyun `days`. gecede ya da öncesinde biterse biten geceyi, bitmezse 0 döndürür.
## `day_sec`: her gecenin önünde oynanan gündüz (sn; uzunsa hasar gündüz onarılır).
func _play_nights(built: Array, leader_x: float, days: int, day_sec := 0.5) -> int:
	var map := await _new_map(built)
	var p := _player()
	var old := Engine.time_scale
	Engine.time_scale = 4.0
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
	Engine.time_scale = old
	var ended := DayNightManager.day if GameState.is_game_over else 0
	print("  %s, lider x=%s: gece sonu Karargâh canı %s, %s" % ["duvarlı" if built.size() > 1 else "duvarsız", leader_x, ", ".join(log), "%d. gece düştü" % ended if ended > 0 else "ayakta"])
	_clear_zombies()
	map.free()
	await _physics()
	return ended

func _test_real_nights() -> void:
	var hq_x := 78.0
	check(await _play_nights(WALLS, hq_x, 2) == 0, "iki duvarla Karargâh'ta bekleyen ilk iki geceyi atlatır")
	check(await _play_nights(["Headquarters"], hq_x, 2) == 0, "duvarsız, Karargâh'ta bekleyen ilk iki geceyi atlatır")
	check(await _play_nights(WALLS, 2500.0, 2) == 0, "lider uzaktayken de ilk iki gece Karargâh düşmez")
	var fell := await _play_nights(["Headquarters"], 2500.0, 10, 60.0)
	check(fell >= 3 and fell <= 10, "savunmasız ve askersiz yerleşim en geç 10. gece düşer (%d)" % fell)

func run() -> int:
	var sm := SaveManager
	var old := [sm.save_dir, sm.require_main_scene, sm.reload_scene_on_load, sm.min_autosave_interval_sec]
	sm.save_dir = SAVE_DIR
	sm.reload_scene_on_load = false
	sm.min_autosave_interval_sec = 1000000.0
	var on_over := func(_s: Dictionary) -> void: _overs += 1
	EventBus.game_over.connect(on_over)
	await _physics()
	sm.require_main_scene = false
	await _test_save_slots()
	sm.require_main_scene = true
	await _test_siege()
	await _test_retreat_through_wall()
	await _test_leader_falls()
	await _test_no_headquarters()
	await _test_solo_side()
	await _test_real_nights()
	EventBus.game_over.disconnect(on_over)
	sm.delete_save()
	sm.save_dir = old[0]
	sm.require_main_scene = old[1]
	sm.reload_scene_on_load = old[2]
	sm.min_autosave_interval_sec = old[3]
	_reset()
	return failures
