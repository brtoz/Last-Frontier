extends Node
## I. Ekonomi Genişlemesi testleri: depo kapasitesi, gelişmiş bina ön şartı ve mühendis şartı,
## üretim (çalışmaya bağlı, kapasitede durma), Mühimmat Atölyesi, bina bedelleri, gün doğumu yiyeceği, kayıt.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const ECO_SCENE := preload("res://scenes/systems/economy_manager.tscn")
const STORAGE := preload("res://data/buildings/storage.tres")
const FARM := preload("res://data/buildings/farm.tres")
const ENG := preload("res://data/buildings/engineering_workshop.tres")
const AMMO := preload("res://data/buildings/ammo_workshop.tres")
const HOSPITAL := preload("res://data/buildings/hospital.tres")

class FakeWorker extends Node:
	var role: StringName = Const.ROLE_WORKER

class FakeUnitManager extends Node:
	var units: Array = []
	func _ready() -> void:
		add_to_group(Const.GROUP_UNIT_MANAGER)
	func get_units(_role: StringName = &"") -> Array:
		return units

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _site(data: BuildingData, site_name: String, x: float) -> BuildSite:
	var s: BuildSite = SITE_SCENE.instantiate()
	s.name = site_name
	s.building_data = data
	s.position = Vector2(x, 0)
	add_child(s)
	return s

var _eco: EconomyManager

## ResourceManager.reset() kapasiteyi siler; yönetici yeniden uygular.
func _reset() -> void:
	ResourceManager.reset()
	if _eco:
		_eco.apply_capacity()

func _rich() -> void:
	_reset()
	ResourceManager.add(Const.RES_WOOD, 200)
	ResourceManager.add(Const.RES_METAL, 200)

## Ödeyip işi hemen bitirir.
func _build(s: BuildSite) -> Building:
	s.interact(null)
	if s.job:
		s.job.add_work(s.job.work_required)
	return s.building

func _amt(t: StringName) -> int:
	return ResourceManager.get_amount(t)

func run() -> int:
	JobBoard.reset()
	ResourceManager.reset()
	var eco: EconomyManager = ECO_SCENE.instantiate()
	add_child(eco)
	_eco = eco
	var cfg := eco.config

	# --- Veri ---
	for d: BuildingData in [STORAGE, FARM, ENG, AMMO, HOSPITAL]:
		check(d.scene != null and d.id != "" and not d.cost.is_empty(), "bina verisi: " + d.id)
	check(AMMO.prerequisite == ENG and HOSPITAL.prerequisite == ENG, "gelişmiş binaların ön şartı Mühendislik Atölyesi")
	check(AMMO.builder_role == &"" and HOSPITAL.builder_role == Const.ROLE_ENGINEER, "Hastane'yi mühendis, Mühimmat Atölyesi'ni işçi kurar (KARARLAR)")
	check(FARM.is_producer() and not AMMO.is_producer() and not STORAGE.is_producer(), "üretim binaları")

	# --- Depo kapasitesi ---
	var base_wood := cfg.capacity_for(Const.RES_WOOD, 0)
	check(base_wood > 0 and ResourceManager.get_capacity(Const.RES_WOOD) == base_wood, "temel kapasite uygulandı")
	check(ResourceManager.get_capacity(Const.RES_FOOD) == cfg.capacity_for(Const.RES_FOOD, 0), "yiyecek temel kapasitesi")
	_rich()
	check(_amt(Const.RES_WOOD) == base_wood, "kapasite aşılmaz")
	var st_site := _site(STORAGE, "EcoStorage", 0)
	var storage := _build(st_site)
	check(storage is Storage and Storage.count(get_tree()) == 1, "depo kuruldu")
	await _frames()
	var one_wood := cfg.capacity_for(Const.RES_WOOD, 1)
	check(one_wood > base_wood and ResourceManager.get_capacity(Const.RES_WOOD) == one_wood, "depo kapasiteyi artırır")
	ResourceManager.add(Const.RES_WOOD, 1000)
	check(_amt(Const.RES_WOOD) == one_wood, "yeni kapasiteye kadar dolar")
	storage.health.take_damage(99999.0, null)
	await _frames()
	check(Storage.count(get_tree()) == 0, "depo yıkıldı")
	check(ResourceManager.get_capacity(Const.RES_WOOD) == base_wood, "depo yıkılınca kapasite geri düşer")
	check(st_site.state == BuildSite.State.EMPTY, "depo noktası boşaldı")

	# --- Gelişmiş bina ön şartı ve mühendis şartı ---
	JobBoard.reset()
	_rich()
	var hosp_site := _site(HOSPITAL, "EcoHospital", 300)
	check(hosp_site.get_prompt().contains("gerekli"), "ön şart yokken prompt: " + hosp_site.get_prompt())
	var wood_before := _amt(Const.RES_WOOD)
	hosp_site.interact(null)
	check(hosp_site.state == BuildSite.State.EMPTY and _amt(Const.RES_WOOD) == wood_before, "ön şart yokken inşa edilmez, ödeme alınmaz")
	var eng_site := _site(ENG, "EcoEng", 200)
	eng_site.interact(null)
	check(eng_site.job != null and eng_site.job.required_role == &"", "Mühendislik Atölyesini işçi kurar")
	eng_site.job.add_work(eng_site.job.work_required)
	check(Building.exists(get_tree(), ENG.id), "Mühendislik Atölyesi var")
	check(hosp_site.get_prompt().begins_with("İnşa et"), "ön şart sağlanınca prompt: " + hosp_site.get_prompt())
	hosp_site.interact(null)
	check(hosp_site.state == BuildSite.State.BUILDING, "ön şartla Hastane inşaatı başlar")
	check(hosp_site.job.required_role == Const.ROLE_ENGINEER, "Hastane işi mühendis ister")
	var worker := FakeWorker.new()
	var engineer := FakeWorker.new()
	engineer.role = Const.ROLE_ENGINEER
	add_child(worker)
	add_child(engineer)
	check(JobBoard.claim_nearest(worker, Vector2(300, 0), [Job.Type.BUILD]) == null, "işçi gelişmiş bina işini alamaz")
	check(JobBoard.claim_nearest(engineer, Vector2(300, 0), [Job.Type.BUILD]) == hosp_site.job, "mühendis alır")
	hosp_site.job.add_work(hosp_site.job.work_required)
	var hospital := hosp_site.building as Hospital
	check(hospital != null and Hospital.all(get_tree()).has(hospital), "Hastane listede")
	check(hospital != null and hospital.get_doctor_position().y == 0.0 and absf(hospital.get_doctor_position().x - 300.0) < 40.0, "doktor noktası binada")
	check(hospital != null and hospital.is_in_group(Hospital.GROUP) and hospital.is_in_group(Const.GROUP_BUILDINGS), "hospitals grubu")

	# --- Üretim: çalışmaya bağlı ilerleme ve kapasitede durma ---
	JobBoard.reset()
	_reset()
	ResourceManager.add(Const.RES_WOOD, 50)
	var farm_site := _site(FARM, "EcoFarm", -200)
	var farm := _build(farm_site) as ProductionBuilding
	check(farm != null and farm.jobs.size() == FARM.worker_slots, "çiftlik yuva kadar iş ilan eder")
	check(farm != null and farm.jobs.all(func(j: Job) -> bool: return j.type == Job.Type.PRODUCE and is_inf(j.work_required)), "PRODUCE işleri bitmez")
	check(JobBoard.open_jobs().size() == FARM.worker_slots, "işler panoda")
	var food0 := _amt(Const.RES_FOOD)
	var fj := JobBoard.claim_nearest(worker, Vector2(-200, 0), [Job.Type.PRODUCE])
	check(fj != null and farm.jobs.has(fj), "işçi üretim işini alır")
	fj.add_work(FARM.work_per_batch * 0.5)
	check(_amt(Const.RES_FOOD) == food0, "yarım partide üretim yok")
	check(is_equal_approx(farm.batch_ratio(), 0.5), "parti ilerlemesi %0.5")
	fj.add_work(FARM.work_per_batch * 0.5)
	check(_amt(Const.RES_FOOD) == food0 + FARM.produce_amount, "10 işçi-saniyesi = 1 yiyecek")
	check(farm.get_status() == ProductionBuilding.Status.WORKING, "durum: çalışıyor")
	ResourceManager.add(Const.RES_FOOD, 9999)
	var cap_food := ResourceManager.get_capacity(Const.RES_FOOD)
	check(_amt(Const.RES_FOOD) == cap_food, "yiyecek kapasitede")
	fj.add_work(FARM.work_per_batch * 3.0)
	check(_amt(Const.RES_FOOD) == cap_food and farm.stored_work == 0.0, "depo doluyken üretim durur, iş birikmez")
	check(farm.get_status() == ProductionBuilding.Status.FULL, "durum: dolu")
	ResourceManager.spend({Const.RES_FOOD: 5})
	fj.add_work(FARM.work_per_batch)
	check(_amt(Const.RES_FOOD) == cap_food - 5 + FARM.produce_amount, "yer açılınca üretim sürer")
	JobBoard.release(fj)

	# Otomatik üretim (debug) ve gece
	farm.debug_auto_produce = true
	farm.stored_work = 0.0
	DayNightManager.reset()
	farm._process(FARM.work_per_batch * 0.1)
	check(farm.stored_work > 0.0, "debug_auto_produce gündüz çalışır")
	var sw := farm.stored_work
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	farm._process(5.0)
	check(farm.stored_work == sw, "gece otomatik üretim durur")
	DayNightManager.reset()
	farm.debug_auto_produce = false

	# Kayıt gidiş-dönüşü: üretim ilerlemesi
	farm.stored_work = 4.0
	var farm_save: Dictionary = JSON.parse_string(JSON.stringify(farm_site.get_save_data()))
	farm_site.load_save_data({"state": BuildSite.State.EMPTY})
	await _frames()
	check(not is_instance_valid(farm), "eski çiftlik silindi")
	check(JobBoard.open_jobs().is_empty(), "bina gidince üretim işleri panodan kalkar")
	farm_site.load_save_data(farm_save)
	var farm2 := farm_site.building as ProductionBuilding
	check(farm2 != null and is_equal_approx(farm2.stored_work, 4.0), "üretim ilerlemesi yüklendi")
	check(farm2 != null and JobBoard.open_jobs().size() == FARM.worker_slots, "yüklenen çiftlik işleri yeniden ilan eder")

	# --- Mühimmat Atölyesi: asker hasarı ve sabah mermisi (KARARLAR 108) ---
	JobBoard.reset()
	_reset()
	ResourceManager.add(Const.RES_WOOD, 50)
	ResourceManager.add(Const.RES_METAL, 30)
	var dmg0 := TechManager.modifier(&"soldier_damage")
	var ammo_site := _site(AMMO, "EcoAmmo", 400)
	var ammo_b := _build(ammo_site) as AmmoWorkshop
	check(ammo_b != null and JobBoard.open_jobs().is_empty(), "Mühimmat Atölyesi kuruldu, işçi istemez")
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), dmg0 * 1.1), "atölye asker hasarını %10 artırır")
	for lv: Array in [[2, 1.15], [3, 1.2]]:
		ammo_b.set_level(lv[0])
		check(is_equal_approx(TechManager.modifier(&"soldier_damage"), dmg0 * float(lv[1])), "%d. seviye hasarı ×%.2f" % lv)
	for lv in AMMO.levels:
		check(int(lv.cost.get(Const.RES_AMMO, 0)) > 0, "geliştirme mermi ister")
	var day := DayNightManager.day
	var ammo0 := _amt(Const.RES_AMMO)
	var metal0 := _amt(Const.RES_METAL)
	ammo_b._on_day_started(day)
	check(_amt(Const.RES_AMMO) == ammo0, "kurulduğu gün mermi vermez")
	ammo_b._on_day_started(day + 1)
	ammo_b._on_day_started(day + 1)
	check(_amt(Const.RES_AMMO) == ammo0 + int(AMMO.daily_yield[Const.RES_AMMO]) and _amt(Const.RES_METAL) == metal0, "sabah bir kez, bedelsiz mermi")
	var ammo_save := ammo_site.get_save_data()
	ammo_site.load_save_data(ammo_save)
	ammo_b = ammo_site.building as AmmoWorkshop
	ammo_b._on_day_started(day + 1)
	check(ammo_b.level == 3 and _amt(Const.RES_AMMO) == ammo0 + 5, "kayıt yüklenince aynı sabah yeniden vermez")
	# 1.3.x kaydı: atölye üretim binasıydı.
	ammo_save["building"] = {"stored_work": 3.0}
	ammo_site.load_save_data(ammo_save)
	ammo_b = ammo_site.building as AmmoWorkshop
	check(ammo_b != null and ammo_b.last_yield_day == DayNightManager.day, "eski kayıttaki atölye yüklenir")
	ammo_site.load_save_data({"state": BuildSite.State.EMPTY})
	await _frames()
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), dmg0), "yıkılınca bonus kalkar")

	# --- İlk halka yalnız odun ister; Karargâh'ın ilk yükseltmesi de (KARARLAR 108) ---
	for id: String in ["headquarters", "wall", "watchtower", "wood_workshop", "farm", "storage", "barracks", "engineering_workshop"]:
		var d := load("res://data/buildings/%s.tres" % id) as BuildingData
		check(d.cost.keys() == [Const.RES_WOOD], "%s yalnız odun ister: %s" % [id, d.cost])
	var hq_up := (load("res://data/buildings/headquarters.tres") as BuildingData).level_data(2).cost
	check(hq_up.keys() == [Const.RES_WOOD] and int(hq_up[Const.RES_WOOD]) <= cfg.capacity_for(Const.RES_WOOD, 0), "Karargâh'ın ilk yükseltmesi odunla: %s" % hq_up)

	# --- Gün doğumu yiyeceği ---
	var um := FakeUnitManager.new()
	add_child(um)
	for i in 3:
		um.units.append(Node.new())
	var fed_log: Array = []
	var on_fed := func(f: int, h: int) -> void: fed_log.append([f, h])
	EventBus.food_distributed.connect(on_fed)
	_reset()
	ResourceManager.spend({Const.RES_FOOD: _amt(Const.RES_FOOD)})
	ResourceManager.add(Const.RES_FOOD, 10)
	eco.last_fed_day = 1
	eco.feed(1)
	check(fed_log.is_empty() and _amt(Const.RES_FOOD) == 10, "gün 1'de yiyecek harcanmaz")
	check(eco.population() == 3, "nüfus UnitManager'dan")
	eco.feed(2)
	check(_amt(Const.RES_FOOD) == 7 and fed_log.size() == 1 and fed_log[0] == [3, 0], "yeterli yiyecek: 3 doydu")
	eco.feed(2)
	check(fed_log.size() == 1 and _amt(Const.RES_FOOD) == 7, "aynı gün iki kez dağıtılmaz")
	ResourceManager.spend({Const.RES_FOOD: 6})
	EventBus.day_started.emit(3)
	await _frames(1)
	check(fed_log.size() == 2 and fed_log[1] == [1, 2], "yetersiz yiyecek: 1 doydu, 2 aç")
	check(_amt(Const.RES_FOOD) == 0, "yiyecek bitti")
	EventBus.food_distributed.disconnect(on_fed)

	# Kayıt: ekonomi yöneticisi ve depo kapasitesi
	var eco_save: Dictionary = JSON.parse_string(JSON.stringify(eco.get_save_data()))
	eco.last_fed_day = 1
	eco.load_save_data(eco_save)
	check(eco.last_fed_day == 3, "last_fed_day yüklendi")
	var st_save := {"state": BuildSite.State.BUILT, "health": 100.0}
	st_site.load_save_data(JSON.parse_string(JSON.stringify(st_save)))
	await _frames()
	check(Storage.count(get_tree()) == 1 and ResourceManager.get_capacity(Const.RES_WOOD) == one_wood, "yüklenen depo kapasiteyi kurar")
	check(is_equal_approx(st_site.building.health.health, 100.0), "depo canı yüklendi")
	var st_data: Dictionary = st_site.get_save_data()
	check(not st_data.has("building"), "depo ek veri yazmaz")
	var farm_data: Dictionary = farm_site.get_save_data()
	check(farm_data.has("building"), "üretim binası ek veri yazar")

	# --- Temizlik ---
	for u in um.units:
		u.free()
	um.queue_free()
	_eco = null
	for n in get_children():
		n.queue_free()
	await _frames()
	check(ResourceManager.get_capacity(Const.RES_WOOD) == -1, "yönetici gidince kapasite sınırsız")
	JobBoard.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	return failures
