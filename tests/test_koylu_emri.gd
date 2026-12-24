extends Node
## Peşindeki köylüyü işe koyma (Aşama 2, KARARLAR 96): düğmenin görünmesi, gerçek dokunuşla Topla / Bırak,
## takibin kendiliğinden bitmesi, bedeli ödenen işe girme, emirsiz çalışma, sıra ve yer sınırı, verilen işin
## korunması, rol tezgâhı ve son işçi, gece, bölge sınırı, asker emriyle birlikte, kayıt.

const MAP := "res://scenes/world/test_map.tscn"
const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER
const E := Const.ROLE_ENGINEER
const BASE := ["Headquarters", "WallNearLeft", "WallNearRight"]
## Boş ekran noktası (kontrollerin ve HUD'un dışında).
const FREE := Vector2(400, 200)

var failures := 0
var map: Node
var um: UnitManager
var player: Player
var touch: TouchControls
var button: OrderButton

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (köylü emri): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _wait(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return cond.call()

func _reset() -> void:
	get_tree().paused = false
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	Equipment.reset()
	DayNightManager.reset()

## Haritayı açar, `built` noktalarını kurar. Başlangıçta 2 köylü vardır. Bol malzeme verilir.
func _open_map(built: Array = BASE) -> void:
	_reset()
	map = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	um = map.get_node("Systems/UnitManager") as UnitManager
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	touch = map.get_node("UI/TouchControls") as TouchControls
	button = touch.order_button
	for nm: String in built:
		_build(nm)
	map.refresh_reveals()
	await get_tree().create_timer(0.6, true, true).timeout
	var box := map.get_node("UI/DialogueBox") as DialogueBox
	for i in 100:
		if not box.is_showing():
			break
		box.advance()
		await get_tree().process_frame
	await _physics()
	player.global_position.x = 0.0

func _close_map() -> void:
	map.free()
	_reset()
	await _physics()

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _build(nm: String) -> void:
	var s := _site(nm)
	s._spawn_building(-1.0, {}, 1)
	EventBus.building_completed.emit(s.building)

func _stock(n := 40) -> void:
	for t in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
		ResourceManager.set_capacity(t, -1)
		ResourceManager.add(t, n)

func _workers() -> Array:
	return um.get_units(W)

func _night(on := true) -> void:
	DayNightManager.phase = DayNightManager.Phase.NIGHT if on else DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0

func _touch(pressed: bool, p: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = get_tree().root.get_final_transform() * p
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _press_order() -> void:
	var c := button.get_global_rect().get_center()
	_touch(true, c)
	await _physics()
	_touch(false, c)
	await _physics()

func run() -> int:
	HintStore.reset()  # aynı süreçte önce koşan test ipucuları göstermiş olabilir
	await _test_button()
	await _test_follow_ends()
	await _test_paid_by_touch()
	await _test_without_orders()
	await _test_room_and_roles()
	await _test_who_is_called()
	await _test_role_stand()
	await _test_limits()
	await _test_far_obstacle()
	await _test_with_soldiers()
	await _test_save()
	return failures

# --- Düğme ---
func _test_button() -> void:
	await _open_map([])
	check(not button.visible, "Karargâh kurulmadan düğme yok")
	_build("Headquarters")
	await _physics()
	check(button.visible and button.label_text == "Topla", "Karargâh kurulunca asker olmadan da belirir: %s" % button.label_text)
	check(um.escorts().is_empty() and um.called().is_empty(), "emir verilmeden kimse peşe takılmaz")
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	check(hints.queued_hints().has(HintOverlay.CALL) or hints.current_id() == HintOverlay.CALL, "düğmeyle ipucusu gelir")
	await _press_order()
	check(um.called().size() == 2 and button.label_text == "Bırak", "ilk basış iki köylüyü takar: %d, %s" % [um.called().size(), button.label_text])
	check(button.follow_ratio() > 0.9 and button.is_processing(), "kalan süre düğmede görünür: %s" % button.follow_ratio())
	check(HintStore.is_seen(HintOverlay.CALL) and not hints.queued_hints().has(HintOverlay.CALL), "basınca ipucusu düşer")
	await _press_order()
	check(um.called().is_empty() and button.label_text == "Topla" and not button.is_processing(), "ikinci basış bırakır: %s" % button.label_text)
	check(await _wait(func() -> bool: return _workers().any(func(u: Unit) -> bool: return u.job != null), 3.0), "bırakılan köylü hemen iş alır")
	# Gece asker yokken çağrılacak kimse yoktur.
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	EventBus.night_started.emit(1)
	check(not button.visible, "askersiz gecede düğme gizlenir")
	DayNightManager.phase = DayNightManager.Phase.DAY
	EventBus.day_started.emit(1)
	check(button.visible, "gündüz geri gelir")
	await _close_map()

# --- Takip ve kendiliğinden bitmesi ---
func _test_follow_ends() -> void:
	await _open_map()
	check(await _wait(func() -> bool: return _workers().all(func(u: Unit) -> bool: return u.job != null and u.job.type == Job.Type.GATHER), 5.0), "emirsiz köylüler toplar")
	um.toggle_order(player.global_position.x)
	var a := _workers()[0] as Unit
	check(um.called().size() == 2 and a.job == null, "gelir işindeki köylü de çağrılır, işini bırakır")
	player.global_position.x = -300.0
	check(await _wait(func() -> bool: return _workers().all(func(u: Unit) -> bool: return absf(u.global_position.x + 300.0) < 90.0), 10.0), "lidere yetişirler")
	check(a.state == Unit.State.FOLLOWING and a.job == null, "peşindeyken iş almaz")
	# Yanlışlıkla basılsa da takip kendi biter ve toplama sürer.
	var left := a.called_left
	check(left > 0.0 and left <= um.setup.villager_follow_sec and um.setup.villager_follow_sec <= DayNightManager.day_length * 0.15,
			"süre sınırlı ve günün küçük bir parçası: %s" % left)
	check(await _wait(func() -> bool: return um.called().is_empty(), left + 0.5), "süre dolunca kendiliğinden biter")
	await _physics()
	check(button.label_text == "Topla", "düğme de döner")
	check(await _wait(func() -> bool: return _workers().all(func(u: Unit) -> bool: return u.job != null and u.job.type == Job.Type.GATHER), 3.0), "toplamaya dönerler")
	await _close_map()

# --- Bedeli dokunuşla ödenen işe girme ---
func _test_paid_by_touch() -> void:
	await _open_map()
	_stock()
	# Boşta bekleyen üçüncü köylü inşaatın dibinde: yine de peşindekiler girer.
	var idle := um.spawn_unit(W, Vector2(-90, 0))
	idle.process_mode = Node.PROCESS_MODE_DISABLED
	var site := _site("WoodWorkshop")
	player.global_position.x = 300.0
	for u: Unit in _workers():
		u.global_position.x = -90.0 if u == idle else 300.0
	for u: Unit in _workers():
		if u != idle:
			u.call_to_leader(um.setup.villager_follow_sec)
	player.global_position.x = site.global_position.x
	await _physics(4)
	check(player.current_target == site, "bedelli hedef seçili")
	_touch(true, FREE)
	check(await _wait(func() -> bool: return site.state == BuildSite.State.BUILDING, 4.0), "bedel dolar")
	_touch(false, FREE)
	var job := site.job
	check(job.worker_count() == 2 and not job.has_worker(idle), "peşindeki iki köylü işe girer: %d" % job.worker_count())
	check(um.called().is_empty(), "işe giren artık peşinde değildir")
	player.global_position.x = 300.0
	check(await _wait(func() -> bool: return site.state == BuildSite.State.BUILT, 60.0), "köylüler binayı kurar")
	check(await _wait(func() -> bool: return _workers().filter(func(u: Unit) -> bool: return u != idle and u.job != null and Unit.INCOME_JOBS.has(u.job.type)).size() == 2, 6.0),
			"işi biten köylü gelir işine döner")
	await _close_map()

# --- Emirsiz: en yakın boş köylü, sonra gelir işindeki ---
func _test_without_orders() -> void:
	await _open_map()
	_stock()
	var site := _site("WoodWorkshop")
	var busy := _workers()[0] as Unit
	var far := _workers()[1] as Unit
	var near := um.spawn_unit(W, Vector2(site.global_position.x + 120.0, 0))
	for u: Unit in [busy, far, near]:
		u.process_mode = Node.PROCESS_MODE_DISABLED
		u._drop_job()
	busy.global_position.x = site.global_position.x
	far.global_position.x = 400.0
	var gather: Job = null
	for j: Job in JobBoard.open_jobs():
		if j.type == Job.Type.GATHER:
			gather = j
	check(busy.start_job(gather), "biri toplama işinde")
	site.interact(player)
	check(site.job.workers == [near], "en yakın boş köylü gelir, işi olan yakındaki değil: %s" % [site.job.workers])
	# Boş köylü yoksa gelir işindeki en yakın gelir.
	near._drop_job()
	near.injured = true
	far.injured = true
	JobBoard.release(site.job)
	check(um.send_workers(site.job) == 1 and busy.job == site.job and not gather.has_worker(busy), "boş yoksa toplayan gelir, yığının yeri boşalır")
	near.injured = false
	far.injured = false
	for u: Unit in [busy, far, near]:
		u.process_mode = Node.PROCESS_MODE_INHERIT
	check(await _wait(func() -> bool: return site.state == BuildSite.State.BUILT, 60.0), "hiç emir verilmeden bina kurulur")
	await _close_map()

# --- Yer sınırı, rol şartı, verilen işin korunması ---
func _test_room_and_roles() -> void:
	await _open_map()
	_stock()
	var site := _site("WoodWorkshop")
	for i in 3:
		um.spawn_unit(W, Vector2(20.0 * i, 0))
	await _physics()
	um.toggle_order(0.0)
	check(um.called().size() == 5, "beş köylü peşinde: %d" % um.called().size())
	var slots := um.called().map(func(u: Unit) -> int: return u.escort_slot)
	check(slots == [0, 1, 2, 3, 4], "üst üste durmazlar: %s" % [slots])
	site.interact(player)
	check(site.job.worker_count() == site.job.max_workers and um.called().size() == 5 - site.job.max_workers, "sığmayan peşinde kalır: %d" % um.called().size())
	# Tek kişilik iş ve mühendis işi.
	var eng := um.spawn_unit(E, Vector2(200, 0))
	eng.process_mode = Node.PROCESS_MODE_DISABLED
	var spot := Node2D.new()
	map.add_child(spot)
	var ej := Job.new(Job.Type.BUILD, spot, 1000.0)
	ej.required_role = E
	JobBoard.post(ej)
	check(um.send_workers(ej) == 1 and ej.has_worker(eng) and um.called().size() == 5 - site.job.max_workers, "mühendis işine peşindeki köylü değil mühendis girer")
	# Kalanlardan işe en yakını girer (hangisi olduğu koşudan koşuya değişir).
	var rest := um.called()
	var clear := Job.new(Job.Type.CLEAR, spot, 1000.0)
	JobBoard.post(clear)
	check(um.send_workers(clear) == 1 and rest.has(clear.worker), "kalan köylü sonraki işe girer")
	var left := clear.worker as Unit
	# Daha öncelikli bir inşaat açılınca verilen iş bırakılmaz; bitince her zamanki sıra geçerlidir.
	var other := Job.new(Job.Type.BUILD, spot, 1000.0)
	other.max_workers = 1
	JobBoard.post(other)
	for u: Unit in _workers():
		if u != left:
			u.process_mode = Node.PROCESS_MODE_DISABLED
	await _physics(40)
	check(left.job == clear, "oyuncunun verdiği iş bitene kadar sürer")
	JobBoard.cancel(clear)
	check(await _wait(func() -> bool: return left.job == other, 2.0), "sonra öncelikli işe geçer")
	await _close_map()

# --- Kim çağrılır ---
func _test_who_is_called() -> void:
	await _open_map()
	_stock()
	var site := _site("WoodWorkshop")
	var builder := _workers()[0] as Unit
	var other := _workers()[1] as Unit
	site.interact(player)
	# Ödemeyle hangisinin çağrıldığı yerlerine bağlıdır: ikisi de bıraktırılır, işe `builder` girer.
	builder._drop_job()
	other._drop_job()
	check(builder.start_job(site.job), "inşaata biri verildi")
	other.global_position.x = um.setup.rally_radius + 100.0
	other.process_mode = Node.PROCESS_MODE_DISABLED
	var denied: Array[String] = []
	var on_denied := func(_t: Node, reason: String) -> void: denied.append(reason)
	EventBus.interaction_denied.connect(on_denied)
	await _press_order()
	EventBus.interaction_denied.disconnect(on_denied)
	check(builder.job == site.job and um.called().is_empty(), "inşaattaki köylü işinden çekilmez, uzaktaki çağrılmaz")
	check(denied == ["Yakında çağrılacak kimse yok"], "neden söylenir: %s" % [denied])
	# Yaralanan ve tezgâha çağrılan köylünün takibi düşer.
	other.global_position.x = 0.0
	um.toggle_order(0.0)
	check(other.is_called(), "boş köylü çağrılır")
	other.health.take_damage(other.health.max_health * 0.8)
	check(other.injured and not other.is_called(), "yaralananın takibi düşer")
	check(um.call_villagers(0.0) == 0, "yaralı çağrılmaz")
	await _close_map()

# --- Rol tezgâhı ve son işçi ---
func _test_role_stand() -> void:
	await _open_map()
	var near := _workers()[0] as Unit
	var follower := _workers()[1] as Unit
	for u: Unit in [near, follower]:
		u.process_mode = Node.PROCESS_MODE_DISABLED
		u._drop_job()
	near.global_position.x = 0.0
	follower.global_position.x = 300.0
	follower.call_to_leader(10.0)
	check(um.send_to_stand(W, S, 60.0) == follower and not follower.is_called() and follower.pending_role == S, "silahı peşindeki köylü alır")
	near.call_to_leader(10.0)
	check(um.role_change_block(W, S) == &"last_worker" and um.send_to_stand(W, S, 60.0) == null and near.is_called(), "peşindeki son işçi asker olmaz")
	near.set_role(S)
	check(not near.is_called() and not near.has_order(), "rolü doğrudan değişen köylünün takibi biter")
	await _close_map()

# --- Gece, dönüş vakti, bölge sınırı ---
func _test_limits() -> void:
	await _open_map()
	_stock()
	um.toggle_order(0.0)
	check(um.called().size() == 2, "gündüz çağrılır")
	_night()
	EventBus.night_started.emit(1)
	await _physics()
	check(um.called().is_empty(), "gece takip biter")
	check(await _wait(func() -> bool: return _workers().all(func(u: Unit) -> bool: return u.is_sheltered()), 15.0), "köylüler Karargâh'a sığınır")
	check(um.toggle_order(0.0) == &"" and um.called().is_empty(), "sığınan köylü çağrılmaz")
	var site := _site("WoodWorkshop")
	site.interact(player)
	check(site.state == BuildSite.State.BUILDING and not site.job.is_claimed(), "gece ödenen işe kimse dışarı çıkarılmaz")
	_night(false)
	check(await _wait(func() -> bool: return site.job != null and site.job.is_claimed(), 3.0), "sabah kendiliğinden girerler")
	JobBoard.cancel(site.job)
	# Lider başka bölgeye geçince köylü izlemez.
	um.toggle_order(0.0)
	check(not um.called().is_empty(), "yeniden çağrılır")
	var out := 0.0
	while RegionManager.region_at(out) == RegionManager.region_at(0.0):
		out -= 100.0
	player.set_physics_process(false)
	player.global_position.x = out - 50.0
	await _physics()
	check(um.called().is_empty(), "lider yerleşimin bölgesinden çıkınca bırakır")
	# Dönüş vakti gelince duvar dışındaki lideri izlemez.
	player.global_position.x = SettlementBounds.edge_x(get_tree(), -1.0) - 150.0
	for u: Unit in _workers():
		u.global_position.x = -200.0
	DayNightManager.phase_time = DayNightManager.current_phase_length() - 2.0
	check(um.call_villagers(player.global_position.x) == 0, "akşam duvar dışına çağrılmaz")
	await _close_map()

# --- Uzaktaki ödenmiş engel ---
func _test_far_obstacle() -> void:
	await _open_map()
	_stock()
	StoryState.set_flag(&"askeri_kayitlari")
	var gate: RegionObstacle = null
	for n in get_tree().get_nodes_in_group(Const.GROUP_OBSTACLES):
		if (n as RegionObstacle).region_id == &"sanayi":
			gate = n as RegionObstacle
	check(gate != null and gate.keep_worker, "Sanayi barikatında iş yolda bırakılmaz")
	gate.interact(player)
	var w := gate.job.worker as Unit
	check(w != null, "ödenince bir köylü yola çıkar")
	# Yakında onarım ve inşaat ilan edilir: yoldaki köylü dönmez, evdeki alır.
	var spot := Node2D.new()
	map.add_child(spot)
	for t in [Job.Type.REPAIR, Job.Type.BUILD]:
		JobBoard.post(Job.new(t, spot, 1000.0))
	await _physics(60)
	check(gate.job.has_worker(w) and w.job == gate.job, "yoldaki köylü daha öncelikli işe dönmez")
	# Gece iş düşer; sabah, onarımlar dururken yeniden bir köylü yola çıkar.
	_night()
	EventBus.night_started.emit(1)
	await _physics()
	check(gate.job != null and not gate.job.is_claimed(), "gece iş bırakılır")
	_night(false)
	EventBus.day_started.emit(2)
	check(gate.job.is_claimed(), "sabah yeniden bir köylü gönderilir")
	await _physics(60)
	w = gate.job.worker as Unit
	w.global_position.x = gate.get_work_point().global_position.x
	await _wait(func() -> bool: return gate.is_cleared(), 60.0)
	check(gate.is_cleared(), "engel o gün açılır")
	await _close_map()

# --- Askerlerle birlikte ---
func _test_with_soldiers() -> void:
	await _open_map()
	_stock()
	var s := um.spawn_unit(S, Vector2(0, 0))
	await _physics()
	await _press_order()
	check(s.escort and um.called().size() == 2 and button.label_text == "Burada tut", "tek basış ikisini de takar")
	check(um.escorts() == [s] and s.escort_slot == 0, "köylü asker sayılmaz, asker önde sıralanır")
	_site("WoodWorkshop").interact(player)
	check(um.called().is_empty() and s.escort, "köylüler işe girer, asker peşinde kalır")
	um.toggle_order(0.0)
	for u: Unit in _workers():
		u._drop_job()
		u.call_to_leader(10.0)
	um.set_escort(s, true)
	await _press_order()
	check(s.is_holding() and um.called().is_empty() and button.label_text == "Topla", "\"Burada tut\" askeri mevzilendirir, köylüyü bırakır")
	_night()
	button.refresh()
	check(button.visible and um.toggle_order(0.0) == &"rally" and s.escort and um.called().is_empty(), "gece yalnız asker toplanır")
	await _close_map()

# --- Kayıt ---
func _test_save() -> void:
	await _open_map()
	var a := _workers()[0] as Unit
	a.set_cargo(Const.RES_WOOD, 3)
	um.toggle_order(0.0)
	check(a.is_called() and a.cargo_amount == 3, "yükü sırtında gelir")
	var data: Dictionary = JSON.parse_string(JSON.stringify(um.get_save_data()))
	um.load_save_data(data)
	await _physics()
	var list := _workers()
	check(list.size() == 2 and um.called().is_empty() and button.label_text == "Topla", "yüklenen köylüler kendi işine bakar")
	check((list[0] as Unit).cargo_amount == 3 or ResourceManager.get_amount(Const.RES_WOOD) >= 3, "yük kaybolmaz")
	await _close_map()
