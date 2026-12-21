extends Node
## B. Ekonomi ve İnşa testleri: maliyet ödeme, yetersiz kaynak, iş bitince bina, yıkım, kayıt, toplama.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const WALL_DATA := preload("res://data/buildings/wall.tres")
const TOWER_DATA := preload("res://data/buildings/watchtower.tres")
const WOOD_SCENE := preload("res://scenes/world/pickups/wood_pickup.tscn")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _make_site(data: BuildingData, site_name: String) -> BuildSite:
	var site: BuildSite = SITE_SCENE.instantiate()
	site.name = site_name
	site.building_data = data
	site.position = Vector2(100, 0)
	add_child(site)
	return site

func _empty_wallet() -> void:
	ResourceManager.reset()
	for type in Const.ALL_RESOURCES:
		ResourceManager.spend({type: ResourceManager.get_amount(type)})

func run() -> int:
	JobBoard.reset()
	var events := {"started": 0, "completed": 0, "destroyed": 0}
	var on_started := func(_s: Node) -> void: events.started += 1
	var on_completed := func(_b: Node) -> void: events.completed += 1
	var on_destroyed := func(_b: Node) -> void: events.destroyed += 1
	EventBus.construction_started.connect(on_started)
	EventBus.building_completed.connect(on_completed)
	EventBus.building_destroyed.connect(on_destroyed)

	# Veri
	check(WALL_DATA.scene != null and TOWER_DATA.scene != null, "bina sahneleri bağlı")
	check(int(WALL_DATA.cost.get(Const.RES_WOOD, 0)) > 0, "duvar maliyeti odun")

	# Yetersiz kaynak
	_empty_wallet()
	var site := _make_site(WALL_DATA, "TestWall")
	check(site.is_in_group(Const.GROUP_BUILD_SITES), "build_sites grubu")
	check(site.can_interact(null), "yetersiz kaynakta can_interact yine true")
	check(site.get_prompt().contains("eksik"), "prompt eksik kaynağı söyler: " + site.get_prompt())
	var denied: Array[String] = []
	var on_denied := func(_t: Node, reason: String) -> void: denied.append(reason)
	EventBus.interaction_denied.connect(on_denied)
	site.interact(null)
	check(denied == [site.get_prompt()], "yetersiz kaynakta ret nedeniyle bildirilir: %s" % str(denied))
	check(site.state == BuildSite.State.EMPTY, "yetersiz kaynakta inşaat başlamaz")
	check(JobBoard.open_jobs().is_empty(), "yetersiz kaynakta iş ilan edilmez")
	check(events.started == 0, "yetersiz kaynakta construction_started yok")

	# Maliyet ödeme
	ResourceManager.add(Const.RES_WOOD, 10)
	var wood_before := ResourceManager.get_amount(Const.RES_WOOD)
	check(site.get_prompt().begins_with("İnşa et"), "yeterli kaynakta prompt: " + site.get_prompt())
	site.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood_before - int(WALL_DATA.cost[Const.RES_WOOD]), "maliyet ödendi")
	check(site.state == BuildSite.State.BUILDING, "inşaat başladı")
	check(denied.size() == 1, "yeterli kaynakta ret yok")
	EventBus.interaction_denied.disconnect(on_denied)
	check(events.started == 1, "construction_started yayıldı")
	check(JobBoard.open_jobs().size() == 1 and JobBoard.open_jobs()[0].type == Job.Type.BUILD, "BUILD işi ilan edildi")
	check(not site.can_interact(null), "inşaat sürerken tekrar etkileşilmez")
	site.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood_before - int(WALL_DATA.cost[Const.RES_WOOD]), "ikinci etkileşim ödeme almaz")

	# İlerleme kaydı
	var job: Job = site.job
	job.add_work(WALL_DATA.work_required * 0.5)
	var saved_building := site.get_save_data()
	check(saved_building.state == BuildSite.State.BUILDING and is_equal_approx(float(saved_building.work_done), WALL_DATA.work_required * 0.5), "inşaat ilerlemesi kaydedilir")

	# İş bitince bina
	job.add_work(WALL_DATA.work_required)
	check(site.state == BuildSite.State.BUILT, "iş bitince nokta tamam")
	check(events.completed == 1, "building_completed yayıldı")
	var b: Building = site.building
	check(b != null and b.is_in_group(Const.GROUP_BUILDINGS), "bina oluştu, buildings grubunda")
	check(b != null and is_equal_approx(b.health.max_health, WALL_DATA.max_health) and is_equal_approx(b.health.health, WALL_DATA.max_health), "bina canı veriden")
	check(b != null and b.collision_layer == Const.layer_bit(Const.LAYER_BUILDINGS), "duvar 5. katmanda")
	check(b != null and b.global_position == site.global_position, "bina noktanın yerinde")
	check(JobBoard.open_jobs().is_empty(), "biten iş panodan düştü")

	# Tamamlanmış bina kaydı
	b.health.take_damage(50.0)
	var saved_built := site.get_save_data()
	check(saved_built.state == BuildSite.State.BUILT and is_equal_approx(float(saved_built.health), WALL_DATA.max_health - 50.0), "bina canı kaydedilir")

	# Yıkım
	b.health.take_damage(10000.0, self)
	check(events.destroyed == 1, "building_destroyed yayıldı")
	check(site.state == BuildSite.State.EMPTY and site.building == null, "yıkılınca nokta boşalır")
	check(site.can_interact(null), "yıkılınca nokta yeniden kullanılabilir")
	await get_tree().process_frame
	check(not is_instance_valid(b), "yıkılan bina silindi")

	# Kayıttan yükleme: tamam + can
	var site2 := _make_site(WALL_DATA, "TestWall2")
	site2.load_save_data(JSON.parse_string(JSON.stringify(saved_built)))
	check(site2.state == BuildSite.State.BUILT and site2.building != null, "yükleme: bina geri geldi")
	check(site2.building != null and is_equal_approx(site2.building.health.health, WALL_DATA.max_health - 50.0), "yükleme: can geri geldi")
	# Kayıttan yükleme: inşa ediliyor + ilerleme (ödeme alınmaz)
	var wood_now := ResourceManager.get_amount(Const.RES_WOOD)
	site2.load_save_data(JSON.parse_string(JSON.stringify(saved_building)))
	check(site2.state == BuildSite.State.BUILDING and site2.job != null and is_equal_approx(site2.job.work_done, WALL_DATA.work_required * 0.5), "yükleme: ilerleme geri geldi")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood_now, "yükleme kaynak harcamaz/iade etmez")
	check(JobBoard.open_jobs().size() == 1, "yükleme: iş panoda tek")
	site2.load_save_data({"state": BuildSite.State.EMPTY})
	check(site2.state == BuildSite.State.EMPTY and JobBoard.open_jobs().is_empty(), "yükleme: boş")
	check(site2.get_save_id() != site.get_save_id(), "kayıt kimlikleri benzersiz")

	# Otomatik inşa (debug)
	ResourceManager.add(Const.RES_WOOD, 10)
	site2.debug_auto_build = true
	site2.debug_build_speed = 1000.0
	site2.interact(null)
	site2._process(1.0)
	check(site2.state == BuildSite.State.BUILT, "debug_auto_build işi bitirir")

	# İş iptali: iade
	ResourceManager.add(Const.RES_WOOD, 10)
	var site3 := _make_site(WALL_DATA, "TestWall3")
	var w := ResourceManager.get_amount(Const.RES_WOOD)
	site3.interact(null)
	JobBoard.cancel(site3.job)
	check(site3.state == BuildSite.State.EMPTY and ResourceManager.get_amount(Const.RES_WOOD) == w, "iptal edilen iş iade edilir")

	# Kule
	ResourceManager.add(Const.RES_WOOD, 20)
	ResourceManager.add(Const.RES_METAL, 20)
	var tsite := _make_site(TOWER_DATA, "TestTower")
	tsite.interact(null)
	tsite.job.add_work(TOWER_DATA.work_required)
	var tower := tsite.building as Watchtower
	check(tower != null, "kule oluştu")
	check(tower != null and tower.get_node_or_null("DefendPoint") is Marker2D, "kulede DefendPoint var")
	check(Watchtower.all(get_tree()).has(tower), "kule listesi")
	tower.health.take_damage(10000.0)
	check(not Watchtower.all(get_tree()).has(tower), "yıkılan kule listeden düşer")

	# Toplanabilir kaynak
	_empty_wallet()
	var pickup: ResourcePickup = WOOD_SCENE.instantiate()
	add_child(pickup)
	check(pickup.is_in_group(Const.GROUP_INTERACTABLES), "pickup interactables grubunda")
	for i in pickup.uses:
		pickup.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == pickup.amount * pickup.uses, "toplama kaynak ekler")
	check(pickup.is_depleted() and not pickup.can_interact(null) and not pickup.visible, "tükenen pickup kaybolur")
	pickup.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == pickup.amount * pickup.uses, "tükenen pickup kaynak vermez")
	check(int(pickup.get_save_data().remaining) == 0, "pickup kaydı")

	EventBus.construction_started.disconnect(on_started)
	EventBus.building_completed.disconnect(on_completed)
	EventBus.building_destroyed.disconnect(on_destroyed)
	for c in get_children():
		c.queue_free()
	JobBoard.reset()
	ResourceManager.reset()
	await get_tree().process_frame
	return failures
