extends Node
## KARARLAR 115: telsiz ikmali (halka, sandık, basılı tutarak ödeme, çabuk ödeme, bekleyip gitme, kişi ve kamp
## dengesi, büyük ikmal ve gece desteği, kayıt) ve kilometre taşı bonusu (Karargâh seviyesi, dış halka, gerçek
## dokunuşla iki adımda seçim, etkiler, kayıt, eski kayıt).

const MAP := "res://scenes/world/test_map.tscn"
const FREE := Vector2(320, 220)

var failures := 0
var map: Node
var player: Player
var touch: TouchControls
var ctx: ContextButton
var supply: SupplyManager
var milestones: MilestoneManager
var um: UnitManager
var hq: Headquarters
var drop: SupplyDrop
var point: MilestonePoint
var _arrived: Array = []
var _left := 0
var _delivered: Array = []
var _reached: Array = []
var _chosen: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (ikmal): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _sec(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout
	await get_tree().process_frame

func _touch(pressed: bool, p := FREE) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = get_tree().root.get_final_transform() * p
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _tap(p: Vector2) -> void:
	_touch(true, p)
	await _physics(2)
	_touch(false, p)
	await _physics(2)

func _hold(sec: float, p := FREE) -> void:
	_touch(true, p)
	await _sec(sec)
	_touch(false, p)
	await _physics()

func _stock(n: int) -> void:
	for type in Const.ALL_RESOURCES:
		ResourceManager.spend({type: ResourceManager.get_amount(type)})
		ResourceManager.add(type, n)

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _stand_at(node: Node2D) -> void:
	player.global_position.x = node.global_position.x
	player.camera.reset_smoothing()
	await _physics(4)
	var box := map.get_node("UI/DialogueBox") as DialogueBox
	for i in 100:
		if not box.is_showing():
			break
		box.advance()
		await get_tree().process_frame
	await _physics()

func _reset_all() -> void:
	get_tree().paused = false
	JobBoard.reset()
	for m: Node in [ResourceManager, GameState, StoryState, Settlement, RegionManager, Equipment, DayNightManager]:
		m.call("reset")
	TechManager.clear()

func _new_map() -> void:
	_reset_all()
	map = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	touch = map.get_node("UI/TouchControls") as TouchControls
	ctx = touch.interact_button
	supply = SupplyManager.find(get_tree())
	milestones = MilestoneManager.find(get_tree())
	um = get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	# Sayaçlar yalnız testin verdiği adımlarla ilerler.
	supply.set_process(false)
	await _sec(0.6)
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		(u as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_site("Headquarters")._spawn_building(-1.0)
	map.refresh_reveals()
	await _physics()
	hq = _site("Headquarters").building as Headquarters
	drop = hq.get_node("SupplyDrop") as SupplyDrop
	point = hq.get_node("MilestonePoint") as MilestonePoint

func _free_map() -> void:
	get_tree().paused = false
	map.queue_free()
	await _physics()

func run() -> int:
	var saved := SaveManager.require_main_scene
	SaveManager.require_main_scene = true  # testte otomatik kayıt yazılmasın
	EventBus.supply_arrived.connect(func(big: bool) -> void: _arrived.append(big))
	EventBus.supply_left.connect(func() -> void: _left += 1)
	EventBus.supply_delivered.connect(func(r: Dictionary, p: bool, b: bool) -> void: _delivered.append([r, p, b]))
	EventBus.milestone_reached.connect(func(m: StringName) -> void: _reached.append(m))
	EventBus.milestone_bonus_chosen.connect(func(b: StringName) -> void: _chosen.append(b))
	await _new_map()
	await _test_supply()
	await _test_camp()
	await _test_big()
	_test_supply_save()
	_test_final_away()
	await _free_map()
	await _new_map()
	await _test_milestones()
	await _test_milestone_save()
	await _free_map()
	_reset_all()
	SaveManager.require_main_scene = saved
	return failures

# --- Telsiz ikmali ---
func _test_supply() -> void:
	var cfg := supply.config
	check(cfg.unlock_day > 3, "ikmal ilk üç günden sonra açılır (%d)" % cfg.unlock_day)
	supply.tick(1.0)
	check(not supply.is_unlocked() and not drop.is_ring_visible() and not drop.can_interact(player), "ilk gün halka da sandık da yok")
	DayNightManager.day = cfg.unlock_day
	supply.tick(0.0)
	check(supply.is_unlocked() and drop.is_ring_visible() and not supply.is_waiting(), "açılınca halka görünür, sandık henüz yok")
	check(is_equal_approx(supply.ring_ratio(), cfg.first_progress), "halka ilk payıyla başlar: %.2f" % supply.ring_ratio())
	# Gece dolmaz.
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	supply.tick(cfg.interval_sec)
	check(not supply.is_waiting() and is_equal_approx(supply.ring_ratio(), cfg.first_progress), "gece halka dolmaz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	supply.tick(cfg.interval_sec * (1.0 - cfg.first_progress) - 1.0)
	check(not supply.is_waiting() and _arrived.is_empty(), "dolmadan gelmez")
	supply.tick(1.5)
	check(supply.is_waiting() and _arrived == [false], "halka dolunca olağan ikmal gelir: %s" % str(_arrived))
	await _physics()
	check(drop.can_interact(player) and drop.pay_cost(player) == Interactable.typed_cost(cfg.cost), "sandık bedelle ödenir: %s" % str(drop.pay_cost(player)))
	check(drop.get_title().contains("kişi") and drop.get_title().contains("metal"), "başlık ne bırakacağını söyler: %s" % drop.get_title())
	# Yiyecek yetmezse ödenmez, eksik yazılır.
	_stock(0)
	ResourceManager.add(Const.RES_FOOD, 2)
	check(not supply.pay(0.0) and supply.is_waiting() and drop.get_prompt().contains("eksik"), "yetmeyen yiyecekle ödenmez: %s" % drop.get_prompt())
	# Gerçek dokunuş: basılı tutunca öder.
	_stock(0)
	ResourceManager.add(Const.RES_FOOD, 20)
	ResourceManager.add(Const.RES_METAL, 5)
	var pop := Settlement.population()
	await _stand_at(drop)
	check(player.current_target == drop, "lider sandığın yanında onu seçer (%s)" % str(player.current_target))
	check(ctx.slots.visible and ctx.get_prompt_text() == drop.get_title(), "üstünde ad ve bedel yuvaları: %s" % ctx.get_prompt_text())
	_touch(true)
	await _physics(2)
	_touch(false)
	await _sec(0.5)
	check(supply.is_waiting() and ResourceManager.get_amount(Const.RES_FOOD) == 20, "kısa dokunuş ödemez")
	await _hold(player.payment.duration(99) + 0.4)
	check(not supply.is_waiting() and supply.deliveries == 1, "basılı tutunca ödenir")
	check(ResourceManager.get_amount(Const.RES_FOOD) == 20 - int(cfg.cost[&"food"]), "yiyecek bir kez ödendi: %d" % ResourceManager.get_amount(Const.RES_FOOD))
	check(ResourceManager.get_amount(Const.RES_METAL) == 5 + int(cfg.reward[&"metal"]), "metal geldi: %d" % ResourceManager.get_amount(Const.RES_METAL))
	check(Settlement.population() == pop + 1, "bir kişi katıldı: %d → %d" % [pop, Settlement.population()])
	check(_delivered.size() == 1 and _delivered[0][1] == true and _delivered[0][2] == false, "teslim bildirildi: %s" % str(_delivered))
	check(not get_tree().paused, "ikmal oyunu durdurmaz")
	await _physics()
	check(not drop.can_interact(player) and player.current_target != drop, "ödenen sandık gider")
	# Çabuk ödeme sonrakini öne çeker.
	supply.tick(cfg.interval_sec * cfg.quick_interval_mult - 1.0)
	check(not supply.is_waiting(), "kısalan halka da süresinden önce dolmaz")
	supply.tick(1.5)
	check(supply.is_waiting(), "çabuk ödenince sonraki %.0f sn'de gelir" % (cfg.interval_sec * cfg.quick_interval_mult))
	# Aynı gün ikinci kişi gelmez; geç ödeme öne çekmez.
	supply.tick(cfg.quick_sec + 1.0)
	check(not supply.is_quick() and not supply.brings_person() and not drop.get_title().contains("kişi"), "günde bir kişi: %s" % drop.get_title())
	pop = Settlement.population()
	check(supply.pay(drop.global_position.x) and Settlement.population() == pop, "ikinci ikmal yalnız metal bırakır")
	supply.tick(cfg.interval_sec - 1.0)
	check(not supply.is_waiting(), "geç ödenince halka tam süresinde dolar")
	supply.tick(1.5)
	# Ödenmezse bekleyip gider.
	var food := ResourceManager.get_amount(Const.RES_FOOD)
	supply.tick(cfg.wait_sec - 1.0)
	check(supply.is_waiting() and _left == 0, "bekleme süresi dolmadan gitmez")
	supply.tick(1.5)
	check(not supply.is_waiting() and _left == 1 and ResourceManager.get_amount(Const.RES_FOOD) == food, "ödenmeyen ikmal gider, bir şey almaz")
	check(supply.ring_ratio() < 0.05, "giden ikmalden sonra halka baştan dolar")
	# Nüfus sınırında kişi gelmez.
	DayNightManager.day += 1
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_waiting() and supply.brings_person(), "ertesi gün yine kişi getirir")
	while Settlement.population() < Settlement.population_cap():
		um.spawn_unit(Const.ROLE_WORKER, Vector2(hq.global_position.x, 0.0)).process_mode = Node.PROCESS_MODE_DISABLED
	pop = Settlement.population()
	check(not supply.brings_person() and not drop.get_title().contains("kişi"), "nüfus doluyken kişi sözü verilmez: %s" % drop.get_title())
	check(supply.pay(drop.global_position.x) and Settlement.population() == pop and pop <= Settlement.population_cap(), "nüfus sınırı aşılmaz (%d/%d)" % [pop, Settlement.population_cap()])
	check(not supply.brought_person_on(DayNightManager.day), "kişi gelmeyen gün kampı etkilemez")
	await _test_full_store()

## KARARLAR 117: karar akşamı lider uzaktaysa final o gece başlamaz (sıradan dalga gelir); lider evdeyken başlar.
func _test_final_away() -> void:
	var wm := get_tree().get_first_node_in_group(WaveManager.GROUP) as WaveManager
	var hq_x := SettlementBounds.hq_x(get_tree())
	check(wm != null and SettlementBounds.headquarters(get_tree()) != null, "sınama kurulumu: dalga yöneticisi ve Karargâh var")
	StoryState.set_flag(&"final_gecesi")
	player.global_position.x = hq_x + DayTrip.CONFIG.trip_home_px + 400.0
	wm.start_wave(16, 30.0)
	check(not wm.is_final and not DayNightManager.night_hold and wm.plan.size() < wm.config.final_count, "lider uzaktayken final başlamaz (%d zombi)" % wm.plan.size())
	check(wm.final_due() and not StoryState.has_flag(&"final_gecesi_tamam"), "final lider dönene kadar bekler")
	check(um.loss_of(um.get_units(Const.ROLE_WORKER)[0]) != &"death" or not DayNightManager.is_night(), "sıradan gecede kayıp kademelidir")
	player.global_position.x = hq_x
	wm.start_wave(17, 30.0)
	check(wm.is_final and DayNightManager.night_hold and wm.plan.size() == wm.config.final_count, "lider evdeyken final başlar (%d zombi)" % wm.plan.size())
	wm.wave_active = false
	DayNightManager.night_hold = false
	StoryState.reset()

## KARARLAR 117: dolu metal deposu. Sığan kadarı yazılır ve verilir; hiçbir şey bırakmayacak sandık ödetmez, satır önermez.
## Bir şey bırakacak sandık Karargâh ile askının arasında geniş bir aralıkta seçilir.
func _test_full_store() -> void:
	var cfg := supply.config
	var cap := ResourceManager.get_capacity(Const.RES_METAL)
	var want := int(cfg.reward[&"metal"])
	check(cap > want and Settlement.population() >= Settlement.population_cap(), "sınama kurulumu: metal tavanı %d, nüfus dolu" % cap)
	supply.tick(cfg.interval_sec + 1.0)
	_stock(0)
	ResourceManager.add(Const.RES_FOOD, 20)
	ResourceManager.add(Const.RES_METAL, cap)
	await _physics()
	check(supply.is_waiting() and supply.is_useless() and supply.reward().is_empty(), "dolu depoda kişisiz ikmal bir şey bırakmaz")
	check(drop.get_title() == "İkmal: depo dolu, yer açılınca öde" and drop.get_prompt() == drop.get_title() and drop.pay_cost(player).is_empty(), "başlık depo dolu der, bedel istemez: %s" % drop.get_prompt())
	check(NightPrep._supply(get_tree(), false).is_empty(), "satır bir şey bırakmayacak ikmali önermez")
	check(not supply.pay(0.0) and supply.is_waiting() and ResourceManager.get_amount(Const.RES_FOOD) == 20, "ödeme alınmaz, yiyecek durur")
	# Seçim: bir şey bırakmayacak sandık öncelik almaz; bırakacak olan iki yanındaki istemlerin önüne geçer.
	var stand := hq.get_node("RoleStand") as RoleStand
	var site := _site("Headquarters")
	var gap := (stand.global_position.x - drop.global_position.x) * 0.8
	player.global_position.x = drop.global_position.x + gap
	var both := stand.can_interact(player)
	if both:
		check(player.pick_target([site, drop, stand]) == stand, "boş sandık askının önüne geçmez")
	# Biraz yer açılınca sığan kadarını yazar ve verir.
	ResourceManager.spend({Const.RES_METAL: 3})
	check(not supply.is_useless() and supply.reward() == {Const.RES_METAL: 3} and drop.get_title() == "İkmal: 3 metal", "sığan miktar yazılır: %s" % drop.get_title())
	check(drop.pay_cost(player) == Interactable.typed_cost(cfg.cost) and NightPrep._supply(get_tree(), false) == [drop], "bir şey bırakacak ikmal ödenir ve önerilir")
	check(player.pick_target([site, drop, stand]) == drop, "sandık askıya yakın dururken de seçilir (askı etkin: %s)" % both)
	player.global_position.x = drop.global_position.x - (drop.global_position.x - site.global_position.x) * 0.8
	check(player.pick_target([site, drop, stand]) == drop, "sandık Karargâh'a yakın dururken de seçilir (Karargâh etkin: %s)" % site.can_interact(player))
	_delivered.clear()
	check(supply.pay(0.0) and ResourceManager.get_amount(Const.RES_METAL) == cap and ResourceManager.get_amount(Const.RES_FOOD) == 20 - int(cfg.cost[&"food"]), "ödenince 3 metal gelir")
	check(_delivered.size() == 1 and _delivered[0][0] == {Const.RES_METAL: 3}, "bildirim gerçek miktarı taşır: %s" % str(_delivered))
	# Kişi gelecekse dolu depoda da ödenir.
	(um.get_units(Const.ROLE_WORKER)[0] as Node).free()
	DayNightManager.day += 1
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_waiting() and supply.brings_person() and not supply.is_useless() and drop.get_title() == "İkmal: bir kişi", "dolu depoda kişi getiren ikmal: %s" % drop.get_title())
	check(supply.pay(drop.global_position.x), "kişi için ödenir")
	_stock(0)

## Dün ikmalle kişi geldiyse kampa bu sabah yeni kimse gelmez; gelmediyse kamp eskisi gibi dolar.
func _test_camp() -> void:
	var camp := get_tree().get_first_node_in_group(SurvivorCamp.GROUP) as SurvivorCamp
	check(camp != null, "haritada kamp var")
	for s in camp.waiting():
		s.set_rescued(true)
	EventBus.survivor_rescued.emit(null)
	await _physics()
	camp.spawn_chance = 1.0
	check(camp.waiting_count() == 0, "kamp boşaltıldı")
	# Nüfusta yer aç, ikmalle kişi getir.
	var units := um.get_units(Const.ROLE_WORKER)
	(units[0] as Node).free()
	(units[1] as Node).free()
	DayNightManager.day += 1
	ResourceManager.add(Const.RES_FOOD, 20)
	supply.tick(supply.config.interval_sec + 1.0)
	check(supply.is_waiting() and supply.brings_person(), "yer açılınca ikmal yine kişi getirir (%d/%d, bekliyor %s)" % [Settlement.population(), Settlement.population_cap(), supply.is_waiting()])
	check(supply.pay(drop.global_position.x), "ikmalle kişi geldi (yiyecek %d)" % ResourceManager.get_amount(Const.RES_FOOD))
	var day := DayNightManager.day
	check(supply.brought_person_on(day), "kişinin geldiği gün kayıtlı")
	camp._on_day_started(day + 1)
	check(camp.waiting_count() == 0, "ikmalle kişi gelen günün sabahında kampa kimse gelmez (%d)" % camp.waiting_count())
	camp._on_day_started(day + 2)
	check(camp.waiting_count() >= 1 and camp.waiting_count() <= camp.max_waiting, "öteki sabah kamp yine dolar, sınırını aşmaz (%d)" % camp.waiting_count())

## Büyük ikmal: 10. günden sonra, stok yetiyorsa; o gece asker hasarı artar, sabah biter.
func _test_big() -> void:
	var cfg := supply.config
	var big := Interactable.typed_cost(cfg.big_cost)
	# Depo kurulmamış test haritasında tavan bedelin iki katına yetmez: bolluk şartı (KARARLAR 116, `test_birlesim4`) burada kapalı.
	var stock_mult := cfg.big_stock_mult
	cfg.big_stock_mult = 1.0
	DayNightManager.day = cfg.big_from_day
	_stock(5)
	if supply.is_waiting():
		supply.tick(cfg.wait_sec + 1.0)
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_waiting() and not supply.is_big(), "stok yetmiyorsa 10. günde de olağan ikmal gelir")
	supply.tick(cfg.wait_sec + 1.0)
	_stock(200)
	_arrived.clear()
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_big() and _arrived == [true] and supply.cost() == big, "stok yetince büyük ikmal gelir: %s" % str(supply.cost()))
	check(big.has(Const.RES_WOOD) and big.has(Const.RES_METAL) and big.has(Const.RES_FOOD), "büyük ikmal üç kaynağı da ister")
	check(not supply.brings_person() and supply.reward().is_empty(), "büyük ikmal kaynak ve kişi bırakmaz")
	check(supply.support_percent() > 0 and drop.get_title().contains("+%%%d" % supply.support_percent()), "başlık desteğin boyunu söyler: %s" % drop.get_title())
	var base := TechManager.modifier(&"soldier_damage")
	var pop := Settlement.population()
	var had := ResourceManager.get_all()
	check(supply.pay(drop.global_position.x) and supply.has_support(), "büyük ikmal ödenince gece desteği başlar")
	for type: StringName in big:
		check(ResourceManager.get_amount(type) == int(had[type]) - int(big[type]), "büyük bedel ödendi: %s" % type)
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), base * float(cfg.support_effects[&"soldier_damage"])), "asker hasarı çarpanı: %.2f" % TechManager.modifier(&"soldier_damage"))
	check(Settlement.population() == pop, "büyük ikmal kişi getirmez")
	# Aynı gün ikinci büyük ikmal gelmez (destek üst üste binmez).
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_waiting() and not supply.is_big(), "destek alınmışken gelen ikmal olağandır")
	# Gece sürer, sabah biter.
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(supply.has_support(), "destek gece boyunca sürer")
	drop._refresh()
	check(drop.is_support_shown(), "destek sürerken halkanın çevresinde işaret durur")
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.day += 1
	EventBus.day_started.emit(DayNightManager.day)
	check(not supply.has_support() and is_equal_approx(TechManager.modifier(&"soldier_damage"), base), "destek sabah biter")
	drop._refresh()
	check(not drop.is_support_shown(), "destek bitince işaret söner")
	cfg.big_stock_mult = stock_mult

func _test_supply_save() -> void:
	var cfg := supply.config
	if supply.is_waiting():
		supply.tick(cfg.wait_sec + 1.0)
	supply.tick(cfg.interval_sec * 0.5)
	check(supply.ring_ratio() > 0.4, "halka yarıda: %.2f" % supply.ring_ratio())
	var data: Dictionary = JSON.parse_string(JSON.stringify(supply.get_save_data()))
	check(SaveManager.collect().has("supply") and SaveManager.collect().has("milestones"), "ikmal ve bonuslar kayda girer")
	var other := SupplyManager.new()
	add_child(other)
	other.load_save_data(data)
	check(other.state == supply.state and is_equal_approx(other.ring_ratio(), supply.ring_ratio()) and other.deliveries == supply.deliveries,
			"kayıt halkayı ve sayacı korur: %.2f / %.2f" % [other.ring_ratio(), supply.ring_ratio()])
	# Eski kayıt: alan yok. Halka o günün başındaki gibi açılır.
	other.load_save_data({})
	check(not other.is_unlocked(), "eski kayıtta kilitli başlar")
	other.tick(0.0)
	check(other.is_unlocked() and not other.is_waiting(), "gün ve Karargâh uygunsa hemen açılır")
	other.free()

# --- Kilometre taşı bonusu ---
func _test_milestones() -> void:
	var set := milestones.data
	check(set.bonuses.size() >= set.offer_count + 2 and set.offer_count == 3, "üç öneri ve yedek bonuslar var (%d)" % set.bonuses.size())
	# Bonuslar savunma çarpanı taşımaz (KARARLAR 115: %5 duvar canı bile finali belirgin kolaylaştırdı).
	for b in set.bonuses:
		for k: StringName in [&"wall_health", &"building_health", &"soldier_damage", &"soldier_fire_rate", &"soldier_range", &"tower_range", &"wall_thorns"]:
			check(not b.effects.has(k), "%s savunma çarpanı taşımaz (%s)" % [b.id, k])
	milestones.scan()
	await _physics()
	check(not milestones.has_pending() and not point.visible and not point.can_interact(player), "seviye 1 Karargâh'ta seçim yok, pano gizli")
	hq.set_level(2)
	milestones.scan()
	await _physics()
	check(DayNightManager.day < set.from_day and set.from_day > 3 and not milestones.has_pending() and not point.visible, "ilk üç gün seçim hakkı doğmaz, pano görünmez")
	DayNightManager.day = set.from_day
	milestones.scan()
	await _physics()
	check(_reached == [&"hq2"] and milestones.pending_count() == 1, "Karargâh 2. seviyede bir seçim hakkı: %s" % str(_reached))
	milestones.scan()
	check(milestones.pending_count() == 1, "aynı taş iki kez sayılmaz")
	var offer := milestones.offer()
	check(offer.size() == 3 and offer[0].id == set.bonuses[0].id, "ilk üç bonus önerilir")
	check(point.visible and point.can_interact(player), "pano belirir")
	# Seçim hiçbir şeyi kilitlemez: Karargâh yine yükseltilebilir, başka nokta kurulabilir.
	_stock(200)
	check(_site("Headquarters").can_interact(player) and not get_tree().paused, "seçim beklerken oyun ve Karargâh açık")
	# Gerçek dokunuş: ilk dokunuş seçer, ikincisi onaylar.
	await _stand_at(point)
	check(player.current_target == point, "lider panonun yanında onu seçer (%s)" % str(player.current_target))
	var balloon := ctx.bonus
	check(balloon.visible and not ctx.slots.visible and not ctx.balloon.visible, "panoda bonus kartları açılır")
	check(balloon.shown_ids().size() == 3, "üç kart: %s" % str(balloon.shown_ids()))
	var area := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for i in 3:
		var r := balloon.card_rect(i)
		check(area.encloses(r) and r.size.x >= 48.0 and r.size.y >= 40.0, "kart ekranda ve dokunulur boyda: %s" % str(r))
		for c: Control in [touch.joystick, touch.menu_button, touch.order_button, touch.gauges]:
			check(not c.is_visible_in_tree() or not r.intersects(c.get_global_rect()), "kart %s üstüne binmez" % c.name)
	var base := TechManager.modifier(&"production_speed")
	await _tap(balloon.card_rect(1).get_center())
	check(balloon.selected() == offer[1].id and milestones.taken().is_empty(), "ilk dokunuş yalnız seçer")
	await _tap(balloon.card_rect(0).get_center())
	check(balloon.selected() == offer[0].id and milestones.taken().is_empty(), "başka karta dokunmak seçimi değiştirir")
	await _tap(FREE)
	check(milestones.taken().is_empty() and milestones.has_pending(), "boş yere dokunmak bonus almaz")
	await _tap(balloon.card_rect(0).get_center())
	await _tap(balloon.card_rect(0).get_center())
	check(milestones.taken() == [offer[0].id] and _chosen == [offer[0].id], "aynı karta ikinci dokunuş bonusu alır: %s" % str(milestones.taken()))
	check(offer[0].id == &"hizli_toplama" and is_equal_approx(TechManager.modifier(&"production_speed"), base * 1.1), "etki TechManager'dan okunur: %.2f" % TechManager.modifier(&"production_speed"))
	await _physics()
	check(not milestones.has_pending() and not point.visible and not balloon.visible, "seçimden sonra pano ve balon kapanır")
	check(not get_tree().paused, "seçim oyunu durdurmaz")
	await _test_night_fight()
	# Araştırmalar yeniden kurulunca (yükleme) bonus silinmez.
	TechManager.clear()
	check(is_equal_approx(TechManager.modifier(&"production_speed"), base * 1.1), "TechManager.clear bonusu silmez")
	# 3. seviye: kalan bonuslardan yeni öneri.
	hq.set_level(3)
	milestones.scan()
	offer = milestones.offer()
	check(milestones.pending_count() == 1 and offer.size() == 3 and not offer.any(func(b: MilestoneBonus) -> bool: return b.id == &"hizli_toplama"),
			"3. seviyede alınmamış üç bonus önerilir")
	# Ucuz silah: silah askısının bedeli düşer.
	var rack := hq.get_node("WeaponStand") as RoleStand
	var before := Interactable.typed_cost(rack.cost)
	check(milestones.choose(&"ucuz_silah"), "önerideki bonus seçilir")
	var now := rack.current_cost()
	check(int(now["ammo"]) < int(before[&"ammo"]) and int(now["metal"]) < int(before[&"metal"]) and int(now["metal"]) >= 1,
			"silah bedeli düştü: %s → %s" % [str(before), str(now)])
	check(not milestones.choose(&"ucuz_silah") and not milestones.choose(&"usta_isi"), "hak yokken ve alınmış bonus seçilemez")
	# Dış halka: iki yanda en uzak duvar.
	check(not MilestoneManager.is_outer_ring_built(get_tree()), "dış duvarlar yokken halka tamam değil")
	_site("WallLeft")._spawn_building(-1.0)
	milestones.scan()
	check(not _reached.has(&"outer"), "tek dış duvar yetmez")
	_site("WallRight")._spawn_building(-1.0)
	milestones.scan()
	check(_reached.has(&"outer") and milestones.pending_milestone() == &"outer", "dış halka tamamlanınca seçim hakkı: %s" % str(_reached))
	var eco := map.get_node("Systems/EconomyManager") as EconomyManager
	eco.apply_capacity()
	var cap := ResourceManager.get_capacity(Const.RES_WOOD)
	check(milestones.offer().any(func(b: MilestoneBonus) -> bool: return b.id == &"genis_ambar") and milestones.choose(&"genis_ambar"), "üçüncü öneride geniş ambar var")
	eco.apply_capacity()
	check(ResourceManager.get_capacity(Const.RES_WOOD) == roundi(cap * 1.15), "geniş ambar depoyu büyütür: %d → %d" % [cap, ResourceManager.get_capacity(Const.RES_WOOD)])
	check(milestones.taken().size() == 3 and not milestones.has_pending(), "üç taş, üç bonus")

## Gece yakında zombi varken pano ve sandık seçilmez; zombi gidince yine seçilir.
func _test_night_fight() -> void:
	hq.set_level(3)
	milestones.scan()
	DayNightManager.day = supply.config.unlock_day
	supply.tick(0.0)
	supply.tick(supply.config.interval_sec)
	await _stand_at(point)
	check(point.can_interact(player) and drop.can_interact(player), "gündüz pano ve sandık açık")
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	var z := (load("res://scenes/enemies/zombie.tscn") as PackedScene).instantiate() as Node2D
	z.process_mode = Node.PROCESS_MODE_DISABLED
	map.get_node("Enemies").add_child(z)
	z.global_position = Vector2(player.global_position.x + 60.0, 0.0)
	await _physics(4)
	check(player.is_in_night_fight() and not point.can_interact(player) and not drop.can_interact(player), "gece dövüşünde pano ve sandık seçilmez")
	check(not ctx.bonus.visible, "gece dövüşünde bonus kartları kapanır")
	z.free()
	DayNightManager.phase = DayNightManager.Phase.DAY
	await _physics(4)
	check(point.can_interact(player) and milestones.has_pending(), "dövüş bitince seçim yerinde durur")
	supply.tick(supply.config.wait_sec + 1.0)

func _test_milestone_save() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(milestones.get_save_data()))
	var keep := TechManager.modifier(&"storage_capacity")
	milestones.load_save_data({})
	check(milestones.taken().is_empty() and is_equal_approx(TechManager.modifier(&"storage_capacity"), keep / 1.15), "boş kayıt bonusları siler")
	# Bu sistemden önceki kayıt: ulaşılmış taşların hakkı doğar.
	milestones.scan()
	check(milestones.pending_count() == 3 and milestones.offer().size() == 3, "eski kayıtta ulaşılmış üç taşın hakkı doğar: %d" % milestones.pending_count())
	await _physics()
	check(point.visible, "eski kayıtta pano belirir")
	milestones.load_save_data(data)
	check(milestones.taken().size() == 3 and not milestones.has_pending() and is_equal_approx(TechManager.modifier(&"storage_capacity"), keep), "kayıt seçilenleri ve etkilerini geri kurar")
	milestones.scan()
	check(not milestones.has_pending(), "yüklenen kayıtta taşlar yeniden sayılmaz")
	# Bekleyen seçim de kayda girer.
	milestones.load_save_data({"reached": ["hq2"], "pending": ["hq2"], "taken": [], "offer": ["usta_isi", "genis_ambar", "sahra_bakimi"]})
	check(milestones.has_pending() and milestones.offer()[0].id == &"usta_isi", "bekleyen seçim ve önerisi kayıttan gelir")
	# Verisi silinmiş bonus atlanır, hata vermez.
	milestones.load_save_data({"reached": ["hq2"], "pending": ["hq2"], "taken": ["yok_boyle"], "offer": ["yok_boyle"]})
	check(milestones.taken().is_empty() and milestones.offer().size() == 3, "bilinmeyen bonus atlanır, öneri yeniden kurulur")
