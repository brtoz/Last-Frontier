extends Node
## A2 (Aşama 9): yeni binalar ve nüfus sınırı. Kışla, Odun/Metal Atölyesi, İlaç Deposu, Tamir İstasyonu,
## Jeneratör, Karargâh; Kışla şartı ve hasar çarpanı; Jeneratör yakıtı tek model; nüfus sınırı ve hikâye
## istisnası; eski kayıtta Karargâh; kayıt geri gelir.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const RM_SCENE := preload("res://scenes/systems/research_manager.tscn")
const ECO_SCENE := preload("res://scenes/systems/economy_manager.tscn")
const UM_SCENE := preload("res://scenes/systems/unit_manager.tscn")
const SURV_SCENE := preload("res://scenes/units/survivor.tscn")
const STORY_SURV := preload("res://scenes/world/regions/story_survivor.gd")
const MAP := "res://scenes/world/test_map.tscn"
const IDS: Array[String] = ["barracks", "wood_workshop", "metal_workshop", "medicine_depot", "repair_station", "generator", "headquarters"]
const MAX_LEVELS := {"barracks": 2, "wood_workshop": 3, "metal_workshop": 3, "medicine_depot": 2, "repair_station": 2, "generator": 2, "headquarters": 3}
const SITE_NAMES := {"barracks": "Barracks", "wood_workshop": "WoodWorkshop", "metal_workshop": "MetalWorkshop",
	"medicine_depot": "MedicineDepot", "repair_station": "RepairStation", "generator": "Generator", "headquarters": "Headquarters"}

var failures := 0
var _rm: ResearchManager
var _eco: EconomyManager

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _data(id: String) -> BuildingData:
	return load("res://data/buildings/%s.tres" % id) as BuildingData

func _site(data: BuildingData, site_name: String, x: float) -> BuildSite:
	var s: BuildSite = SITE_SCENE.instantiate()
	s.name = site_name
	s.building_data = data
	s.position = Vector2(x, 0)
	add_child(s)
	return s

## Ödeyip işi hemen bitirir.
func _build(s: BuildSite) -> Building:
	s.interact(null)
	if s.job:
		s.job.add_work(s.job.work_required)
	return s.building

## Bir seviye yükseltir (ödeyip işi bitirir).
func _upgrade(s: BuildSite) -> bool:
	if not s.start_upgrade():
		return false
	s.job.add_work(s.job.work_required)
	return true

func _rich() -> void:
	ResourceManager.reset()
	if _eco:
		_eco.apply_capacity()
	for t in Const.ALL_RESOURCES:
		ResourceManager.add(t, 150)

func _amt(t: StringName) -> int:
	return ResourceManager.get_amount(t)

func _research(id: StringName) -> bool:
	_rich()
	if not _rm.start(id):
		return false
	var j := _rm.current_job()
	if j == null:
		return false
	j.add_work(j.work_required)
	return _rm.is_done(id)

## Gün doğumu; Weather de gün doğumunda zar attığı için hava açığa geri alınır (çarpanlar ölçülebilsin).
func _sunrise(day: int) -> void:
	EventBus.day_started.emit(day)
	Weather.reset()

func _clear_children() -> void:
	for c in get_children():
		if c != _rm and c != _eco:
			c.free()
	JobBoard.reset()

func run() -> int:
	JobBoard.reset()
	TechManager.reset()
	StoryState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()
	_eco = ECO_SCENE.instantiate()
	add_child(_eco)
	_rm = RM_SCENE.instantiate()
	add_child(_rm)
	await _frames()

	_test_data()
	await _test_build_and_upgrade()
	await _test_workshop()
	await _test_generator()
	await _test_repair()
	await _test_medicine_depot()
	await _test_barracks()
	await _test_population()
	await _test_map_hq_and_save()

	_rm.free()
	_eco.free()
	JobBoard.reset()
	TechManager.reset()
	StoryState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	Settlement.reset()
	await _frames()
	return failures

# --- Veri ve varlıklar ---
func _test_data() -> void:
	for id in IDS:
		var d := _data(id)
		check(d != null and d.id == id and d.scene != null, "%s verisi" % id)
		if d == null:
			continue
		check(d.max_level() == MAX_LEVELS[id], "%s %d seviye" % [id, MAX_LEVELS[id]])
		check(not d.cost.is_empty() and d.work_required > 0.0, "%s maliyet ve iş" % id)
		var f := load("res://assets/buildings/%s/%s_frames.tres" % [id, id]) as SpriteFrames
		check(f != null, "%s kareleri" % id)
		if f:
			for a in ["construction", "idle", "damaged", "destroyed"]:
				check(f.has_animation(a), "%s animasyonu %s" % [id, a])
			for lv in range(2, d.max_level() + 1):
				check(f.has_animation("idle_%d" % lv), "%s seviye görünümü idle_%d" % [id, lv])
			check(not f.has_animation("idle_%d" % (d.max_level() + 1)), "%s fazladan seviye görünümü yok" % id)
		check(ResourceLoader.exists(WindowLight.light_path(id)), "%s ışık katmanı" % id)
		check(ResourceLoader.exists("res://assets/ui/icon_bld_%s.png" % id), "%s ikonu" % id)
	check(_data("repair_station").builder_role == Const.ROLE_ENGINEER, "Tamir İstasyonu'nu mühendis kurar")
	check(_data("generator").required_research == &"jenerator", "Jeneratör jenerator araştırması ister")
	check(int(_data("generator").upkeep.get(Const.RES_FUEL, 0)) == 2, "Jeneratör günde 2 yakıt")
	var r := _rm.get_research(&"jenerator")
	check(r.upkeep.is_empty() and r.effects.is_empty(), "jenerator araştırmasında bakım ve etki yok (tek model)")
	check(r.unlocks_building == _data("generator"), "jenerator araştırması Jeneratör binasını açar")
	check(is_equal_approx(_data("barracks").effect_at(1), 0.1) and is_equal_approx(_data("barracks").effect_at(2), 0.2), "Kışla +%10 / +%20")

# --- Her bina inşa edilir ve yükseltilir ---
func _test_build_and_upgrade() -> void:
	# Araştırma için masa (ön şart: Mühendislik Atölyesi).
	_rich()
	_build(_site(load("res://data/buildings/engineering_workshop.tres"), "A2_Eng", -900))
	_build(_site(load("res://data/buildings/research_desk.tres"), "A2_Desk", -800))
	check(_rm.has_desk(), "araştırma masası")
	check(_research(&"insaat_teknikleri"), "inşaat teknikleri")
	StoryState.set_flag(&"askeri_kayitlari")
	check(_research(&"jenerator"), "jenerator araştırıldı")
	check(_research(&"verimli_uretim") and _research(&"seri_uretim"), "seri üretim (atölye seviye 3)")
	var x := -600.0
	for id in IDS:
		_rich()
		var s := _site(_data(id), "A2_" + id, x)
		x += 120.0
		var b := _build(s)
		check(b != null and s.state == BuildSite.State.BUILT and b.level == 1, "%s inşa edildi" % id)
		for lv in range(2, MAX_LEVELS[id] + 1):
			_rich()
			check(_upgrade(s) and s.level() == lv, "%s seviye %d" % [id, lv])
		check(not s.can_upgrade_now_or_later(), "%s en üst seviyede" % id)
	await _frames()
	check(Settlement.hq_level == 3, "Karargâh seviyesi Settlement'e bildirildi (%d)" % Settlement.hq_level)
	_clear_children()
	await _frames()
	check(Settlement.hq_level == 0, "Karargâh kalkınca seviye 0")
	StoryState.reset()
	# Araştırmalar tamam kalır (Jeneratör şartı); etkileri sonraki ölçümleri bozmasın.
	TechManager.clear()

# --- Atölye üretimi ---
func _test_workshop() -> void:
	_rich()
	DayNightManager.day = 5
	var s := _site(_data("wood_workshop"), "A2_WS", 0)
	var ws := _build(s) as Workshop
	check(ws != null and ws.jobs.size() == 1, "Odun Atölyesi tek işçi yuvası")
	var wood0 := _amt(Const.RES_WOOD)
	var per := ws.data.work_per_batch
	ws.add_production_work(per)
	check(_amt(Const.RES_WOOD) == wood0 + 2, "parti bitince odun hemen stoğa girer")
	ws.add_production_work(per * 0.5)
	check(_amt(Const.RES_WOOD) == wood0 + 2 and is_equal_approx(ws.stored_work, per * 0.5), "yarım parti birikir")
	_sunrise(6)
	check(_amt(Const.RES_WOOD) == wood0 + 2, "gün doğumunda ayrıca teslim yok")
	ws.stored_work = 0.0
	ResourceManager.spend({Const.RES_WOOD: _amt(Const.RES_WOOD)})
	for i in 20:
		ws.add_production_work(per)
	check(_amt(Const.RES_WOOD) == 40, "bir günde 12 partiden fazlası da girer")
	# depo dolunca durur
	var cap0 := ResourceManager.get_capacity(Const.RES_WOOD)
	ResourceManager.set_capacity(Const.RES_WOOD, 40)
	ws.add_production_work(per)
	check(ws.get_status() == ProductionBuilding.Status.FULL and ws.need_score() < 0.0 and is_zero_approx(ws.stored_work), "depo doluyken üretim durur")
	ResourceManager.set_capacity(Const.RES_WOOD, cap0)
	# production_speed okunur
	ws.stored_work = 0.0
	TechManager.set_modifier(&"production_speed", 2.0)
	wood0 = _amt(Const.RES_WOOD)
	ws.add_production_work(per * 0.5)
	check(_amt(Const.RES_WOOD) == wood0 + 2, "production_speed ×2 ile yarım iş bir parti")
	TechManager.clear()
	# seviye üretimi artırır
	check(_upgrade(s) and is_equal_approx(ws.production_multiplier(), 1.4), "seviye 2 üretim ×1.4")
	# metal atölyesi
	_rich()
	var ms := _site(_data("metal_workshop"), "A2_MS", 200)
	var mw := _build(ms) as Workshop
	var metal0 := _amt(Const.RES_METAL)
	mw.add_production_work(mw.data.work_per_batch)
	check(_amt(Const.RES_METAL) == metal0 + 1, "Metal Atölyesi metal üretir")
	# kayıt
	mw.add_production_work(mw.data.work_per_batch * 0.5)
	var st := mw.get_state_data()
	var mw2_site := _site(_data("metal_workshop"), "A2_MS2", 300)
	mw2_site.load_save_data({"state": BuildSite.State.BUILT, "building": st})
	var mw2 := mw2_site.building as Workshop
	check(is_equal_approx(mw2.stored_work, mw.stored_work) and mw2.stored_work > 0.0, "atölye kaydı geri gelir")
	# Aşama 1b öncesi kayıt: gün doğumunu bekleyen ürün stoğa geçer, sığmayanı bekler.
	metal0 = _amt(Const.RES_METAL)
	var cap1 := ResourceManager.get_capacity(Const.RES_METAL)
	ResourceManager.set_capacity(Const.RES_METAL, metal0 + 3)
	mw2.apply_state_data({"stored_work": 0.0, "pending": 5, "last_delivery_day": 6})
	await _frames()
	check(_amt(Const.RES_METAL) == metal0 + 3 and mw2.pending == 2 and int(mw2.get_state_data().get("pending", 0)) == 2, "eski kaydın bekleyen ürünü depoya sığdığı kadar geçer")
	ResourceManager.set_capacity(Const.RES_METAL, metal0 + 10)
	await _frames()
	check(_amt(Const.RES_METAL) == metal0 + 5 and mw2.pending == 0, "yer açılınca kalanı da geçer")
	ResourceManager.set_capacity(Const.RES_METAL, cap1)
	_clear_children()
	await _frames()

# --- Jeneratör: yakıt tek kez ---
func _test_generator() -> void:
	_rich()
	DayNightManager.day = 10
	_rm.last_upkeep_day = 10
	var fuel0 := _amt(Const.RES_FUEL)
	var s := _site(_data("generator"), "A2_Gen", 0)
	var g := _build(s) as Generator
	check(g != null, "Jeneratör kuruldu")
	await _frames()
	check(g.powered and fuel0 - _amt(Const.RES_FUEL) == 2, "kurulunca bugünün 2 yakıtı (%d)" % (fuel0 - _amt(Const.RES_FUEL)))
	var ws := _build(_site(_data("wood_workshop"), "A2_GenWS", 150)) as Workshop
	var farm := _build(_site(load("res://data/buildings/farm.tres"), "A2_GenFarm", 300)) as ProductionBuilding
	check(is_equal_approx(ws.production_multiplier(), 1.15), "çalışırken atölye +%15")
	check(is_equal_approx(farm.production_multiplier(), 1.0), "çiftlik jeneratörden etkilenmez")
	var lights := g.get_node("Floodlights")
	check(lights.visible, "çalışırken projektörler açık")
	var f1 := _amt(Const.RES_FUEL)
	_sunrise(11)
	check(f1 - _amt(Const.RES_FUEL) == 2, "gün doğumunda yalnız 2 yakıt (araştırma ayrıca harcamaz): %d" % (f1 - _amt(Const.RES_FUEL)))
	_sunrise(11)
	check(f1 - _amt(Const.RES_FUEL) == 2, "aynı gün iki kez harcanmaz")
	check(_rm.last_upkeep_day == 11 and not _rm.is_suspended(&"jenerator"), "araştırma bakımı boş geçer")
	ResourceManager.spend({Const.RES_FUEL: _amt(Const.RES_FUEL)})
	_sunrise(12)
	check(not g.powered and is_equal_approx(ws.production_multiplier(), 1.0), "yakıt bitince durur")
	check(not lights.visible, "dururken projektörler kapalı")
	ResourceManager.add(Const.RES_FUEL, 3)
	g._process(g.retry_interval + 0.1)
	check(g.powered and _amt(Const.RES_FUEL) == 1, "yakıt gelince bedeli ödeyip yeniden çalışır")
	check(_upgrade(s) and is_equal_approx(ws.production_multiplier(), 1.25), "Jeneratör seviye 2: +%25")
	# kayıt yüklemesi yakıt harcamaz
	var st := g.get_state_data()
	var f2 := _amt(Const.RES_FUEL)
	var s2 := _site(_data("generator"), "A2_Gen2", 500)
	s2.load_save_data({"state": BuildSite.State.BUILT, "building": st, "level": 2})
	await _frames()
	var g2 := s2.building as Generator
	check(g2.powered and g2.last_upkeep_day == 12 and _amt(Const.RES_FUEL) == f2, "kayıttan kurulan jeneratör yakıt harcamaz")
	_clear_children()
	await _frames()

# --- Tamir İstasyonu ---
func _test_repair() -> void:
	_rich()
	var rs := _build(_site(_data("repair_station"), "A2_Rep", 0)) as RepairStation
	var bar := _build(_site(_data("barracks"), "A2_RepTarget", 200))
	var full := bar.health.max_health
	bar.health.set_health(full * 0.5)
	var healed := rs.repair_step(2.0)
	check(is_equal_approx(healed, 3.0) and is_equal_approx(bar.health.health, full * 0.5 + 3.0), "saniyede 1.5 can onarır (%.2f)" % healed)
	TechManager.set_modifier(&"repair_speed", 2.0)
	check(is_equal_approx(rs.rate(), 3.0), "repair_speed okunur")
	TechManager.clear()
	bar.health.set_health(full - 0.5)
	rs.repair_step(10.0)
	check(is_equal_approx(bar.health.health, full), "azami canı aşmaz")
	# gece çalışmaz
	bar.health.set_health(full * 0.5)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	rs._process(1.0)
	check(is_equal_approx(bar.health.health, full * 0.5), "gece onarmaz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	rs._process(1.0)
	check(bar.health.health > full * 0.5, "gündüz kendiliğinden onarır")
	_clear_children()
	await _frames()

# --- İlaç Deposu ---
func _test_medicine_depot() -> void:
	ResourceManager.reset()
	_eco.apply_capacity()
	var cap0 := ResourceManager.get_capacity(Const.RES_MEDICINE)
	_rich()
	var s := _site(_data("medicine_depot"), "A2_Med", 0)
	_build(s)
	_eco.apply_capacity()
	check(ResourceManager.get_capacity(Const.RES_MEDICINE) == cap0 + 15, "İlaç Deposu ilaç kapasitesi +15")
	check(ResourceManager.get_capacity(Const.RES_WOOD) == _eco.config.capacity_for_units(Const.RES_WOOD, 0.0), "diğer kaynaklar değişmez")
	_rich()
	_upgrade(s)
	_eco.apply_capacity()
	check(ResourceManager.get_capacity(Const.RES_MEDICINE) == cap0 + 30, "seviye 2: +30")
	_clear_children()
	await _frames()
	_eco.apply_capacity()
	check(ResourceManager.get_capacity(Const.RES_MEDICINE) == cap0, "yıkılınca kapasite geri döner")

# --- Kışla şartı ve hasar çarpanı ---
func _make_manager() -> UnitManager:
	var um := UM_SCENE.instantiate() as UnitManager
	um.spawn_start_units = false
	um.unit_container = self
	add_child(um)
	return um

func _test_barracks() -> void:
	var um := _make_manager()
	um.spawn_unit(Const.ROLE_WORKER, Vector2(0, 0))
	um.spawn_unit(Const.ROLE_WORKER, Vector2(10, 0))
	um.spawn_unit(Const.ROLE_WORKER, Vector2(12, 0))
	var sol := um.spawn_unit(Const.ROLE_SOLDIER, Vector2(20, 0))
	check(um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER), "Kışla noktası olmayan sahnede şart yok")
	_rich()
	var s := _site(_data("barracks"), "A2_Bar", 0)
	check(not um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER) and not um.change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER), "Kışla yokken işçi askere çevrilmez")
	check(um.can_change_role(Const.ROLE_SOLDIER, Const.ROLE_WORKER), "asker→işçi serbest")
	check(sol.role == Const.ROLE_SOLDIER and sol.attack.enabled, "Kışla yokken var olan asker korunur")
	var base := sol.attack.damage
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.0), "Kışlasız hasar çarpanı 1")
	_build(s)
	check(um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER), "Kışla kuruluyken çevrilebilir")
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.1), "Kışla +%10 hasar")
	check(is_equal_approx(sol.attack.damage, base * 1.1), "asker saldırısı güncellendi (%.2f → %.2f)" % [base, sol.attack.damage])
	_rich()
	_upgrade(s)
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.2), "Kışla seviye 2: +%20")
	TechManager.add(&"soldier_damage", 1.5)
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.2 * 1.5), "araştırma ile çarpılır")
	TechManager.clear()
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.2), "araştırma yeniden kurulumu (clear) Kışla bonusunu silmez")
	check(um.change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER) and um.get_counts()[Const.ROLE_SOLDIER] == 2, "işçi askere çevrildi")
	# Kışla yıkılınca
	s.building.health.take_damage(99999.0)
	await _frames()
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.0), "Kışla yıkılınca bonus gider")
	check(um.get_counts()[Const.ROLE_SOLDIER] == 2, "askerler korunur")
	check(um.role_change_block(Const.ROLE_WORKER, Const.ROLE_SOLDIER) == &"barracks", "yeniden Kışla gerekir")
	for u: Unit in um.get_units():
		u.remove_silently()
	_clear_children()
	await _frames()

# --- Karargâh ve nüfus sınırı ---
func _test_population() -> void:
	Settlement.reset()
	var hq_site := SITE_SCENE.instantiate() as BuildSite
	hq_site.name = "A2_HQ"
	hq_site.building_data = _data("headquarters")
	hq_site.prebuilt_level = 1
	add_child(hq_site)
	await _frames()
	check(hq_site.state == BuildSite.State.BUILT and hq_site.level() == 1, "Karargâh hazır kurulu (seviye 1)")
	check(Settlement.hq_level == 1 and Settlement.population_cap() == 10, "seviye 1 sınır 10")
	var um := _make_manager()
	while Settlement.population() < Settlement.population_cap():
		um.spawn_unit(Const.ROLE_WORKER, Vector2(0, 0))
	await _frames()
	var normal := SURV_SCENE.instantiate() as Survivor
	normal.survivor_id = "a2_normal"
	add_child(normal)
	var story := SURV_SCENE.instantiate() as Survivor
	story.set_script(STORY_SURV)
	story.survivor_id = "leyla"
	add_child(story)
	await _frames()
	check(story is StorySurvivor and story.is_story_character(), "hikâye karakteri işaretli")
	check(normal.get_prompt() == "Yer yok: Karargâh'ı geliştir", "sınır doluyken istem: %s" % normal.get_prompt())
	normal.interact(null)
	check(not normal.rescued and Settlement.population() == 10, "sınır doluyken normal kurtarma engellenir")
	check(story.get_prompt() != "Yer yok: Karargâh'ı geliştir", "hikâye karakterinin istemi normal")
	story.interact(null)
	check(story.rescued and Settlement.population() == 11, "hikâye karakteri sınırı aşar")
	_rich()
	check(_upgrade(hq_site) and Settlement.population_cap() == 16, "Karargâh seviye 2: sınır 16")
	check(normal.get_prompt() == "Kurtar", "yer açılınca istem Kurtar")
	normal.interact(null)
	check(normal.rescued, "yer açılınca kurtarılır")
	_rich()
	check(_upgrade(hq_site) and Settlement.population_cap() == 24, "Karargâh seviye 3: sınır 24")
	for u: Unit in um.get_units():
		u.remove_silently()
	_clear_children()
	await _frames()
	Settlement.reset()

# --- test_map: Karargâh, eski kayıt, kayıt geri gelir ---
func _test_map_hq_and_save() -> void:
	_rm.free()
	_eco.free()
	_rm = null
	_eco = null
	JobBoard.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	Settlement.reset()
	TechManager.reset()
	RegionManager.reset()
	var a: Node = load(MAP).instantiate()
	add_child(a)
	await _frames(3)
	for id in IDS:
		var s := a.get_node_or_null("BuildSites/" + SITE_NAMES[id]) as BuildSite
		check(s != null and s.building_data != null and s.building_data.id == id, "test_map'te %s noktası" % id)
	var hq := a.get_node("BuildSites/Headquarters") as BuildSite
	# Yeni oyunda yerleşim kurulu gelmez: Karargâh'ı oyuncu kurar, öbür noktalar o zamana dek kilitlidir.
	check(hq.state == BuildSite.State.EMPTY and Settlement.hq_level == 0, "yeni oyunda Karargâh kurulu değil")
	var wall_site := a.get_node("BuildSites/WallLeft") as BuildSite
	check(wall_site.needs_hq() and wall_site.is_locked() and wall_site.get_prompt().contains("Karargâh"), "Karargâh yokken duvar kilitli")
	check(not hq.is_locked() and ResourceManager.can_afford(hq.building_data.cost), "Karargâh başlangıç kaynağıyla kurulabilir")
	hq._spawn_building(-1.0, {}, 1)
	check(hq.state == BuildSite.State.BUILT and hq.level() == 1 and Settlement.hq_level == 1, "Karargâh kurulunca seviye 1")
	check(not wall_site.needs_hq(), "Karargâh kurulunca duvar açılır")
	# duvarların içinde, birbiriyle çakışmayan noktalar
	var wl := (a.get_node("BuildSites/WallLeft") as Node2D).position.x
	var wr := (a.get_node("BuildSites/WallRight") as Node2D).position.x
	var xs: Array[float] = []
	for s in a.get_node("BuildSites").get_children():
		if not s is BuildSite:
			continue
		var x: float = (s as Node2D).position.x
		check(x >= wl and x <= wr, "%s duvarların içinde" % s.name)
		for o in xs:
			check(absf(o - x) >= 48.0, "%s başka noktaya çok yakın" % s.name)
		xs.append(x)
	check(absf((a.get_node("BuildSites/Headquarters") as Node2D).position.x) < 120.0 and absf((a.get_node("BuildSites/Barracks") as Node2D).position.x) < 220.0, "Karargâh ve Kışla merkeze yakın")
	# Kışla şartı haritada geçerli
	var um := a.get_node("Systems/UnitManager") as UnitManager
	await _frames(3)
	check(um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER), "haritada Kışla yokken ilk askere Karargâh yeter")
	um.spawn_unit(Const.ROLE_SOLDIER, Vector2.ZERO, -1.0, false)
	check(um.role_change_block(Const.ROLE_WORKER, Const.ROLE_SOLDIER) == &"barracks", "asker varken yenisi için Kışla gerekir")
	# durum kur
	for t in Const.ALL_RESOURCES:
		ResourceManager.add(t, 60)
	check(hq.start_upgrade(), "Karargâh geliştirme başladı")
	hq.job.add_work(hq.job.work_required)
	check(Settlement.hq_level == 2, "Karargâh seviye 2")
	var bar := a.get_node("BuildSites/Barracks") as BuildSite
	bar.load_save_data({"state": BuildSite.State.BUILT, "level": 2})
	var ws := a.get_node("BuildSites/WoodWorkshop") as BuildSite
	ws.load_save_data({"state": BuildSite.State.BUILT, "building": {"pending": 4, "stored_work": 5.0, "last_delivery_day": 1}})
	var wood_saved := _amt(Const.RES_WOOD)
	var saved := JSON.parse_string(JSON.stringify(SaveManager.collect())) as Dictionary
	check(saved.has("build_site:Headquarters") and saved.has("build_site:Barracks"), "yeni noktalar kayda girer")
	a.free()
	await _frames()
	check(Settlement.hq_level == 0, "harita kalkınca Karargâh seviyesi 0")

	# Kayıt geri gelir
	Settlement.reset()
	ResourceManager.reset()
	RegionManager.reset()
	var b: Node = load(MAP).instantiate()
	add_child(b)
	await _frames(3)
	SaveManager.apply(saved)
	await _frames()
	var hq2 := b.get_node("BuildSites/Headquarters") as BuildSite
	check(hq2.level() == 2 and Settlement.hq_level == 2 and Settlement.population_cap() == 16, "Karargâh seviye 2 geri gelir")
	check(Building.count_of(get_tree(), "headquarters") == 1, "tek Karargâh")
	check((b.get_node("BuildSites/Barracks") as BuildSite).level() == 2 and is_equal_approx(TechManager.modifier(&"soldier_damage"), 1.2), "Kışla seviye 2 ve bonusu geri gelir")
	var w2 := (b.get_node("BuildSites/WoodWorkshop") as BuildSite).building as Workshop
	check(w2 != null and w2.pending == 0 and is_equal_approx(w2.stored_work, 5.0)
			and _amt(Const.RES_WOOD) == wood_saved + 4, "eski kayıtta bekleyen ürün yüklemeden sonra stoğa geçer (%d → %d)" % [wood_saved, _amt(Const.RES_WOOD)])
	b.free()
	await _frames()

	# 1.0.0 kaydı: Karargâh noktası ve settlement yok → seviye 1 eklenir
	Settlement.reset()
	var old := saved.duplicate(true)
	for k in ["build_site:Headquarters", "build_site:Barracks", "build_site:WoodWorkshop", "build_site:MetalWorkshop",
			"build_site:MedicineDepot", "build_site:RepairStation", "build_site:Generator", "settlement", "weather", "equipment"]:
		old.erase(k)
	RegionManager.reset()
	var c: Node = load(MAP).instantiate()
	add_child(c)
	await _frames(3)
	SaveManager.apply(old)
	await _frames()
	var hq3 := c.get_node("BuildSites/Headquarters") as BuildSite
	check(hq3.state == BuildSite.State.BUILT and hq3.level() == 1 and Settlement.hq_level == 1, "eski kayıtta Karargâh seviye 1 eklenir")
	check(Settlement.population_cap() == 10, "eski kayıtta sınır 10")
	c.free()
	await _frames()
	RegionManager.reset()
	JobBoard.reset()
	_eco = ECO_SCENE.instantiate()
	add_child(_eco)
	_rm = RM_SCENE.instantiate()
	add_child(_rm)
	await _frames()
