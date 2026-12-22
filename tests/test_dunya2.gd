extends Node
## P (Yeni Bölgeler ve Araç) testleri: 5 bölgenin verisi ve içeriği, özel karakterler, bayrak şartlı
## engeller, araç onarımı, yolculuk (gündüz şartı, yakıt), kayıt, test haritası bütünlüğü.

const VEHICLE := preload("res://scenes/world/vehicle/vehicle.tscn")
const BARRICADE := preload("res://scenes/world/obstacles/barricade.tscn")
const LOCKED_DOOR := preload("res://scenes/world/obstacles/locked_door.tscn")
const GATE := preload("res://scenes/world/obstacles/checkpoint_gate.tscn")
const MAP := "res://scenes/world/test_map.tscn"
const NEW_REGIONS := {
	&"hastane": {"danger": 2, "flag": &"", "style": RegionBackground.Style.HOSPITAL, "side": "right"},
	&"sanayi": {"danger": 3, "flag": &"askeri_kayitlari", "style": RegionBackground.Style.INDUSTRIAL, "side": "left"},
	&"yeralti": {"danger": 4, "flag": &"anahtar_kart", "style": RegionBackground.Style.UNDERGROUND, "side": "right"},
	&"sehir": {"danger": 5, "flag": &"yeralti_kayitlari", "style": RegionBackground.Style.CITY, "side": "left"},
	&"siginak": {"danger": 3, "flag": &"erdem_telsizi", "style": RegionBackground.Style.SHELTER, "side": "left"},
}

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_reset_all()
	await _test_region_data_and_content()
	_test_special_characters()
	await _test_flag_obstacles()
	await _test_vehicle_repair()
	await _test_vehicle_travel()
	await _test_vehicle_save()
	await _test_map()
	_reset_all()
	return failures

func _reset_all() -> void:
	RegionManager.reset()
	JobBoard.reset()
	ResourceManager.reset()
	StoryState.reset()
	TechManager.reset()
	DayNightManager.reset()

func _scene(id: StringName) -> Region:
	return (load("res://scenes/world/regions/%s.tscn" % id) as PackedScene).instantiate() as Region

func _region(id: StringName, x: float, w: float, open: bool) -> Region:
	var r := Region.new()
	r.id = id
	r.width = w
	r.unlocked_by_default = open
	r.position = Vector2(x, 0)
	add_child(r)
	return r

func _story_survivor(r: Region, sid: String) -> Survivor:
	for s in r.get_node("Survivors").get_children():
		if s is Survivor and (s as Survivor).get_survivor_id() == sid:
			return s
	return null

# --- 1. Bölge verisi ve içerik ---
func _test_region_data_and_content() -> void:
	var enc_ids := {}
	for id: StringName in NEW_REGIONS:
		var spec: Dictionary = NEW_REGIONS[id]
		var data := RegionData.for_id(id)
		check(data != null and data.id == id, "%s verisi var" % id)
		if data == null:
			continue
		check(data.danger_level == int(spec["danger"]), "%s tehlike %d (%d)" % [id, spec["danger"], data.danger_level])
		check(data.resource_multiplier >= 1.5, "%s kaynak çarpanı yüksek (%.2f)" % [id, data.resource_multiplier])
		check(data.featured_resources.size() >= 2, "%s öne çıkan kaynaklar" % id)
		check(data.unlock_hint != "", "%s açılma ipucu" % id)
		var r := _scene(id)
		check(r.id == id and not r.unlocked_by_default, "%s sahnesi kilitli başlar" % id)
		var bg := r.get_node("Background") as RegionBackground
		check(bg != null and bg.style == spec["style"], "%s arka plan stili" % id)
		check(r.get_node("Pickups").get_child_count() >= 6, "%s kaynak noktaları" % id)
		var types := {}
		for p in r.get_node("Pickups").get_children():
			types[StringName((p as ResourcePickup).resource_type)] = true
		for f in data.featured_resources:
			check(types.has(f), "%s öne çıkan kaynak %s bölgede var" % [id, f])
		check(r.get_node("Caches").get_child_count() >= 1, "%s terk edilmiş depo" % id)
		var encs := r.get_node("Encounters").get_children()
		check(encs.size() >= 2, "%s karşılaşma noktaları" % id)
		for e in encs:
			check(e is EncounterPoint, "%s karşılaşması EncounterPoint" % id)
			var eid: String = (e as EncounterPoint).encounter_id
			check(eid != "" and not enc_ids.has(eid), "karşılaşma kimliği benzersiz: %s" % eid)
			enc_ids[eid] = true
		check(r.get_node("Survivors").get_child_count() >= 1, "%s hayatta kalan" % id)
		var markers := r.get_node_or_null("StoryMarkers")
		check(markers != null and markers.get_node_or_null("DocSpot1") is Marker2D, "%s DocSpot1" % id)
		check(markers != null and markers.get_node_or_null("StorySpot1") is Marker2D, "%s StorySpot1" % id)
		# Engel: bölgeyi açar, yerleşime bakan sınırda durur, bayrak şartı.
		var obs := r.get_node("Obstacles").get_child(0) as RegionObstacle
		check(obs != null and obs.region_id == id, "%s engeli bölgeyi açar" % id)
		if obs:
			var edge := r.width if spec["side"] == "right" else 0.0
			check(absf(obs.position.x - edge) < 64.0, "%s engeli sınırda (x=%.0f)" % [id, obs.position.x])
			check(obs.required_flag == spec["flag"], "%s bayrak şartı %s" % [id, spec["flag"]])
			check(obs.required_flag == &"" or obs.locked_hint != "", "%s kilit ipucu" % id)
			check(not obs.debug_auto_clear, "%s debug_auto_clear kapalı" % id)
		# Arka plan çizilir.
		r.position = Vector2(-20000, 0)
		add_child(r)
		check(bg.layer_count() == 3, "%s arka plan 3 katman" % id)
		bg.queue_redraw()
		await get_tree().process_frame
		r.free()
	check(RegionData.for_id(&"sehir").danger_level > RegionData.for_id(&"yeralti").danger_level, "Şehir Merkezi en tehlikeli")
	var hastane := _scene(&"hastane")
	var door := hastane.get_node("Obstacles").get_child(0) as RegionObstacle
	check(door.required_role == Const.ROLE_ENGINEER and door.cost.has(&"metal") and door.work_required > 0.0, "Hastane kapısı: mühendis CLEAR + metal")
	hastane.free()
	# Mevcut bölgelere eklenen işaretler.
	for pair in [[&"kasaba", "DocSpot3"], [&"askeri", "DocSpot1"], [&"orman", "StorySpot1"]]:
		var r := _scene(pair[0])
		check(r.get_node_or_null("StoryMarkers/" + pair[1]) is Marker2D, "%s %s" % pair)
		r.free()

# --- 2. Özel karakterler ---
func _test_special_characters() -> void:
	var askeri := _scene(&"askeri")
	var kemal := _story_survivor(askeri, "kemal")
	check(kemal != null and kemal.role == Const.ROLE_ENGINEER, "Kemal Askerî'de mühendis")
	check(_story_survivor(askeri, "askeri_muhendis") == null, "eski mühendisin yerini Kemal aldı")
	askeri.free()
	var expect := [[&"hastane", "leyla", Const.ROLE_DOCTOR, true], [&"sanayi", "selim", &"", false], [&"sehir", "erdem", &"", false]]
	for e in expect:
		var r := _scene(e[0])
		var s := _story_survivor(r, e[1])
		check(s is StorySurvivor, "%s %s'de" % [e[1], e[0]])
		if s is StorySurvivor:
			if e[2] != &"":
				check(s.role == e[2], "%s rolü %s" % [e[1], e[2]])
			check((s as StorySurvivor).interact_enabled == e[3], "%s etkileşim %s" % [e[1], "açık" if e[3] else "kapalı"])
			# Yöneticisiz bile kapalı karakter etkileşmez.
			if not e[3]:
				check(not s.can_interact(null), "%s kurtarılamaz" % e[1])
		r.free()

# --- 3. Bayrak şartlı engel ---
func _test_flag_obstacles() -> void:
	_reset_all()
	var region := _region(&"p_test_flag", 3000, 1000, false)
	var obs := BARRICADE.instantiate() as RegionObstacle
	obs.region_id = &"p_test_flag"
	obs.required_flag = &"p_test_bayrak"
	obs.locked_hint = "Barikat: bayrak gerekli"
	obs.position = Vector2(3024, 0)
	add_child(obs)
	ResourceManager.add(Const.RES_WOOD, 100)
	ResourceManager.add(Const.RES_METAL, 100)
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	check(obs.is_locked(), "bayraksız kilitli")
	check(obs.can_interact(null), "kilitliyken ipucu için etkileşilebilir")
	check(obs.get_prompt() == "Barikat: bayrak gerekli", "kilitliyken ipucu: %s" % obs.get_prompt())
	obs.interact(null)
	check(obs.state == RegionObstacle.State.INTACT and obs.job == null, "bayraksız iş başlamaz")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood, "bayraksız maliyet alınmaz")
	check(JobBoard.open_jobs().is_empty(), "bayraksız panoda iş yok")
	StoryState.set_flag(&"p_test_bayrak")
	check(not obs.is_locked(), "bayrakla kilit kalkar")
	check(obs.get_prompt().begins_with(obs.action_verb), "bayrakla maliyet metni: %s" % obs.get_prompt())
	obs.interact(null)
	check(obs.state == RegionObstacle.State.CLEARING and obs.job != null, "bayrakla iş başlar")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood - int(obs.cost[&"wood"]), "bayrakla maliyet alınır")
	obs.job.add_work(obs.job.work_required)
	check(obs.is_cleared() and RegionManager.is_unlocked(&"p_test_flag"), "barikat temizlenince bölge açılır")
	obs.free()
	region.free()
	# Anahtar kartla anında açılan kapı (iş yok, maliyet yok).
	var region2 := _region(&"p_test_card", -3000, 1000, false)
	var door := LOCKED_DOOR.instantiate() as RegionObstacle
	door.region_id = &"p_test_card"
	door.required_flag = &"p_test_kart"
	door.required_role = &""
	door.cost = {}
	door.work_required = 0.0
	door.position = Vector2(-2024, 0)
	add_child(door)
	var cleared: Array = []
	var cb := func(o: Node) -> void: cleared.append(o)
	EventBus.obstacle_cleared.connect(cb)
	door.interact(null)
	check(not door.is_cleared(), "kartsız kapı açılmaz")
	StoryState.set_flag(&"p_test_kart")
	door.interact(null)
	EventBus.obstacle_cleared.disconnect(cb)
	check(door.is_cleared() and door.job == null, "kartla kapı anında açılır")
	check(RegionManager.is_unlocked(&"p_test_card") and cleared.size() == 1, "kapı bölgeyi açar, obstacle_cleared bir kez")
	var saved := door.get_save_data()
	door.free()
	region2.free()
	# Mühendis şartlı kilitli kapı: iş rolü.
	var region3 := _region(&"p_test_role", -6000, 1000, false)
	var hdoor := LOCKED_DOOR.instantiate() as RegionObstacle
	hdoor.region_id = &"p_test_role"
	hdoor.position = Vector2(-5024, 0)
	add_child(hdoor)
	ResourceManager.add(Const.RES_METAL, 50)
	check(not hdoor.is_locked(), "Hastane kapısı bayrak istemez")
	hdoor.interact(null)
	check(hdoor.job != null and hdoor.job.required_role == Const.ROLE_ENGINEER and hdoor.job.type == Job.Type.CLEAR, "Hastane kapısı mühendis CLEAR işi")
	var worker := Node.new()
	check(hdoor.job != null and not hdoor.job.accepts(worker), "rolsüz işçi kapı işini alamaz")
	worker.free()
	# Kayıt: açılmış kapı yüklenince açık.
	var door2 := GATE.instantiate() as RegionObstacle
	door2.region_id = &"p_test_role"
	door2.required_flag = &"yok_bayrak"
	add_child(door2)
	door2.load_save_data(JSON.parse_string(JSON.stringify(saved)))
	check(door2.is_cleared(), "açılmış bayraklı engel kayıttan açık döner")
	door2.free()
	hdoor.free()
	region3.free()
	_reset_all()

# --- 4. Araç onarımı ---
func _test_vehicle_repair() -> void:
	_reset_all()
	var v := VEHICLE.instantiate() as Vehicle
	add_child(v)
	await get_tree().process_frame
	check(v.is_in_group(Vehicle.GROUP) and Vehicle.find(get_tree()) == v, "Vehicle.find")
	check(v.state == Vehicle.State.BROKEN and not v.is_repaired(), "araç hurda başlar")
	check(v.get_node("Wreck").visible and not v.get_node("Drive").visible, "hurda görünür, yerleşimdeki araç gizli")
	check(is_equal_approx((v.get_node("Wreck") as Node2D).global_position.x, v.wreck_x), "hurda dünya konumunda")
	check(absf(v.parking_x) < 800.0, "araç duvarların içinde park eder")
	var wreck := v.get_node("Wreck") as VehiclePoint
	for type in v.repair_cost:
		ResourceManager.set_capacity(StringName(type), -1)
	var metal_before := ResourceManager.get_amount(Const.RES_METAL)
	if not ResourceManager.can_afford(v._typed(v.repair_cost)):
		check(wreck.get_prompt().contains("eksik"), "eksik kaynak metni: %s" % wreck.get_prompt())
		wreck.interact(null)
		check(v.job == null and v.state == Vehicle.State.BROKEN, "kaynaksız onarım başlamaz")
	ResourceManager.add(Const.RES_METAL, 100)
	ResourceManager.add(Const.RES_FUEL, 100)
	metal_before = ResourceManager.get_amount(Const.RES_METAL)
	var fuel_before := ResourceManager.get_amount(Const.RES_FUEL)
	wreck.interact(null)
	check(v.state == Vehicle.State.REPAIRING and v.job != null, "onarım işi başladı")
	check(v.job != null and v.job.type == Job.Type.BUILD and v.job.required_role == Const.ROLE_ENGINEER, "mühendis BUILD işi")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal_before - int(v.repair_cost[&"metal"]), "onarım metal harcar")
	check(ResourceManager.get_amount(Const.RES_FUEL) == fuel_before - int(v.repair_cost[&"fuel"]), "onarım yakıt harcar")
	check(not wreck.can_interact(null), "onarılırken tekrar ödeme yok")
	# İptal: iade.
	JobBoard.cancel(v.job)
	check(v.state == Vehicle.State.BROKEN and ResourceManager.get_amount(Const.RES_METAL) == metal_before, "iptalde iade")
	wreck.interact(null)
	var flags: Array = []
	var cb := func(f: StringName) -> void: flags.append(f)
	EventBus.story_flag_set.connect(cb)
	v.job.add_work(v.job.work_required)
	EventBus.story_flag_set.disconnect(cb)
	check(v.is_repaired() and v.at_home(), "onarılınca araç yerleşimde")
	check(StoryState.has_flag(&"arac_onarildi") and flags.has(&"arac_onarildi"), "arac_onarildi bayrağı kondu")
	await get_tree().process_frame
	check(not v.get_node("Wreck").visible and v.get_node("Drive").visible and not v.get_node("Selector").visible, "hurda kayboldu, araç yerleşimde, hedef tabelası gizli (R: hedef yolculuk ekranından seçilir)")
	check(not v.get_node("ReturnPoint").visible, "dönüş noktası gizli")
	v.free()
	# Bayrak dışarıdan konarsa (Q/hata ayıklama) araç hazır olur.
	StoryState.reset()
	var v2 := VEHICLE.instantiate() as Vehicle
	add_child(v2)
	v2.start_repair()
	StoryState.set_flag(&"arac_onarildi")
	check(v2.is_repaired() and v2.job == null, "dışarıdan konan bayrak aracı onarır, iş kalkar")
	check(JobBoard.open_jobs().is_empty(), "panoda onarım işi kalmadı")
	v2.free()
	# Bayrak varken doğan araç hazır başlar.
	var v3 := VEHICLE.instantiate() as Vehicle
	add_child(v3)
	check(v3.is_repaired(), "bayrak varken araç hazır başlar")
	v3.free()
	_reset_all()

# --- 5. Yolculuk ---
func _test_vehicle_travel() -> void:
	_reset_all()
	var home := _region(&"p_home", -1000, 2000, true)
	var right := _region(&"p_right", 1000, 3000, true)
	var left := _region(&"p_left", -4000, 3000, false)
	var far := _region(&"p_far", 4000, 3000, true)
	var player := CharacterBody2D.new()
	player.add_to_group(Const.GROUP_PLAYER)
	add_child(player)
	player.global_position = Vector2(0, 0)
	StoryState.set_flag(&"arac_onarildi")
	var v := VEHICLE.instantiate() as Vehicle
	add_child(v)
	await get_tree().process_frame
	ResourceManager.set_capacity(Const.RES_FUEL, -1)
	ResourceManager.spend({Const.RES_FUEL: ResourceManager.get_amount(Const.RES_FUEL)})
	check(v.is_repaired() and v.at_home(), "araç hazır, yerleşimde")
	check(v.destinations() == ([&"p_right", &"p_far"] as Array[StringName]), "hedefler: açık, yerleşim dışı, yakından uzağa %s" % [v.destinations()])
	check(v.fuel_cost(&"p_right") >= 1 and v.fuel_cost(&"p_far") > v.fuel_cost(&"p_right"), "uzak bölge daha çok yakıt (%d, %d)" % [v.fuel_cost(&"p_right"), v.fuel_cost(&"p_far")])
	# Yakıt yok.
	var drive := v.get_node("Drive") as VehiclePoint
	var selector := v.get_node("Selector") as VehiclePoint
	check(drive.can_interact(null) and drive.get_prompt().contains("eksik"), "yakıtsız prompt: %s" % drive.get_prompt())
	check(not v.travel_to(&"p_right"), "yakıtsız yolculuk yok")
	ResourceManager.add(Const.RES_FUEL, 50)
	check(not v.travel_to(&"p_left"), "kilitli bölgeye yolculuk yok")
	# Gece kapalı.
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(not v.can_travel(&"p_right") and not v.travel_to(&"p_right"), "gece yolculuk yok")
	check(drive.get_prompt() == "Araç: yalnız gündüz", "gece prompt: %s" % drive.get_prompt())
	drive.interact(null)
	check(v.at_home() and ResourceManager.get_amount(Const.RES_FUEL) == 50, "gece dokunuş bir şey yapmaz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	# Hedef seçimi: her dokunuşta sıradaki.
	check(v.selected_destination() == &"p_right", "ilk hedef en yakın")
	selector.interact(null)
	check(not selector.can_interact(null) and v.selected_destination() == &"p_right", "tabela artık etkileşimli değil (R)")
	v.select_next()
	check(v.selected_destination() == &"p_far", "select_next sıradaki hedefe geçer")
	v.select_next()
	check(v.selected_destination() == &"p_right", "liste başa döner")
	# Teknoloji çarpanı.
	var base := v.fuel_cost(&"p_far")
	TechManager.set_modifier(&"vehicle_fuel_cost", 0.5)
	check(v.fuel_cost(&"p_far") < base, "vehicle_fuel_cost çarpanı maliyeti düşürür (%d → %d)" % [base, v.fuel_cost(&"p_far")])
	TechManager.reset()
	# Yolculuk.
	var traveled: Array = []
	var cb := func(id: StringName) -> void: traveled.append(id)
	EventBus.vehicle_traveled.connect(cb)
	var cost := v.fuel_cost(&"p_right")
	check(drive.get_prompt() == "Sür: %s (%d yakıt)" % ["p_right", cost], "gündüz prompt: %s" % drive.get_prompt())
	drive.interact(null)
	check(v.location == &"p_right" and not v.at_home(), "araç p_right'ta")
	check(ResourceManager.get_amount(Const.RES_FUEL) == 50 - cost, "yakıt harcandı")
	check(right.contains_x(player.global_position.x) and absf(player.global_position.x - v.entrance_x(&"p_right")) <= 32.0, "oyuncu girişte (x=%.0f)" % player.global_position.x)
	check(traveled == [&"p_right"], "vehicle_traveled yayıldı")
	await get_tree().process_frame
	var ret := v.get_node("ReturnPoint") as VehiclePoint
	check(ret.visible and not drive.visible, "varışta dönüş noktası görünür, yerleşimdeki araç gizli")
	check(absf(ret.global_position.x - v.entrance_x(&"p_right")) < 1.0, "dönüş noktası girişte")
	check(not v.travel_to(&"p_far"), "yerleşimde değilken ikinci yolculuk yok")
	check(ret.can_interact(null) and ret.get_prompt() == "Dön: Yerleşim (%d yakıt)" % cost, "dönüş prompt: %s" % ret.get_prompt())
	# Dönüş (gece de olur: karar).
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	ret.interact(null)
	DayNightManager.phase = DayNightManager.Phase.DAY
	check(v.at_home() and ResourceManager.get_amount(Const.RES_FUEL) == 50 - cost * 2, "dönüş yakıtla")
	check(home.contains_x(player.global_position.x) and absf(player.global_position.x - v.parking_x) < 40.0, "oyuncu yerleşimde, aracın yanında (x=%.0f)" % player.global_position.x)
	check(traveled.size() == 2 and traveled[1] == Vehicle.HOME, "dönüşte vehicle_traveled(baslangic)")
	# Lider uzakta düşüp Karargâh'ta kalkınca araç da döner; yakıt gitmez.
	check(v.travel_to(&"p_right"), "yeniden gidildi")
	var fuel := ResourceManager.get_amount(Const.RES_FUEL)
	EventBus.player_revived.emit(false)
	check(v.at_home() and ResourceManager.get_amount(Const.RES_FUEL) == fuel, "lider kalkınca araç yerleşimde")
	DayNightManager.phase = DayNightManager.Phase.DAY
	# Yakıtsız dönüş olmaz.
	check(v.travel_to(&"p_far"), "uzak bölgeye gidildi")
	ResourceManager.spend({Const.RES_FUEL: ResourceManager.get_amount(Const.RES_FUEL)})
	check(not v.return_home() and ret.get_prompt().contains("eksik"), "yakıtsız dönüş yok: %s" % ret.get_prompt())
	EventBus.vehicle_traveled.disconnect(cb)
	for n in [v, player, home, right, left, far]:
		n.free()
	_reset_all()

# --- 6. Kayıt ---
func _test_vehicle_save() -> void:
	_reset_all()
	var home := _region(&"p_home", -1000, 2000, true)
	var right := _region(&"p_right", 1000, 3000, true)
	# Onarılıyor + ilerleme.
	var v := VEHICLE.instantiate() as Vehicle
	add_child(v)
	ResourceManager.set_capacity(Const.RES_METAL, -1)
	ResourceManager.set_capacity(Const.RES_FUEL, -1)
	ResourceManager.add(Const.RES_METAL, 100)
	ResourceManager.add(Const.RES_FUEL, 100)
	v.start_repair()
	v.job.add_work(10.0)
	var d1: Dictionary = JSON.parse_string(JSON.stringify(v.get_save_data()))
	check(v.get_save_id() == "vehicle", "kayıt kimliği vehicle")
	v.free()
	JobBoard.reset()
	var v2 := VEHICLE.instantiate() as Vehicle
	add_child(v2)
	v2.load_save_data(d1)
	check(v2.state == Vehicle.State.REPAIRING and v2.job != null and is_equal_approx(v2.job.work_done, 10.0), "onarım ilerlemesi kayıttan döner")
	check(JobBoard.open_jobs().size() == 1, "yüklemede tek onarım işi")
	v2.load_save_data(d1)
	check(JobBoard.open_jobs().size() == 1, "tekrar yüklemede iş çoğalmaz")
	# Hazır + uzakta.
	DayNightManager.reset()
	v2.job.add_work(v2.job.work_required)
	check(v2.travel_to(&"p_right"), "kayıt öncesi yolculuk")
	var d2: Dictionary = JSON.parse_string(JSON.stringify(v2.get_save_data()))
	v2.free()
	StoryState.reset()
	var v3 := VEHICLE.instantiate() as Vehicle
	add_child(v3)
	check(not v3.is_repaired(), "bayraksız yeni araç hurda")
	v3.load_save_data(d2)
	check(v3.is_repaired() and v3.location == &"p_right", "araç durumu ve yeri kayıttan döner")
	check(StoryState.has_flag(&"arac_onarildi"), "kayıttan hazır araç bayrağı tutarlı")
	await get_tree().process_frame
	check(v3.get_node("ReturnPoint").visible and not v3.get_node("Wreck").visible, "yüklemede dönüş noktası görünür")
	# Hurda kaydı.
	v3.load_save_data({"state": 0, "location": ""})
	check(v3.is_repaired(), "bayrak varken hurda kaydı aracı bozmaz")
	for n in [v3, home, right]:
		n.free()
	_reset_all()

# --- 7. Test haritası ---
func _test_map() -> void:
	_reset_all()
	var m: Node = (load(MAP) as PackedScene).instantiate()
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	var v := Vehicle.find(get_tree())
	check(v != null and m.is_ancestor_of(v), "haritada araç var")
	if v:
		var askeri := RegionManager.get_region(&"askeri")
		check(askeri != null and askeri.contains_x(v.wreck_x), "hurda araç Askerî'de")
		check(not v.is_repaired(), "haritada araç hurda başlar")
		check(v.destinations() == ([&"kasaba"] as Array[StringName]), "başta yalnız Kasaba hedef: %s" % [v.destinations()])
		var hfuel := v.fuel_cost(&"hastane")
		var sfuel := v.fuel_cost(&"siginak")
		check(sfuel > hfuel and hfuel > v.fuel_cost(&"kasaba"), "uzaklığa göre yakıt (Kasaba %d, Hastane %d, Sığınak %d)" % [v.fuel_cost(&"kasaba"), hfuel, sfuel])
		# Araç ve tabela inşa noktalarının üstünde değil (oyuncu en yakın etkileşimi seçer).
		for site in m.get_node("BuildSites").get_children():
			var sx := (site as Node2D).global_position.x
			check(absf(sx - v.parking_x) >= 40.0, "araç %s inşa noktasından uzak" % site.name)
			check(absf(sx - v.selector_x) >= 40.0, "tabela %s inşa noktasından uzak" % site.name)
	for id: StringName in NEW_REGIONS:
		check(not RegionManager.is_unlocked(id), "%s haritada kilitli" % id)
	# Engeller haritada bölge sınırlarında.
	var borders := {&"hastane": -4000.0, &"sanayi": 6500.0, &"yeralti": -7500.0, &"sehir": 9500.0, &"siginak": 12500.0}
	for n in get_tree().get_nodes_in_group(Const.GROUP_OBSTACLES):
		var o := n as RegionObstacle
		if o and borders.has(o.region_id):
			check(absf(o.global_position.x - float(borders[o.region_id])) < 64.0, "%s engeli sınırda (x=%.0f)" % [o.region_id, o.global_position.x])
			borders.erase(o.region_id)
	check(borders.is_empty(), "5 yeni engel haritada: eksik %s" % [borders.keys()])
	# Özel karakter kimlikleri haritada bir kez.
	var sids := {}
	for s in Survivor.all(get_tree()):
		if m.is_ancestor_of(s):
			sids[s.get_survivor_id()] = int(sids.get(s.get_survivor_id(), 0)) + 1
	for sid in ["kemal", "leyla", "selim", "erdem"]:
		check(int(sids.get(sid, 0)) == 1, "%s haritada bir kez" % sid)
	# Hastane ancak Orman açıkken ulaşılır: Hastane kapısı Orman'ın solunda.
	var orman := RegionManager.get_region(&"orman")
	var hdoor := m.get_node("Regions/Hastane/Obstacles/hastane_kapi") as RegionObstacle
	check(hdoor.global_position.x < orman.x_min() and hdoor.global_position.x > orman.x_min() - 64.0, "Hastane kapısı Orman'ın sol sınırında")
	m.queue_free()
	await get_tree().process_frame
	_reset_all()
