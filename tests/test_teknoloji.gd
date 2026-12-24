extends Node
## N. Teknoloji Ağacı ve Bina Geliştirme testleri: ağaç verisi, araştırma başlatma (masa, maliyet,
## ön şart, bayrak), ilerleme ve bitiş, etkilerin TechManager'a ve okuyan sistemlere yansıması
## (duvar canı, üretim hızı, iyileşme, depo, mühimmat, kule menzili, inşa hızı), bakım (jeneratör),
## Hastane'de ilaç üretimi, bina geliştirme ve seviye kaydı, araştırma kaydı/yüklemesi.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const RM_SCENE := preload("res://scenes/systems/research_manager.tscn")
const ECO_SCENE := preload("res://scenes/systems/economy_manager.tscn")
const UNIT_SCENE := preload("res://scenes/units/unit.tscn")
const WALL := preload("res://data/buildings/wall.tres")
const TOWER := preload("res://data/buildings/watchtower.tres")
const STORAGE := preload("res://data/buildings/storage.tres")
const FARM := preload("res://data/buildings/farm.tres")
const AMMO := preload("res://data/buildings/ammo_workshop.tres")
const ENG := preload("res://data/buildings/engineering_workshop.tres")
const HOSPITAL := preload("res://data/buildings/hospital.tres")
const DESK := preload("res://data/buildings/research_desk.tres")

## MIMARI → Teknoloji sözleşmesindeki anahtarlar.
const KEYS: Array[StringName] = [&"wall_thorns", &"wall_health", &"tower_range", &"building_health", &"build_speed",
	&"repair_speed", &"production_speed", &"storage_capacity", &"heal_rate", &"medicine_per_treatment",
	&"soldier_damage", &"soldier_fire_rate", &"ammo_per_shot", &"vehicle_fuel_cost"]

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

func _rich() -> void:
	ResourceManager.reset()
	if _eco:
		_eco.apply_capacity()
	for t in Const.ALL_RESOURCES:
		ResourceManager.add(t, 150)

func _amt(t: StringName) -> int:
	return ResourceManager.get_amount(t)

## Araştırmayı başlatıp hemen bitirir.
## Kaynakları doldurur (araştırma maliyeti testlerin akışını bozmasın).
func _research(id: StringName) -> bool:
	_rich()
	if not _rm.start(id):
		return false
	var j := _rm.current_job()
	if j == null:
		return false
	j.add_work(j.work_required)
	return _rm.is_done(id)

func run() -> int:
	JobBoard.reset()
	TechManager.reset()
	StoryState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	_eco = ECO_SCENE.instantiate()
	add_child(_eco)
	_rm = RM_SCENE.instantiate()
	add_child(_rm)
	await _frames()

	_test_tree_data()
	_test_level_data()
	var eng_site := await _test_start_and_finish()
	await _test_effects_on_systems()
	await _test_units()
	_test_upkeep()
	await _test_hospital_medicine()
	await _test_upgrade()
	await _test_save_load()

	eng_site.queue_free()
	_rm.queue_free()
	_eco.queue_free()
	await _frames()
	JobBoard.reset()
	TechManager.reset()
	StoryState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	return failures

# --- Veri ---
func _test_tree_data() -> void:
	var all := _rm.all_research()
	check(_rm.branches().size() == 5, "5 dal")
	for b in _rm.branches():
		var n := _rm.research_in_branch(b).size()
		check(n >= 3 and n <= 4, "dal %s: 3-4 araştırma (%d)" % [b, n])
	var ids := {}
	for r in all:
		check(r.id != &"" and not ids.has(r.id), "benzersiz kimlik: %s" % r.id)
		ids[r.id] = true
		check(r.title != "" and r.description != "" and not r.cost.is_empty() and r.work_required > 0.0, "araştırma verisi: %s" % r.id)
		check(ResearchTree.BRANCHES.has(r.branch), "geçerli dal: %s" % r.id)
		for k in r.effects:
			check(KEYS.has(StringName(k)), "%s: bilinen anahtar %s" % [r.id, k])
	for r in all:
		for p in r.prerequisites:
			check(ids.has(p), "%s ön şartı var: %s" % [r.id, p])
	# Görev tanımındaki örnekler.
	check(is_equal_approx(float(_rm.get_research(&"gelismis_duvarlar").effects[&"wall_health"]), 1.5), "Gelişmiş Duvarlar wall_health ×1.5")
	check(is_equal_approx(float(_rm.get_research(&"verimli_uretim").effects[&"production_speed"]), 1.25), "Verimli Üretim production_speed ×1.25")
	check(float(_rm.get_research(&"muhimmat_verimliligi").effects[&"ammo_per_shot"]) < 1.0, "Mühimmat Verimliliği ammo_per_shot azaltır")
	check(_rm.get_research(&"ilac_uretimi").unlocks_building == HOSPITAL, "İlaç Üretimi Hastane'yi gösterir")
	# A2: jeneratör yakıtı tek modelde (Jeneratör binası); araştırma yalnız binayı açar.
	check(_rm.get_research(&"jenerator").upkeep.is_empty() and _rm.get_research(&"jenerator").unlocks_building != null, "Jeneratör araştırması binayı açar, bakımı binada")
	check(DESK.prerequisite == ENG and DESK.builder_role == &"", "Araştırma Masası: ön şart Mühendislik Atölyesi, işçi kurar")

func _test_level_data() -> void:
	for d: BuildingData in [WALL, TOWER, STORAGE, FARM, AMMO]:
		check(d.max_level() >= 2 and d.max_level() <= 3, "%s 2-3 seviye" % d.id)
		for lv in range(2, d.max_level() + 1):
			var ld := d.level_data(lv)
			check(ld != null and not ld.cost.is_empty() and ld.work_required > 0.0, "%s Sv.%d verisi" % [d.id, lv])
			if ld != null and ld.required_research != &"":
				check(_rm.get_research(ld.required_research) != null, "%s Sv.%d araştırması var" % [d.id, lv])
	check(WALL.level_mult(2, &"health_mult") > 1.0 and WALL.health_modifier_key == &"wall_health", "duvar seviyesi can artırır")
	check(STORAGE.level_mult(2, &"capacity_mult") > 1.0, "depo seviyesi kapasite artırır")
	check(FARM.level_mult(2, &"production_mult") > 1.0 and AMMO.level_mult(2, &"production_mult") > 1.0, "üretim seviyesi hız artırır")
	check(TOWER.level_mult(2, &"range_mult") > 1.0, "kule seviyesi menzil artırır")
	check(ENG.max_level() == 1 and DESK.max_level() == 1, "seviyesiz binalar")

# --- Başlatma, ilerleme, bitiş ---
func _test_start_and_finish() -> BuildSite:
	_rich()
	check(not _rm.has_desk() and not _rm.can_start(&"gelismis_duvarlar"), "masa yokken başlatılamaz")
	check(_rm.block_reason(&"gelismis_duvarlar").contains("Masa"), "neden: masa gerekli")
	var desk_site := _site(DESK, "TechDesk", -185)
	check(desk_site.get_prompt().contains("gerekli"), "masa ön şartı yokken prompt")
	var eng_site := _site(ENG, "TechEng", -400)
	_build(eng_site)
	var desk := _build(desk_site)
	check(desk is ResearchDesk and _rm.has_desk(), "Araştırma Masası kuruldu")

	# Ön şart ve bayrak şartı.
	check(_rm.status(&"celik_takviye") == ResearchManager.Status.LOCKED and not _rm.can_start(&"celik_takviye"), "ön şart yokken kilitli")
	check(_rm.block_reason(&"celik_takviye").begins_with("Önce"), "neden: ön şart")
	check(_rm.status(&"jenerator") == ResearchManager.Status.LOCKED, "jeneratör kilitli")
	var avail_ids: Array = _rm.available().map(func(r: ResearchData) -> StringName: return r.id)
	check(avail_ids.has(&"gelismis_duvarlar") and not avail_ids.has(&"celik_takviye") and not avail_ids.has(&"silah_gelistirme"), "available() yalnız açık olanlar")

	# Maliyet yetmezse başlamaz.
	ResourceManager.reset()
	check(not _rm.start(&"gelismis_duvarlar") and _rm.active() == &"", "kaynak yetmezse başlamaz")
	check(_rm.block_reason(&"gelismis_duvarlar").contains("eksik"), "neden: eksik kaynak")
	_rich()

	# Başlatma: maliyet, iş, sinyal.
	var started: Array = []
	var on_start := func(id: StringName) -> void: started.append(id)
	EventBus.research_started.connect(on_start)
	var wood0 := _amt(Const.RES_WOOD)
	var metal0 := _amt(Const.RES_METAL)
	var r := _rm.get_research(&"gelismis_duvarlar")
	check(_rm.start(&"gelismis_duvarlar"), "araştırma başlar")
	EventBus.research_started.disconnect(on_start)
	check(started == [&"gelismis_duvarlar"], "research_started yayılır")
	check(wood0 - _amt(Const.RES_WOOD) == int(r.cost[Const.RES_WOOD]) and metal0 - _amt(Const.RES_METAL) == int(r.cost[Const.RES_METAL]), "maliyet ödenir")
	check(_rm.active() == &"gelismis_duvarlar" and _rm.status(&"gelismis_duvarlar") == ResearchManager.Status.ACTIVE, "aktif araştırma")
	check(not _rm.can_start(&"verimli_uretim"), "aynı anda tek araştırma")
	var j := _rm.current_job()
	check(j != null and j.type == Job.Type.RESEARCH and j.target == (desk as ResearchDesk).work_target(), "masada RESEARCH işi")
	check(JobBoard.open_jobs().has(j) and j.required_role == &"", "iş panoda, işçi ya da mühendis alır")

	# İlerleme.
	j.add_work(r.work_required * 0.5)
	check(is_equal_approx(_rm.active_progress(), 0.5), "ilerleme %50")
	check(not _rm.is_done(&"gelismis_duvarlar") and TechManager.modifier(&"wall_health") == 1.0, "bitmeden etki yok")

	# Masa yıkılırsa ilerleme korunur, yeniden kurulunca iş yeniden açılır.
	desk.health.take_damage(99999.0, null)
	await _frames()
	_rm.sync_job()
	check(_rm.current_job() == null and _rm.active() == &"gelismis_duvarlar" and is_equal_approx(_rm.active_progress(), 0.5), "masa yıkılınca ilerleme korunur")
	desk = _build(desk_site)
	_rm.sync_job()
	j = _rm.current_job()
	check(j != null and is_equal_approx(j.work_done, r.work_required * 0.5), "masa kurulunca iş kaldığı yerden açılır")

	# Bitiş.
	var done: Array = []
	var on_done := func(id: StringName) -> void: done.append(id)
	EventBus.research_completed.connect(on_done)
	j.add_work(r.work_required)
	EventBus.research_completed.disconnect(on_done)
	check(done == [&"gelismis_duvarlar"] and _rm.is_done(&"gelismis_duvarlar") and _rm.active() == &"", "bitince research_completed")
	check(is_equal_approx(TechManager.modifier(&"wall_health"), 1.5), "etki TechManager'a yazıldı")
	check(_rm.status(&"celik_takviye") == ResearchManager.Status.AVAILABLE, "ön şart sağlanınca açılır")
	check(not _rm.can_start(&"gelismis_duvarlar"), "tamamlanan yeniden başlatılamaz")

	# Bayrak şartı.
	check(_research(&"asker_egitimi"), "asker eğitimi")
	check(_rm.status(&"silah_gelistirme") == ResearchManager.Status.LOCKED and _rm.block_reason(&"silah_gelistirme") == "Henüz keşfedilmedi", "bayrak yokken kilitli")
	StoryState.set_flag(&"askeri_kayitlari")
	check(_rm.can_start(&"silah_gelistirme"), "bayrak gelince açılır")

	# Görev satırının önerisi 10. günden önce yok; masadaki seçim balonu (test_menu_saha) günü beklemez.
	_rich()
	DayNightManager.day = _rm.tree.guide_from_day - 1
	check(_rm.suggested() == null and desk_site.can_interact(null) and not NightPrep.step(get_tree()).has(&"research"), "öneri günü gelmeden satır masayı göstermez, masa açıktır")
	DayNightManager.day = _rm.tree.guide_from_day
	for id in _rm.tree.guide_order:
		check(_rm.get_research(id) != null, "önerilen araştırma var: %s" % id)
	var next := _rm.suggested()
	check(next != null and next.id == &"celik_takviye", "öneri: sıradaki açık araştırma")
	check(desk_site.can_interact(null) and desk_site.pay_cost(null) == Interactable.typed_cost(next.cost), "öneri masada bedeliyle sunulur")
	var step := NightPrep.step(get_tree())
	check(step.size() == 2 and step[0] == &"research" and step[1] == [desk_site], "hazırlık satırı masayı gösterir")
	desk_site.interact(null)
	check(_rm.active() == &"celik_takviye" and _rm.suggested() == null and not desk_site.can_interact(null), "masada ödenince başlar, sürerken öneri yok")
	_rm.cancel()
	ResourceManager.reset()
	check(_rm.suggested() == null and not desk_site.pay_cost(null).is_empty(), "kaynak yetmezken satırda öneri yok, masada bedel görünür")
	DayNightManager.day = 1
	_rich()

	# İptal: maliyet iade edilir.
	var m0 := _amt(Const.RES_METAL)
	check(_rm.start(&"silah_gelistirme") and _amt(Const.RES_METAL) < m0, "silah geliştirme başladı")
	check(_rm.cancel() and _amt(Const.RES_METAL) == m0 and _rm.active() == &"" and _rm.current_job() == null, "iptalde iade")
	return eng_site

# --- Etkiler: binalar, üretim, depo, inşa hızı ---
func _test_effects_on_systems() -> void:
	_rich()
	# Duvar canı: yeni duvar ×1.5; mevcut duvar araştırma bitince oranı koruyarak büyür.
	var wsite := _site(WALL, "TechWall", 600)
	var wall := _build(wsite)
	check(is_equal_approx(wall.health.max_health, WALL.max_health * 1.5), "yeni duvar canı ×1.5 (%s)" % wall.health.max_health)
	wall.health.take_damage(wall.health.max_health * 0.5, null)
	check(_research(&"celik_takviye"), "çelik takviye")
	check(is_equal_approx(wall.health.max_health, WALL.max_health * 1.5 * 1.3), "araştırma bitince duvar canı artar")
	check(is_equal_approx(wall.health.health / wall.health.max_health, 0.5), "can oranı korunur")
	var tsite := _site(TOWER, "TechTower", 700)
	var tower := _build(tsite) as Watchtower
	check(is_equal_approx(tower.health.max_health, TOWER.max_health * 1.2), "diğer binalar building_health okur")

	# Üretim hızı.
	JobBoard.reset()
	var fsite := _site(FARM, "TechFarm", 800)
	var farm := _build(fsite) as ProductionBuilding
	ResourceManager.spend({Const.RES_FOOD: 10})
	farm.add_production_work(1.0)
	check(is_equal_approx(farm.stored_work, 1.0), "çarpansız üretim")
	check(_research(&"verimli_uretim"), "verimli üretim")
	farm.stored_work = 0.0
	ResourceManager.spend({Const.RES_FOOD: 10})
	farm.add_production_work(1.0)
	check(is_equal_approx(farm.stored_work, 1.25), "production_speed ×1.25 üretimi hızlandırır (%s)" % farm.stored_work)

	# Depo kapasitesi.
	await _frames()
	var base := _eco.config.capacity_for(Const.RES_WOOD, 0)
	check(ResourceManager.get_capacity(Const.RES_WOOD) == base, "temel kapasite")
	check(_research(&"genis_depolar"), "geniş depolar")
	await _frames()
	check(ResourceManager.get_capacity(Const.RES_WOOD) == roundi(base * 1.3), "storage_capacity ×1.3 (%d)" % ResourceManager.get_capacity(Const.RES_WOOD))

	# Kule menzili.
	check(is_equal_approx(Watchtower.range_mult_at(get_tree(), tower.get_defend_position().x), 1.0), "kule menzili çarpansız")
	check(_research(&"guclendirilmis_kuleler"), "güçlendirilmiş kuleler")
	check(is_equal_approx(Watchtower.range_mult_at(get_tree(), tower.get_defend_position().x), 1.25), "tower_range kuledeki askere")
	check(is_equal_approx(Watchtower.range_mult_at(get_tree(), tower.get_defend_position().x + 200.0), 1.0), "kuleden uzakta çarpan yok")

	# İnşa hızı (otomatik inşa yolu; işçi yolu _test_units'te).
	_rich()
	TechManager.set_modifier(&"build_speed", 2.0)
	var bsite := _site(WALL, "TechWallAuto", 900)
	bsite.debug_auto_build = true
	bsite.interact(null)
	bsite._process(1.0)
	check(bsite.job != null and is_equal_approx(bsite.job.work_done, 2.0), "build_speed otomatik inşayı hızlandırır")
	TechManager.set_modifier(&"build_speed", 1.0)
	for s in [wsite, tsite, fsite, bsite]:
		s.queue_free()
	await _frames()

# --- Etkiler: birlikler ---
func _make_unit(role: StringName, x: float) -> Unit:
	var u: Unit = UNIT_SCENE.instantiate()
	u.role = role
	u.position = Vector2(x, 0)
	add_child(u)
	u.process_mode = Node.PROCESS_MODE_DISABLED
	return u

func _test_units() -> void:
	_rich()
	TechManager.clear()  # Araştırma etkileri olmadan ölç; sonda yeniden kurulur.
	var doc := _make_unit(Const.ROLE_DOCTOR, 1200)
	var pat := _make_unit(Const.ROLE_WORKER, 1200)
	pat.silent = true
	pat.health.set_health(10.0)
	var h0 := pat.health.health
	doc.treat(pat, 1.0)
	var base_heal := pat.health.health - h0
	check(pat.medicated and base_heal > 0.0, "tedavi")
	TechManager.set_modifier(&"heal_rate", 2.0)
	h0 = pat.health.health
	doc.treat(pat, 1.0)
	check(is_equal_approx(pat.health.health - h0, base_heal * 2.0), "heal_rate iyileşmeyi hızlandırır (%s / %s)" % [pat.health.health - h0, base_heal])
	TechManager.set_modifier(&"heal_rate", 1.0)

	# İlaç: ×0.5 iken iki tedavide bir ilaç.
	TechManager.set_modifier(&"medicine_per_treatment", 0.5)
	var med0 := _amt(Const.RES_MEDICINE)
	for i in 4:
		pat.medicated = false
		doc.treat(pat, 0.01)
	check(med0 - _amt(Const.RES_MEDICINE) == 2, "medicine_per_treatment ×0.5: 4 tedavide 2 ilaç (%d)" % (med0 - _amt(Const.RES_MEDICINE)))
	TechManager.set_modifier(&"medicine_per_treatment", 1.0)

	# Asker: hasar, atış hızı, mühimmat.
	var sol := _make_unit(Const.ROLE_SOLDIER, 1300)
	var dmg0 := sol.attack.damage
	var cd0 := sol.attack.cooldown
	TechManager.set_modifier(&"soldier_damage", 1.5)
	TechManager.set_modifier(&"soldier_fire_rate", 2.0)
	check(is_equal_approx(sol.attack.damage, dmg0 * 1.5), "soldier_damage hasarı artırır")
	check(is_equal_approx(sol.attack.cooldown, cd0 / 2.0), "soldier_fire_rate atış aralığını kısaltır")
	TechManager.set_modifier(&"soldier_damage", 1.0)
	TechManager.set_modifier(&"soldier_fire_rate", 1.0)
	check(is_equal_approx(sol.attack.damage, dmg0), "hasar geri döner")
	# Mekanik testi: denge değerinden (atış başına 0,5) bağımsız, atış başına 1 mermiyle ölçülür.
	sol.stats = sol.stats.duplicate()
	sol.stats.ammo_per_shot = 1.0
	sol._ammo_credit = 0.0
	TechManager.set_modifier(&"ammo_per_shot", 0.75)
	var ammo0 := _amt(Const.RES_AMMO)
	for i in 4:
		sol._spend_ammo()
	check(ammo0 - _amt(Const.RES_AMMO) == 3, "ammo_per_shot ×0.75: 4 atışta 3 mühimmat (%d)" % (ammo0 - _amt(Const.RES_AMMO)))
	TechManager.set_modifier(&"ammo_per_shot", 1.0)

	# İş hızı: inşa, onarım, araştırmada mühendis 2 kat.
	var w := _make_unit(Const.ROLE_WORKER, 1400)
	var e := _make_unit(Const.ROLE_ENGINEER, 1400)
	var dummy := Node2D.new()
	add_child(dummy)
	var rj := Job.new(Job.Type.RESEARCH, dummy, 100.0)
	check(is_equal_approx(w._job_speed_mult(rj), 1.0) and is_equal_approx(e._job_speed_mult(rj), e.stats.engineer_research_mult) and e.stats.engineer_research_mult == 2.0, "mühendis araştırmayı 2 kat hızlı yapar")
	TechManager.set_modifier(&"build_speed", 1.3)
	TechManager.set_modifier(&"repair_speed", 1.5)
	check(is_equal_approx(w._job_speed_mult(Job.new(Job.Type.BUILD, dummy, 1.0)), 1.3), "build_speed işçiye")
	check(is_equal_approx(w._job_speed_mult(Job.new(Job.Type.REPAIR, dummy, 1.0)), 1.5), "repair_speed işçiye")
	TechManager.set_modifier(&"build_speed", 1.0)
	TechManager.set_modifier(&"repair_speed", 1.0)
	var pri := w.stats.job_priority
	check(pri.has(Job.Type.RESEARCH) and pri.find(Job.Type.RESEARCH) < pri.find(Job.Type.PRODUCE), "RESEARCH önceliği PRODUCE'dan önce")

	# İşçi gerçekten araştırma işini alıp çalışır.
	w.process_mode = Node.PROCESS_MODE_INHERIT
	JobBoard.reset()
	JobBoard.post(rj)
	dummy.global_position = w.global_position
	await _frames(6)
	check(rj.worker == w and rj.work_done > 0.0, "işçi araştırma işini alır ve çalışır")
	for n in [doc, pat, sol, w, e, dummy]:
		n.queue_free()
	JobBoard.reset()
	_rm.rebuild_effects()
	await _frames()

# --- Bakım ---
# A2 (Aşama 9): Jeneratör yakıtı tek modele indirildi: bakım ve etki Jeneratör binasında
# (tests/test_binalar2.gd). Araştırma yakıt harcamaz ve etki vermez; genel bakım mekanizması durur.
func _test_upkeep() -> void:
	_rich()
	_rm.last_upkeep_day = 1
	check(_research(&"insaat_teknikleri") and _research(&"jenerator"), "jeneratör araştırıldı")
	var bs := TechManager.modifier(&"build_speed")
	check(is_equal_approx(bs, 1.3), "jeneratör araştırmasının kendi etkisi yok (%s)" % bs)
	var fuel0 := _amt(Const.RES_FUEL)
	_rm.pay_upkeep(2)
	check(fuel0 - _amt(Const.RES_FUEL) == 0 and not _rm.is_suspended(&"jenerator"), "araştırma gün doğumunda yakıt harcamaz")
	check(is_equal_approx(TechManager.modifier(&"wall_health"), 1.5 * 1.3), "diğer etkiler sürer")

# --- Hastane'de ilaç üretimi ---
func _test_hospital_medicine() -> void:
	_rich()
	JobBoard.reset()
	var hs := _site(HOSPITAL, "TechHospital", 1000)
	var hosp := _build(hs) as Hospital
	check(hosp != null and hosp.production_jobs.is_empty() and not hosp.is_medicine_unlocked(), "araştırmasız ilaç üretimi yok")
	check(_research(&"ilk_yardim"), "ilk yardım")
	check(not _rm.can_start(&"ilac_uretimi"), "İlaç Üretimi Dr. Leyla bayrağı ister")
	StoryState.set_flag(&"leyla_katildi")
	check(_research(&"ilac_uretimi"), "ilaç üretimi araştırıldı")
	check(hosp.production_jobs.size() == hosp.medicine_slots and hosp.production_jobs[0].type == Job.Type.PRODUCE, "Hastane PRODUCE işi açar")
	var med0 := _amt(Const.RES_MEDICINE)
	var food0 := _amt(Const.RES_FOOD)
	var per_work := hosp.work_per_batch / TechManager.modifier(&"production_speed")
	hosp.production_jobs[0].add_work(per_work + 0.01)
	check(_amt(Const.RES_MEDICINE) == med0 + hosp.medicine_per_batch and _amt(Const.RES_FOOD) == food0 - int(hosp.batch_input[Const.RES_FOOD]), "çalışma ilaca dönüşür")
	hs.queue_free()
	await _frames()
	JobBoard.reset()

# --- Bina geliştirme ---
func _test_upgrade() -> void:
	_rich()
	JobBoard.reset()
	TechManager.clear()
	var ws := _site(WALL, "TechUpWall", 1500)
	var wall := _build(ws)
	check(wall.level == 1 and ws.level() == 1, "duvar 1. seviye")
	check(ws.can_interact(null) and ws.get_prompt().begins_with("Geliştir"), "kurulu duvarda Geliştir: %s" % ws.get_prompt())
	var ld := WALL.level_data(2)
	var wood0 := _amt(Const.RES_WOOD)
	ws.interact(null)
	check(ws.is_upgrading() and ws.job != null and ws.job.type == Job.Type.BUILD, "geliştirme BUILD işi açar")
	check(wood0 - _amt(Const.RES_WOOD) == int(ld.cost[Const.RES_WOOD]), "geliştirme maliyeti ödenir")
	check(not ws.can_interact(null) and ws.building == wall, "geliştirilirken bina durur, yeniden etkileşim yok")
	var ups: Array = []
	var on_up := func(b: Node, lv: int) -> void: ups.append([b, lv])
	EventBus.building_upgraded.connect(on_up)
	wall.health.take_damage(wall.health.max_health * 0.25, null)
	ws.job.add_work(ws.job.work_required)
	EventBus.building_upgraded.disconnect(on_up)
	check(ups.size() == 1 and ups[0][0] == wall and ups[0][1] == 2 and wall.level == 2, "building_upgraded(bina, 2)")
	check(is_equal_approx(wall.health.max_health, WALL.max_health * ld.health_mult), "2. seviye can ×%s" % ld.health_mult)
	check(is_equal_approx(wall.health.health / wall.health.max_health, 0.75), "yükseltmede can oranı korunur")
	check(not ws.is_upgrading(), "geliştirme bitti")

	# 3. seviye araştırma ister (Çelik Takviye: TechManager temizlendi ama araştırma tamamlanmış).
	check(_rm.is_done(&"celik_takviye") and ws.can_upgrade(), "araştırma tamamsa 3. seviyeye geçilebilir")
	# Araştırma şartı: tamamlanmamış araştırmayla (çiftlik 3. seviye: Seri Üretim yapılmadı).
	var fs := _site(FARM, "TechUpFarm", 1600)
	var farm := _build(fs) as ProductionBuilding
	fs.interact(null)
	fs.job.add_work(fs.job.work_required)
	check(farm.level == 2 and is_equal_approx(farm.production_multiplier(), FARM.level_mult(2, &"production_mult")), "çiftlik 2. seviye üretim çarpanı")
	check(not fs.can_upgrade() and fs.get_prompt().contains("araştırması gerekli"), "3. seviye araştırma ister: %s" % fs.get_prompt())

	# Depo seviyesi kapasiteyi artırır.
	var ss := _site(STORAGE, "TechUpStorage", 1700)
	var st := _build(ss) as Storage
	await _frames()
	var cap1 := ResourceManager.get_capacity(Const.RES_WOOD)
	ss.interact(null)
	ss.job.add_work(ss.job.work_required)
	await _frames()
	var expected := _eco.config.capacity_for_units(Const.RES_WOOD, STORAGE.level_mult(2, &"capacity_mult"))
	check(st.level == 2 and ResourceManager.get_capacity(Const.RES_WOOD) == expected and expected > cap1, "depo 2. seviye kapasite (%d > %d)" % [expected, cap1])

	# İptal edilen geliştirme iade edilir; bina yıkılınca geliştirme iptal.
	_rich()
	var m0 := _amt(Const.RES_METAL)
	ws.interact(null)
	check(ws.is_upgrading() and _amt(Const.RES_METAL) < m0, "3. seviye geliştirme başladı")
	JobBoard.cancel(ws.job)
	check(not ws.is_upgrading() and _amt(Const.RES_METAL) == m0 and wall.level == 2, "iptal edilen geliştirme iade edilir")

	# Seviye kaydı.
	ws.interact(null)
	ws.job.add_work(1.0)
	var saved := JSON.parse_string(JSON.stringify(ws.get_save_data())) as Dictionary
	check(int(saved.get("level", 0)) == 2 and saved.has("upgrade_work"), "kayıtta seviye ve geliştirme ilerlemesi")
	ws.load_save_data(saved)
	await _frames()
	check(ws.building != null and ws.building.level == 2 and ws.is_upgrading() and is_equal_approx(ws.job.work_done, 1.0), "yüklenince seviye ve geliştirme işi döner")
	check(is_equal_approx(ws.building.health.max_health, WALL.max_health * ld.health_mult), "yüklenen duvarın canı seviyeye göre")
	ws.job.add_work(ws.job.work_required)
	check(ws.building.level == 3, "3. seviye")
	saved = JSON.parse_string(JSON.stringify(ws.get_save_data())) as Dictionary
	ws.load_save_data(saved)
	await _frames()
	check(ws.building.level == 3 and not ws.can_interact(null), "son seviyede geliştirme yok")
	var dead := ws.building
	dead.health.take_damage(999999.0, null)
	await _frames()
	check(ws.state == BuildSite.State.EMPTY, "yıkılan bina noktayı boşaltır")
	for s in [ws, fs, ss]:
		s.queue_free()
	await _frames()
	JobBoard.reset()

# --- Araştırma kaydı ---
func _test_save_load() -> void:
	_rich()
	TechManager.clear()
	_rm.rebuild_effects()
	var wall_mult := TechManager.modifier(&"wall_health")
	check(wall_mult > 1.0, "etkiler yeniden kuruldu")
	check(_rm.start(&"asker_egitimi") == false, "tamamlanan başlamaz")
	check(_rm.start(&"silah_gelistirme"), "aktif araştırma")
	_rm.current_job().add_work(7.0)
	var saved := JSON.parse_string(JSON.stringify(_rm.get_save_data())) as Dictionary
	check(saved.get("completed", []).has("gelismis_duvarlar") and saved.get("active") == "silah_gelistirme", "kayıt verisi")
	# Yeni oyun gibi: her şeyi sıfırla, sonra yükle.
	_rm.cancel()
	_rm.load_save_data({})
	TechManager.set_modifier(&"wall_health", 9.0)
	check(_rm.completed().is_empty() and _rm.active() == &"", "boş kayıt")
	_rm.load_save_data(saved)
	check(_rm.is_done(&"gelismis_duvarlar") and _rm.is_done(&"jenerator"), "tamamlananlar döner")
	check(is_equal_approx(TechManager.modifier(&"wall_health"), wall_mult), "TechManager temizlenip etkiler yeniden uygulanır")
	check(_rm.active() == &"silah_gelistirme" and is_equal_approx(_rm.active_progress(), 7.0 / _rm.get_research(&"silah_gelistirme").work_required), "aktif araştırma ilerlemesi döner")
	check(_rm.current_job() != null and is_equal_approx(_rm.current_job().work_done, 7.0), "iş kaldığı yerden açılır")
	_rm.cancel()
