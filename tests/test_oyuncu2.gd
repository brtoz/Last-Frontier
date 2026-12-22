extends Node
## A3. Oyuncu 2 testleri: koşu ve dayanıklılık, ekipman bonusları, çanta (toplama, dolu, yerleşimde
## boşalma, depo doluyken kalma), ödüllerin çantayı atlaması, görev sayımı, kayıt, göstergeler, fener.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const WOOD_SCENE := preload("res://scenes/world/pickups/wood_pickup.tscn")
const CACHE_SCENE := preload("res://scenes/world/caches/supply_cache.tscn")
const QM_SCENE := preload("res://scenes/systems/quest_manager.tscn")
const TOUCH_SCENE := preload("res://scenes/ui/touch_controls/touch_controls.tscn")

var failures := 0
var player: Player

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	ResourceManager.reset()
	Equipment.reset()
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	# Fizik adımı elle sürülür (yerleşimde kendiliğinden boşalmasın).
	player.set_physics_process(false)
	player.global_position = Vector2(2000, 0)
	_test_run_and_stamina()
	_test_equipment_bonus()
	_test_bag_pickup()
	_test_deposit()
	_test_rewards_skip_bag()
	_test_quest_count()
	_test_save()
	_test_gauges()
	_test_lantern()
	player.queue_free()
	_remove_test_equipment()
	Equipment.reset()
	ResourceManager.reset()
	VirtualJoystick.run_requested = false
	return failures

# --- Koşu ve dayanıklılık ---
func _test_run_and_stamina() -> void:
	var st := player.stamina
	check(st != null and PlayerStamina.of(player) == st, "Stamina düğümü")
	st.refill()
	check(is_equal_approx(st.value, 100.0) and is_equal_approx(st.max_value(), 100.0), "dayanıklılık 100")
	var events: Array = []
	var on_st := func(v: float, m: float) -> void: events.append([v, m])
	EventBus.player_stamina_changed.connect(on_st)
	# Koşu: hız ×1,6, saniyede 20 azalır.
	player.step_movement(1.0, true, 1.0)
	check(player.is_running, "koşu isteğiyle koşar")
	check(is_equal_approx(player.velocity.x, player.speed * 1.6), "koşu hızı ×1,6")
	check(is_equal_approx(st.value, 80.0), "koşarken saniyede 20 azalır")
	check(not events.is_empty(), "player_stamina_changed yayılır")
	# Yürüyüş: dolar, hız normal.
	player.step_movement(0.5, false, 1.0)
	check(not player.is_running and is_equal_approx(player.velocity.x, player.speed * 0.5), "yürüyüş hızı")
	check(is_equal_approx(st.value, 92.0), "yürürken saniyede 12 dolar")
	# Dururken koşu isteği koşturmaz, dolar.
	player.step_movement(0.0, true, 0.5)
	check(not player.is_running and is_equal_approx(st.value, 98.0), "dururken koşulmaz, dolar")
	# Tükenme ve 2 sn bekleme.
	st.refill()
	for i in 5:
		player.step_movement(1.0, true, 1.0)
	check(is_zero_approx(st.value), "koşu dayanıklılığı bitirir")
	check(st.is_exhausted() and not st.can_run(), "tükenince bekleme başlar")
	player.step_movement(1.0, true, 1.0)
	check(not player.is_running, "beklemede koşulamaz")
	check(is_equal_approx(player.velocity.x, player.speed), "beklemede yürüme hızı")
	player.step_movement(1.0, true, 1.05)
	check(not st.is_exhausted(), "2 sn sonra bekleme biter")
	player.step_movement(1.0, true, 0.1)
	check(player.is_running, "bekleme bitince yeniden koşar")
	EventBus.player_stamina_changed.disconnect(on_st)
	# Koşu isteği joystick'ten okunur (halka ve süre: test_gorev_oku.gd); klavye koşturmaz.
	player.run_input_override = -1
	VirtualJoystick.run_requested = true
	check(player.wants_run(), "joystick koşu istiyor")
	VirtualJoystick.run_requested = false
	check(not player.wants_run(), "joystick istemiyorsa yürüyüş")
	st.refill()

# --- Ekipman bonusları ---
func _add_test_equipment(id: StringName, bonuses: Dictionary) -> void:
	var d := EquipmentData.new()
	d.id = id
	d.bonuses = bonuses
	Equipment._catalog[d.id] = d

func _remove_test_equipment() -> void:
	for id in [&"t_a3_botlar", &"t_a3_canta", &"fener"]:
		var d := Equipment.get_data(id)
		if d != null and d.resource_path == "":
			Equipment._catalog.erase(id)

func _test_equipment_bonus() -> void:
	var st := player.stamina
	var bag := player.bag
	st.refill()
	_add_test_equipment(&"t_a3_botlar", {&"stamina_max": 40})
	_add_test_equipment(&"t_a3_canta", {&"bag_capacity": 10})
	var caps: Array = []
	var on_bag := func(_c: Dictionary, cap: int) -> void: caps.append(cap)
	EventBus.bag_changed.connect(on_bag)
	Equipment.grant(&"t_a3_botlar")
	Equipment.grant(&"t_a3_canta")
	check(is_equal_approx(st.max_value(), 140.0), "Sağlam Botlar: dayanıklılık 140")
	check(is_equal_approx(st.value, 140.0), "doluyken yeni üst sınıra dolar")
	check(bag.capacity() == 30, "Büyük Çanta: kapasite 30")
	check(caps.has(30), "kapasite değişince bag_changed")
	EventBus.bag_changed.disconnect(on_bag)
	Equipment.reset()
	st.tick(0.0, false)
	check(is_equal_approx(st.max_value(), 100.0) and st.value <= 100.0, "ekipmansız 100")
	check(bag.capacity() == 20, "ekipmansız kapasite 20")

# --- Çanta: toplama ---
func _test_bag_pickup() -> void:
	ResourceManager.reset()
	var bag := player.bag
	bag.clear()
	player.global_position = Vector2(2000, 0)
	var wood0 := ResourceManager.get_amount(Const.RES_WOOD)
	var p: ResourcePickup = WOOD_SCENE.instantiate()
	p.amount = 4
	p.uses = 10
	add_child(p)
	var changes: Array = []
	var on_bag := func(c: Dictionary, cap: int) -> void: changes.append([c, cap])
	EventBus.bag_changed.connect(on_bag)
	p.interact(player)
	check(bag.total() == 20 and bag.is_full(), "tek dokunuş çantayı doldurur")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood0, "pickup stoğa doğrudan girmez")
	check(not changes.is_empty() and int(changes[-1][0].get(Const.RES_WOOD, 0)) == 20 and int(changes[-1][1]) == 20, "bag_changed içerik ve kapasite")
	check(p.remaining == 5 and p.units_left() == 20, "sığmayan yığında kalır")
	player.update_target([p])
	check(p.get_prompt() == "Çanta dolu", "dolu çanta istemi")
	check(p.can_interact(player), "dolu çantada nesne seçili kalır (istem görünsün)")
	var denied: Array = []
	var on_denied := func(_t: Node, reason: String) -> void: denied.append(reason)
	EventBus.interaction_denied.connect(on_denied)
	p.interact(player)
	EventBus.interaction_denied.disconnect(on_denied)
	check(bag.total() == 20 and p.units_left() == 20, "dolu çantayla toplanamaz")
	check(denied == ["Çanta dolu"], "dolu çantada dokunuş reddedilir: %s" % [denied])
	# Kısmi sığma: kalan kısım yığında bekler.
	bag.contents[Const.RES_WOOD] = 18
	p.interact(player)
	check(bag.total() == 20 and p.taken == 2 and p.remaining == 5, "kısmen sığan alınır, kalan bekler")
	bag.contents[Const.RES_WOOD] = 0
	check(p.get_prompt().contains("18"), "istem yığında kalan miktarı gösterir: %s" % p.get_prompt())
	bag.contents[Const.RES_WOOD] = 6
	p.interact(player)
	check(p.taken == 0 and p.remaining == 1 and bag.get_amount(Const.RES_WOOD) == 20, "kalan 18'in sığan 14'ü alınır")
	# Çantasız aktör (eski yol): doğrudan stok.
	var w := ResourceManager.get_amount(Const.RES_WOOD)
	p.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == w + 4, "çantasız aktör doğrudan stoğa")
	EventBus.bag_changed.disconnect(on_bag)
	player.update_target([])
	p.queue_free()
	bag.clear()

# --- Yerleşimde boşalma ---
func _test_deposit() -> void:
	ResourceManager.reset()
	var bag := player.bag
	bag.clear()
	check(bag.is_in_settlement(0.0) and bag.is_in_settlement(-340.0) and bag.is_in_settlement(349.0), "duvarların içi yerleşim")
	check(not bag.is_in_settlement(360.0) and not bag.is_in_settlement(-800.0), "duvar dışı yerleşim değil")
	bag.add(Const.RES_WOOD, 6)
	bag.add(Const.RES_METAL, 3)
	var deposits: Array = []
	var on_dep := func(c: Dictionary) -> void: deposits.append(c)
	EventBus.bag_deposited.connect(on_dep)
	var wood0 := ResourceManager.get_amount(Const.RES_WOOD)
	var metal0 := ResourceManager.get_amount(Const.RES_METAL)
	bag.tick(0.1, 1500.0)
	check(bag.total() == 9 and deposits.is_empty(), "yerleşim dışında boşalmaz")
	bag.tick(0.1, 100.0)
	check(bag.is_empty(), "yerleşimde çanta boşalır")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood0 + 6 and ResourceManager.get_amount(Const.RES_METAL) == metal0 + 3, "kaynak depoya geçer")
	check(deposits.size() == 1 and int(deposits[0].get(Const.RES_WOOD, 0)) == 6 and int(deposits[0].get(Const.RES_METAL, 0)) == 3, "bag_deposited içeriği")
	# Depo doluyken artan çantada kalır.
	ResourceManager.set_capacity(Const.RES_WOOD, ResourceManager.get_amount(Const.RES_WOOD) + 2)
	bag.add(Const.RES_WOOD, 5)
	bag.deposit()
	check(bag.get_amount(Const.RES_WOOD) == 3, "depoya sığmayan çantada kalır")
	check(ResourceManager.free_space(Const.RES_WOOD) == 0, "depo doldu")
	deposits.clear()
	check(bag.deposit().is_empty() and deposits.is_empty(), "depo doluyken boş aktarım sinyal yaymaz")
	ResourceManager.set_capacity(Const.RES_WOOD, -1)
	# Oyuncunun fizik adımı da boşaltır.
	player.global_position = Vector2(0, 0)
	player._physics_process(0.3)
	check(bag.is_empty(), "oyuncu yerleşimdeyken çanta boşalır")
	player.global_position = Vector2(2000, 0)
	EventBus.bag_deposited.disconnect(on_dep)

# --- Ödüller çantayı atlar ---
func _test_rewards_skip_bag() -> void:
	ResourceManager.reset()
	var bag := player.bag
	bag.clear()
	player.global_position = Vector2(2000, 0)
	var cache: SupplyCache = CACHE_SCENE.instantiate()
	cache.contents = {"food": 4}
	add_child(cache)
	var food0 := ResourceManager.get_amount(Const.RES_FOOD)
	cache.interact(player)
	check(ResourceManager.get_amount(Const.RES_FOOD) > food0 and bag.is_empty(), "depo (cache) ödülü doğrudan stoğa")
	cache.queue_free()
	var qm := _new_qm()
	var q := QuestData.new()
	q.id = &"t_a3_odul"
	q.title = "t"
	q.objectives.append(QuestObjective.make(QuestObjective.FLAG, "t_a3_bayrak"))
	q.reward_resources = {"metal": 7}
	qm.register(q)
	qm.start(&"t_a3_odul")
	var metal0 := ResourceManager.get_amount(Const.RES_METAL)
	StoryState.set_flag(&"t_a3_bayrak")
	qm._process(0.0)
	check(qm.is_completed(&"t_a3_odul"), "ödül görevi tamam")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal0 + 7 and bag.is_empty(), "görev ödülü doğrudan stoğa")
	StoryState.clear_flag(&"t_a3_bayrak")
	_free_qm(qm)

# --- Görev sayımı ---
func _new_qm() -> QuestManager:
	var m: QuestManager = QM_SCENE.instantiate()
	m.auto_begin = false
	m.quest_dir = ""
	m.document_dir = ""
	add_child(m)
	m.begin()
	return m

func _free_qm(m: QuestManager) -> void:
	m.remove_from_group(QuestManager.GROUP)
	m.remove_from_group(Const.GROUP_SAVEABLE)
	m.free()

func _test_quest_count() -> void:
	ResourceManager.reset()
	ResourceManager.set_capacity(Const.RES_WOOD, -1)
	var bag := player.bag
	bag.clear()
	player.global_position = Vector2(2000, 0)
	var qm := _new_qm()
	var q := QuestData.new()
	q.id = &"t_a3_topla"
	q.title = "t"
	var base := ResourceManager.get_amount(Const.RES_WOOD)
	q.objectives.append(QuestObjective.make(QuestObjective.COLLECT, "wood", base + 8))
	qm.register(q)
	qm.start(&"t_a3_topla")
	var p: ResourcePickup = WOOD_SCENE.instantiate()
	p.amount = 4
	p.uses = 2
	add_child(p)
	p.interact(player)
	check(bag.get_amount(Const.RES_WOOD) == 8, "8 odun çantada")
	check(int(qm.progress(&"t_a3_topla").progress) == base and qm.is_active(&"t_a3_topla"), "çantadaki kaynak görevi ilerletmez")
	bag.deposit()
	check(qm.is_completed(&"t_a3_topla"), "depoya teslimde görev sayılır")
	p.queue_free()
	_free_qm(qm)

# --- Kayıt ---
func _test_save() -> void:
	var bag := player.bag
	bag.clear()
	bag.add(Const.RES_WOOD, 5)
	bag.add(Const.RES_FOOD, 2)
	var data := player.get_save_data()
	check(data.has("bag") and int(data.bag.get("wood", 0)) == 5 and int(data.bag.get("food", 0)) == 2, "çanta oyuncu kaydında")
	var json: Variant = JSON.parse_string(JSON.stringify(data))
	bag.clear()
	player.load_save_data(json)
	check(bag.get_amount(Const.RES_WOOD) == 5 and bag.get_amount(Const.RES_FOOD) == 2, "çanta kayıttan geri gelir")
	# 1.0.0 kaydı: "bag" yok → çanta boş, diğer alanlar yüklenir.
	player.load_save_data({"x": 2100.0, "y": 0.0, "health": 40.0})
	check(bag.is_empty(), "eski kayıtta çanta boş başlar")
	check(is_equal_approx(player.global_position.x, 2100.0) and is_equal_approx(player.health.health, 40.0), "eski kayıt açılır")
	player.load_save_data({"bag": {"wood": 3, "bilinmeyen": 4, "metal": -2}})
	check(bag.total() == 3, "geçersiz çanta kayıtları atılır")
	player.health.set_health(player.health.max_health)
	var pk: ResourcePickup = WOOD_SCENE.instantiate()
	add_child(pk)
	pk.taken = 1
	var pd := pk.get_save_data()
	pk.taken = 0
	pk.load_save_data(pd)
	check(pk.taken == 1, "pickup kısmi toplama kaydı")
	pk.load_save_data({"remaining": 2})
	check(pk.taken == 0 and pk.remaining == 2, "eski pickup kaydı")
	pk.queue_free()
	bag.clear()

# --- Dokunmatik göstergeler ---
func _test_gauges() -> void:
	var had_hint := Settings.is_hint_seen(PlayerGauges.BAG_HINT_ID)
	Settings.hints_seen[String(PlayerGauges.BAG_HINT_ID)] = true
	var tc: TouchControls = TOUCH_SCENE.instantiate()
	add_child(tc)
	var g := tc.get_node("PlayerGauges") as PlayerGauges
	check(g != null, "göstergeler dokunmatik kontrollerde")
	tc.layout()
	var joy := tc.get_node("Joystick") as Control
	check(g.position.x >= joy.position.x + joy.size.x and g.position.x + g.size.x <= tc.size.x * 0.5, "göstergeler joystick'in sağında")
	check(g.position.y + g.size.y <= tc.size.y, "göstergeler ekranda")
	EventBus.player_stamina_changed.emit(50.0, 100.0)
	check(is_equal_approx(g.stamina_ratio(), 0.5), "halka dayanıklılığı gösterir")
	EventBus.player_stamina_changed.emit(0.0, 100.0)
	check(g.exhausted, "tükenince halka uyarır")
	EventBus.player_stamina_changed.emit(30.0, 100.0)
	check(not g.exhausted, "dolunca uyarı kalkar")
	player.bag.clear()
	player.bag.add(Const.RES_WOOD, 12)
	check(g.bag_text() == "12/20", "çanta göstergesi dolu/kapasite")
	player.bag.add(Const.RES_WOOD, 20)
	check(g.is_bag_full() and g.notice_text() == "Çanta dolu", "dolu çanta bildirimi")
	player.bag.deposit()
	check(g.is_shown() and not g._bag_label.visible, "dayanıklılık eksikken halka durur, boş çantanın sayısı yazmaz")
	EventBus.player_stamina_changed.emit(100.0, 100.0)
	check(not g.is_shown() and not g._bag_label.visible, "çanta boş ve dayanıklılık tamken gösterge gizli")
	tc.queue_free()
	if not had_hint:
		Settings.hints_seen.erase(String(PlayerGauges.BAG_HINT_ID))
	player.bag.clear()

# --- Fener ---
func _test_lantern() -> void:
	var l := player.get_node("Lantern") as PlayerLantern
	check(l != null, "Lantern düğümü")
	l.refresh()
	check(is_zero_approx(l.max_energy), "fener yokken ışık yok")
	if Equipment.get_data(&"fener") == null:
		_add_test_equipment(&"fener", {})
	Equipment.grant(&"fener")
	check(l.max_energy > 0.0, "fener varken ışık")
	l.set_darkness(1.0)
	check(l.energy > 0.0, "gece fener parlar")
	l.set_darkness(0.0)
	check(is_zero_approx(l.energy), "gündüz fener sönük")
	Equipment.reset()
	l.refresh()
	check(is_zero_approx(l.max_energy), "fener gidince ışık kalkar")
