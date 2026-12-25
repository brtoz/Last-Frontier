extends Node
## KARARLAR 116: Aşama 4 dallarının birleşimi. Görev satırında ikmal ve bonusun sırası, ikmalle gelen kişi ile kamp
## sırasının (kaçanlar, keşifte bulunanlar) bir arada sınırı aşmaması, ikmalin kazanç işaretleri ve gece desteğinin
## öteki asker hasarı çarpanlarıyla (atölye, Kışla) çarpılması; bonusların savunmaya dokunmaması.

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
		printerr("BAŞARISIZ (birleşim4): ", msg)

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
	await _new_map()
	await _test_line_order()
	await _test_markers_and_camp()
	_test_damage_stack()
	await _test_quest_research()
	await _free_map()
	_reset_all()
	SaveManager.require_main_scene = saved
	return failures

func _step() -> StringName:
	var s := NightPrep.step(get_tree())
	return &"" if s.is_empty() else StringName(s[0])

func _markers() -> Array:
	return get_tree().get_nodes_in_group(GainMarker.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())

## Görev satırı (NightPrep.step): olağan ikmal yıkılandan sonra, onarımdan önce; bonus onarımdan sonra; büyük ikmal en sonda.
func _test_line_order() -> void:
	var cfg := supply.config
	for key: StringName in [&"supply", &"big_supply", &"bonus"]:
		check(NightPrep.STEP_TEXTS.has(key), "adımın metni var: %s" % key)
	DayNightManager.day = cfg.unlock_day
	supply.tick(0.0)
	_stock(0)
	await _physics()
	check(_step() == &"", "kaynak yokken ve ikmal beklemezken iş yok: %s" % _step())
	supply.tick(cfg.interval_sec)
	await _physics()
	check(supply.is_waiting() and _step() == &"", "ödenemeyen ikmal satıra çıkmaz: %s" % _step())
	ResourceManager.add(Const.RES_FOOD, int(cfg.cost[&"food"]))
	var s := NightPrep.step(get_tree())
	check(s.size() == 2 and s[0] == &"supply" and (s[1] as Array) == [drop], "ödenebilen ikmal satıra çıkar, ok sandığı gösterir: %s" % str(s))
	check(NightPrep.step_text(get_tree()) == NightPrep.TEXT_SUPPLY, "satırın metni: %s" % NightPrep.step_text(get_tree()))
	# Görevin ayırdığı yiyecek ikmale harcatılmaz.
	var kept := NightPrep.step(get_tree(), {Const.RES_FOOD: 1})
	check(kept.is_empty() or kept[0] != &"supply", "ayrılan yiyecek ikmale gitmez: %s" % str(kept))
	# Yıkılan (kurulabilen duvar) ikmalden önce gelir.
	_stock(200)
	check(_step() == &"walls", "kurulmamış duvar ikmalden önce: %s" % _step())
	# Bonus: bedelsiz, ikmalden sonra söylenir.
	_stock(0)
	ResourceManager.add(Const.RES_FOOD, int(cfg.cost[&"food"]))
	hq.set_level(2)
	DayNightManager.day = maxi(cfg.unlock_day, milestones.data.from_day)
	milestones.scan()
	await _physics()
	check(milestones.has_pending() and _step() == &"supply", "ikmal beklerken bonus sırasını bekler: %s" % _step())
	check(supply.pay(drop.global_position.x), "ikmal ödendi")
	await _physics()
	s = NightPrep.step(get_tree())
	check(s.size() == 2 and s[0] == &"bonus" and (s[1] as Array) == [point], "sonra bonus söylenir, ok panoyu gösterir: %s" % str(s))
	check(milestones.choose(milestones.offer()[0].id), "bonus seçildi")
	await _physics()
	check(_step() != &"bonus", "seçilen bonus satırdan düşer: %s" % _step())
	# Büyük ikmal: yalnız başka ödenebilir iş kalmadığında.
	DayNightManager.day = cfg.big_from_day
	# Stok bedele yetse de bolca değilse (Depo'suz tavan: bedelin iki katından az) olağan ikmal gelir.
	var stock_mult := cfg.big_stock_mult
	check(stock_mult >= 2.0, "büyük ikmal için bedelin en az iki katı stok aranır (%.1f)" % stock_mult)
	_stock(200)
	check(ResourceManager.can_afford(Interactable.typed_cost(cfg.big_cost)) and not ResourceManager.can_afford(supply._big_stock()), "Depo'suz tavan bedele yeter, iki katına yetmez")
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_waiting() and not supply.is_big(), "bolluk yokken gelen ikmal olağandır")
	supply.tick(cfg.wait_sec + 1.0)
	cfg.big_stock_mult = 1.0
	_stock(200)
	supply.tick(cfg.interval_sec + 1.0)
	await _physics()
	check(supply.is_big(), "stok dolu, 10. gün: büyük ikmal bekliyor")
	check(_step() != &"big_supply" and _step() != &"", "duvar işi varken büyük ikmal söylenmez: %s" % _step())
	var big: Array = NightPrep._supply(get_tree(), true)
	check(big == [drop] and NightPrep._supply(get_tree(), false).is_empty(), "büyük ikmal ayrı adımdır")
	supply.tick(cfg.wait_sec + 1.0)
	cfg.big_stock_mult = stock_mult
	_stock(0)
	ResourceManager.add(Const.RES_FOOD, 20)
	supply.tick(cfg.interval_sec + 1.0)
	await _physics()
	check(_step() == &"supply", "yeni ikmal yine satırda: %s" % _step())

## İkmalin kazancı keşif sandığıyla aynı işaretle görünür; ikmalle gelen kişi, kaçanlar ve keşifte bulunanlar bir arada
## kamp sınırını aşmaz.
func _test_markers_and_camp() -> void:
	var cfg := supply.config
	for u in um.get_units(Const.ROLE_WORKER).slice(0, 2):
		(u as Node).free()
	DayNightManager.day += 1
	if not supply.is_waiting():
		supply.tick(cfg.interval_sec + 1.0)
	await _physics()
	check(supply.is_waiting() and not supply.is_big() and supply.brings_person(), "olağan ikmal kişi getirecek")
	for m: Node in _markers():
		m.free()
	var pop := Settlement.population()
	check(supply.pay(drop.global_position.x) and Settlement.population() == pop + 1, "ikmalle kişi geldi")
	await _physics()
	var texts: Array = _markers().map(func(m: GainMarker) -> Array: return Array(m.texts()))
	check(texts.has(["+%d" % int(cfg.reward[&"metal"])]) and texts.has(["+1"]), "metal ve kişi işaretle görünür: %s" % str(texts))
	# Kamp: dün ikmalle kişi geldi. Sıradaki kaçan ve bulunan yine oturur, yabancı gelmez, sınır aşılmaz.
	var camp := SurvivorCamp.refuge_for(get_tree(), hq.global_position.x)
	check(camp != null, "yerleşimin kampı var")
	for sv in camp.waiting():
		sv.set_rescued(true)
	EventBus.survivor_rescued.emit(null)
	await _physics()
	camp.spawn_chance = 1.0
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	camp.take_in(Const.ROLE_ENGINEER)
	for i in camp.max_waiting + 1:
		camp.take_found(Const.ROLE_WORKER)
	DayNightManager.phase = DayNightManager.Phase.DAY
	var day := DayNightManager.day
	check(supply.brought_person_on(day), "ikmal günü kayıtlı")
	camp._on_day_started(day + 1)
	check(camp.waiting_count() == camp.max_waiting, "sıradakiler oturur, sınır aşılmaz (%d/%d)" % [camp.waiting_count(), camp.max_waiting])
	check(camp.waiting().any(func(sv: Survivor) -> bool: return sv.role == Const.ROLE_ENGINEER), "kaçan mühendis önce oturur")
	check(camp.refugee_count() + camp.found_count() == 2, "kalanlar sırada bekler: %d" % (camp.refugee_count() + camp.found_count()))
	for sv in camp.waiting():
		sv.set_rescued(true)
	EventBus.survivor_rescued.emit(null)
	await _physics()
	camp._on_day_started(day + 2)
	check(camp.waiting_count() == camp.max_waiting and camp.found_count() == 0, "ertesi sabah sıra boşalır (%d, sırada %d)" % [camp.waiting_count(), camp.found_count()])

class FakeWorkshop extends RefCounted:
	func source_modifier(key: StringName) -> float:
		return 1.2 if key == &"soldier_damage" else 1.0

## Gece desteği öteki asker hasarı kaynaklarıyla çarpılır (toplanmaz); bonuslar asker hasarına dokunmaz, silah bedelini düşürür.
func _test_damage_stack() -> void:
	var cfg := supply.config
	var base := TechManager.modifier(&"soldier_damage")
	var shop := FakeWorkshop.new()
	TechManager.register_source(shop)
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), base * 1.2), "atölye çarpanı okunur")
	DayNightManager.day = cfg.big_from_day + 1
	var stock_mult := cfg.big_stock_mult
	cfg.big_stock_mult = 1.0
	_stock(300)
	if supply.is_waiting():
		supply.tick(cfg.wait_sec + 1.0)
	supply.tick(cfg.interval_sec + 1.0)
	check(supply.is_big() and supply.pay(drop.global_position.x) and supply.has_support(), "büyük ikmal alındı")
	cfg.big_stock_mult = stock_mult
	var sup := float(cfg.support_effects[&"soldier_damage"])
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), base * 1.2 * sup), "destek atölyeyle çarpılır: %.3f" % TechManager.modifier(&"soldier_damage"))
	check(sup <= 1.051, "gece desteği %%5'i aşmaz (ölçüm: KARARLAR 115): %.2f" % sup)
	var stand: RoleStand = null
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if n is RoleStand and (n as RoleStand).to_role == Const.ROLE_SOLDIER:
			stand = n
	check(stand != null, "silah askısı var")
	var before := stand.current_cost()
	var dmg := TechManager.modifier(&"soldier_damage")
	for b in milestones.data.bonuses:
		milestones._taken.append(b.id)
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), dmg), "bütün bonuslar alınsa da asker hasarı değişmez")
	check(is_equal_approx(TechManager.modifier(&"wall_health"), 1.0) and is_equal_approx(TechManager.modifier(&"tower_range"), 1.0), "bonuslar duvara ve kuleye dokunmaz")
	var after := stand.current_cost()
	for type: Variant in before:
		check(int(after[type]) <= int(before[type]) and int(after[type]) >= 1, "silah bedeli düşer, sıfırlanmaz: %s %d → %d" % [type, before[type], after[type]])
	milestones._taken.clear()
	TechManager._sources.erase(shop)

## Görevin istediği araştırma (ya da açık ön şartı) masadaki üç karttan biri olur; ilk kart (varsayılan ödeme) değişmez.
func _test_quest_research() -> void:
	var rm := ResearchManager.find(get_tree())
	var qm := QuestManager.find(get_tree())
	_site("ResearchDesk")._spawn_building(-1.0)
	await _physics()
	check(rm.has_desk(), "masa kuruldu")
	var before := rm.choices()
	check(before.size() == 3 and rm.quest_wanted() == null, "görev istemezken öneri eski sırada (%d)" % before.size())
	check(not before.any(func(r: ResearchData) -> bool: return r.id == &"ilk_yardim" or r.id == &"ilac_uretimi"), "sağlık araştırması ilk üçte değil")
	StoryState.set_flag(&"leyla_katildi")
	for q: StringName in [&"bolum1_ilk_siginak", &"bolum2_hayatta_kalanlar", &"bolum3_buyuk_saldiri", &"bolum4_kasabanin_sirlari", &"bolum5_askeri_bolge", &"bolum6_ipuclari"]:
		if not qm.completed_quests().has(q):
			qm._completed.append(q)
	qm.start(&"yan_leyla_ilac")
	await _physics()
	check(qm.is_active(&"yan_leyla_ilac"), "Leyla'nın görevi etkin")
	var want := rm.quest_wanted()
	check(want != null and want.id == &"ilk_yardim", "istenen araştırmanın açık ön şartı: %s" % (want.id if want != null else &""))
	var now := rm.choices()
	check(now.size() == 3 and now[0] == before[0] and now[1] == before[1] and now[2] == want, "ön şart son kartta, ilk iki kart aynı")
	check(rm.desk_choice() == before[0] or rm.desk_choice() == rm.choices()[0], "varsayılan ödeme değişmez")
	rm._completed.append(&"ilk_yardim")
	want = rm.quest_wanted()
	check(want != null and want.id == &"ilac_uretimi" and rm.choices()[2] == want, "ön şart bitince görevin araştırması kartta: %s" % (want.id if want != null else &""))
