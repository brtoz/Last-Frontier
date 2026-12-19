extends Node
## A4: hava görseli ve sesi, final/Denek 0 sis engeli, gizli odalar, ekipman verisi, next_wave_sides.

const SECRET_SCENE := preload("res://scenes/world/secrets/secret_room.tscn")
const REGIONS: Array[String] = ["orman", "kasaba", "askeri", "yeralti", "hastane", "sanayi", "sehir", "siginak"]
const EQUIPMENT_IDS: Array[StringName] = [&"fener", &"buyuk_canta", &"durbun", &"alet_cantasi",
	&"saglam_botlar", &"sahra_cantasi", &"gaz_maskesi", &"telsiz_yukseltici"]

class FakeUnitManager extends Node:
	var counts := {Const.ROLE_WORKER: 2}
	func get_counts() -> Dictionary:
		return counts.duplicate()

var failures := 0
var _found: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_reset_all()
	await _test_weather_visual()
	await _test_rain_sound()
	await _test_fog_block()
	_test_regions_have_secrets()
	await _test_conditions()
	await _test_reward_and_save()
	_test_equipment_data()
	await _test_next_wave_sides()
	_reset_all()
	return failures

func _reset_all() -> void:
	Weather.reset()
	Equipment.reset()
	StoryState.reset()
	DayNightManager.reset()
	ResourceManager.reset()
	TechManager.reset()
	EventBus.weather_changed.emit(Weather.current)

# --- Hava görseli ---
func _test_weather_visual() -> void:
	var host := Node2D.new()
	add_child(host)
	var wv := WeatherVisual.new()
	host.add_child(wv)
	await get_tree().process_frame
	check(not wv.is_rain_on() and not wv.is_fog_on(), "açık havada görsel kapalı")
	check(not wv.rain.visible and not wv.fog_back.visible, "açık havada çizim düğümleri gizli")
	Weather.set_current(Weather.RAIN)
	check(wv.is_rain_on(), "weather_changed(rain) yağmuru açar")
	wv.snap()
	check(wv.rain.visible and wv.rain.active_drops() > 0, "yağmur çizgileri görünür")
	check(not wv.fog_back.visible, "yağmurda sis yok")
	await get_tree().process_frame
	Weather.set_current(Weather.CLEAR)
	check(not wv.is_rain_on(), "weather_changed(clear) yağmuru kapatır")
	wv.snap()
	check(not wv.rain.visible, "yağmur gizlendi")
	Weather.set_current(Weather.FOG)
	wv.snap()
	check(wv.is_fog_on() and wv.fog_back.visible and wv.fog_front.visible, "sis açılır (arka ve ön katman)")
	await get_tree().process_frame
	Weather.block_fog = true
	await get_tree().process_frame
	wv.snap()
	check(not wv.fog_back.visible, "block_fog sis görselini kapatır")
	Weather.block_fog = false
	# Kaliteye bağlı damla sayısı; DÜŞÜK en az.
	var low := wv.rain.drop_count(int(Settings.Quality.LOW))
	var mid := wv.rain.drop_count(int(Settings.Quality.MEDIUM))
	var high := wv.rain.drop_count(int(Settings.Quality.HIGH))
	check(low < mid and mid < high and low <= 24, "damla sayısı kaliteyle artar, DÜŞÜK en az (%d/%d/%d)" % [low, mid, high])
	check(wv.fog_back.visible_layers() >= 1, "sis katmanı sayısı")
	# Gece sis daha yoğun.
	wv.fog_back.intensity = 1.0
	DayNightVisual.darkness = 0.0
	var day_d := wv.fog_back.density()
	DayNightVisual.darkness = 1.0
	check(wv.fog_back.density() > day_d, "gece sis daha yoğun")
	DayNightVisual.darkness = 0.0
	Weather.set_current(Weather.CLEAR)
	host.queue_free()
	await get_tree().process_frame

# --- Yağmur sesi ---
func _test_rain_sound() -> void:
	var ad := (load("res://scenes/systems/audio_director.tscn") as PackedScene).instantiate()
	add_child(ad)
	await get_tree().process_frame
	Weather.set_current(Weather.RAIN)
	check(AudioManager.weather_id == &"rain", "yağmurda yağmur sesi açılır")
	Weather.set_current(Weather.FOG)
	check(AudioManager.weather_id == &"", "yağmur bitince ses kapanır")
	Weather.set_current(Weather.CLEAR)
	ad.queue_free()
	await get_tree().process_frame
	AudioManager.set_weather(&"")

# --- Final ve Denek 0 gecesi sis engeli ---
func _test_fog_block() -> void:
	var sd := (load("res://scenes/systems/story_director.tscn") as PackedScene).instantiate()
	add_child(sd)
	await get_tree().process_frame
	Weather.set_current(Weather.FOG)
	Weather.set_forecast(Weather.FOG)
	check(not Weather.block_fog, "başta engel yok")
	StoryState.set_flag(&"denek0_gecesi")
	check(Weather.block_fog, "Denek 0 bayrağıyla gece gelmeden block_fog kurulur")
	check(Weather.current == Weather.CLEAR and Weather.forecast == Weather.CLEAR, "bugünkü ve yarınki sis açılır")
	EventBus.day_started.emit(DayNightManager.day)
	check(Weather.block_fog and Weather.current != Weather.FOG, "Denek 0 öldürülmeden engel sürer")
	StoryState.set_flag(&"denek0_olduruldu")
	check(not Weather.block_fog, "Denek 0 öldürülünce engel kalkar")
	StoryState.set_flag(&"final_gecesi")
	check(Weather.block_fog, "final gecesi bayrağıyla block_fog kurulur")
	StoryState.set_flag(&"final_gecesi_tamam")
	check(not Weather.block_fog, "final gecesi temizlenince engel kalkar")
	sd.queue_free()
	await get_tree().process_frame
	StoryState.reset()
	Weather.reset()

# --- Bölgelerde gizli odalar ---
func _test_regions_have_secrets() -> void:
	var rewards := {}
	var conditions := {"engineer": 0, "equipment": 0, "day": 0}
	var docs := 0
	for id in REGIONS:
		var r := (load("res://scenes/world/regions/%s.tscn" % id) as PackedScene).instantiate() as Region
		var box := r.get_node_or_null("Secrets")
		check(box != null, "%s: Secrets kapsayıcısı" % id)
		if box == null:
			r.free()
			continue
		var rooms: Array[SecretRoom] = []
		for c in box.get_children():
			if c is SecretRoom:
				rooms.append(c)
		check(rooms.size() == 1, "%s: tam bir gizli oda" % id)
		for s in rooms:
			check(s.get_region_id() == StringName(id), "%s: oda bölge kimliği" % id)
			check(s.position.x > 60.0 and s.position.x < r.width - 60.0, "%s: oda bölge içinde, kenardan uzak" % id)
			check(s.get_save_id() == "secret:%s_%s" % [id, s.secret_id], "%s: kayıt kimliği secret:<bölge>_<id>" % id)
			check(EQUIPMENT_IDS.has(s.reward_equipment), "%s: ödül bilinen bir ekipman" % id)
			check(not s.reward_resources.is_empty(), "%s: kaynak ödülü var" % id)
			rewards[s.reward_equipment] = true
			if s.document != null:
				docs += 1
				check(String(s.document.region) == id and s.document.text != "", "%s: oda belgesi bölgeye ait ve dolu" % id)
			if s.requires_engineer:
				conditions["engineer"] += 1
			if s.required_equipment != &"":
				conditions["equipment"] += 1
				check(EQUIPMENT_IDS.has(s.required_equipment) and s.required_equipment != s.reward_equipment, "%s: istenen ekipman geçerli" % id)
			if s.day_only:
				conditions["day"] += 1
			# engel ve karşılaşmalardan uzak
			for cname in ["Obstacles", "Encounters", "Caches"]:
				var cont := r.get_node_or_null(cname)
				if cont == null:
					continue
				for o in cont.get_children():
					if o is Node2D:
						check(absf((o as Node2D).position.x - s.position.x) >= 60.0, "%s: oda %s/%s'e çok yakın" % [id, cname, o.name])
		r.free()
	check(rewards.size() == 8, "8 bölgede 8 farklı ekipman (%d)" % rewards.size())
	check(docs >= 2 and docs < 8, "bazı odalarda ek belge var (%d)" % docs)
	check(conditions["engineer"] > 0 and conditions["equipment"] > 0 and conditions["day"] > 0, "mühendis, ekipman ve gündüz şartlı odalar var")
	var start := (load("res://scenes/world/regions/baslangic.tscn") as PackedScene).instantiate()
	check(start.get_node_or_null("Secrets") == null, "Başlangıç'ta gizli oda yok")
	start.free()

func _make_room(sid: String) -> SecretRoom:
	var s := SECRET_SCENE.instantiate() as SecretRoom
	s.secret_id = sid
	s.region_id = &"test_r"
	add_child(s)
	return s

# --- Açma şartları ---
func _test_conditions() -> void:
	var a := _make_room("muhendis")
	a.requires_engineer = true
	await get_tree().process_frame
	check(a.block_reason() == SecretRoom.BLOCK_ENGINEER, "mühendis yokken açılmaz")
	check(not a.try_open() and not a.opened, "mühendissiz deneme boşa")
	check(a.get_prompt().contains("mühendis"), "istem mühendis eksiğini söyler")
	var um := FakeUnitManager.new()
	um.add_to_group(Const.GROUP_UNIT_MANAGER)
	add_child(um)
	check(a.block_reason() == SecretRoom.BLOCK_ENGINEER, "mühendis olmayan yerleşim yetmez")
	um.counts[Const.ROLE_ENGINEER] = 1
	check(a.can_open(), "mühendis varsa açılır")
	um.queue_free()

	var b := _make_room("alet")
	b.required_equipment = &"alet_cantasi"
	await get_tree().process_frame
	check(b.block_reason() == SecretRoom.BLOCK_EQUIPMENT, "ekipman yokken açılmaz")
	check(b.get_prompt().contains("Alet Çantası"), "istem eksik ekipmanın adını söyler")
	Equipment.grant(&"alet_cantasi")
	check(b.can_open(), "ekipman bulununca açılır")
	Equipment.reset()

	var c := _make_room("gunduz")
	c.day_only = true
	await get_tree().process_frame
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(c.block_reason() == SecretRoom.BLOCK_NIGHT, "gece açılamaz")
	check(c.get_prompt().contains("karanlık"), "istem gece engelini söyler")
	DayNightManager.phase = DayNightManager.Phase.DAY
	check(c.can_open(), "gündüz açılır")
	for n in [a, b, c]:
		n.queue_free()
	await get_tree().process_frame

func _on_secret_found(region_id: StringName, secret_id: StringName) -> void:
	_found.append([region_id, secret_id])

# --- Ödül, tek açılış, kayıt ---
func _test_reward_and_save() -> void:
	ResourceManager.reset()
	_found.clear()
	EventBus.secret_found.connect(_on_secret_found)
	var qm := (load("res://scenes/systems/quest_manager.tscn") as PackedScene).instantiate() as QuestManager
	qm.auto_begin = false
	add_child(qm)
	var s := _make_room("odul")
	s.reward_equipment = &"durbun"
	s.reward_resources = {"metal": 4, "ammo": 3}
	s.document = load("res://data/quests/documents/gizli/avci_notu.tres") as DocumentData
	await get_tree().process_frame
	var metal0 := ResourceManager.get_amount(Const.RES_METAL)
	var ammo0 := ResourceManager.get_amount(Const.RES_AMMO)
	check(s.can_interact(null), "kapalı oda etkileşilebilir")
	s.interact(null)
	check(s.opened, "etkileşimle açılır")
	check(Equipment.has(&"durbun"), "ödül ekipmanı verildi")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal0 + 4 and ResourceManager.get_amount(Const.RES_AMMO) == ammo0 + 3, "kaynaklar doğrudan stoğa")
	check(_found.size() == 1 and _found[0][0] == &"test_r" and _found[0][1] == &"odul", "secret_found(region, id) yayıldı")
	check(qm.has_document(&"avci_notu"), "ek belge arşive girdi")
	check(not s.can_interact(null), "açılan oda etkileşime kapanır")
	check(not s.try_open(), "aynı oda iki kez açılamaz")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal0 + 4 and _found.size() == 1, "ikinci deneme ödül vermez")
	# Kayıt
	check(s.is_in_group(Const.GROUP_SAVEABLE), "oda saveable grubunda")
	check(s.get_save_id() == "secret:test_r_odul", "kayıt kimliği")
	var data: Dictionary = JSON.parse_string(JSON.stringify(s.get_save_data()))
	var s2 := _make_room("odul")
	await get_tree().process_frame
	check(not s2.opened, "yeni oda kapalı başlar")
	s2.load_save_data(data)
	check(s2.opened and not s2.can_interact(null), "kayıt geri gelince oda açık kalır")
	s2.load_save_data({})
	check(not s2.opened, "eski kayıtta (alan yok) oda kapalı")
	check(SaveManager.LOAD_ORDER.has("secret:"), "LOAD_ORDER secret: öneki")
	EventBus.secret_found.disconnect(_on_secret_found)
	s.queue_free()
	s2.queue_free()
	qm.queue_free()
	await get_tree().process_frame
	Equipment.reset()
	ResourceManager.reset()

# --- Ekipman verisi ---
func _test_equipment_data() -> void:
	Equipment._load_catalog()
	Equipment.reset()
	for id in EQUIPMENT_IDS:
		var d := Equipment.get_data(id)
		check(d != null, "ekipman verisi yüklendi: %s" % id)
		if d != null:
			check(d.display_name != "" and d.description != "", "%s: ad ve açıklama" % id)
			check(d.icon != null, "%s: ikon" % id)
	check(Equipment.catalog().size() == 8, "katalogda 8 ekipman")
	var cases := [
		[&"durbun", &"soldier_range", 1.1],
		[&"alet_cantasi", &"build_speed", 1.15],
		[&"alet_cantasi", &"repair_speed", 1.15],
		[&"sahra_cantasi", &"heal_rate", 1.25],
		[&"gaz_maskesi", &"spitter_infection", 0.5],
	]
	for cs in cases:
		check(is_equal_approx(TechManager.modifier(cs[1]), 1.0), "%s önce 1" % cs[1])
		Equipment.grant(cs[0])
		check(is_equal_approx(TechManager.modifier(cs[1]), float(cs[2])), "%s → %s ×%s" % cs)
		Equipment.reset()
	Equipment.grant(&"buyuk_canta")
	Equipment.grant(&"saglam_botlar")
	check(is_equal_approx(Equipment.bonus(&"bag_capacity"), 10.0), "Büyük Çanta: çanta +10")
	check(is_equal_approx(Equipment.bonus(&"stamina_max"), 40.0), "Sağlam Botlar: dayanıklılık +40")
	Equipment.reset()

# --- Telsiz Yükselticisi: next_wave_sides ---
func _side_counts_from_plan(wm: WaveManager, day: int, final: bool, denek0: bool) -> Array[int]:
	var plan := wm.build_plan(day, StoryState.chapter, final, denek0, 10.0)
	var c: Array[int] = [0, 0]
	for e in plan:
		c[int(e["side"]) % 2] += 1
	return c

func _test_next_wave_sides() -> void:
	var wm := (load("res://scenes/systems/wave_manager.tscn") as PackedScene).instantiate() as WaveManager
	wm.spawn_points = [Vector2(-1900, 0), Vector2(1900, 0)]
	add_child(wm)
	await get_tree().process_frame
	for day in [1, 2, 3, 5, 8, 12]:
		for ch in [1, 4, 8]:
			StoryState.chapter = ch
			var expect := _side_counts_from_plan(wm, day, false, false)
			check(wm.wave_side_counts(day, ch, false, false) == expect, "gün %d bölüm %d: yön dağılımı build_plan ile aynı" % [day, ch])
	StoryState.chapter = 1
	DayNightManager.day = 1
	var sides := wm.next_wave_sides()
	var c1 := _side_counts_from_plan(wm, 1, false, false)
	var want: Array[int] = []
	for s in [0, 1]:
		if c1[s] > 0:
			want.append(s)
	if want.size() == 2 and c1[1] > c1[0]:
		want.reverse()
	check(sides == want, "next_wave_sides gün 1: %s (beklenen %s)" % [sides, want])
	check(not sides.is_empty(), "en az bir yön")
	# Final: iki yönden.
	StoryState.set_flag(&"final_gecesi")
	var fs := wm.next_wave_sides()
	check(fs.size() == 2, "final gecesi iki yönden")
	check(wm.wave_side_counts(DayNightManager.day, StoryState.chapter, true, false) == _side_counts_from_plan(wm, DayNightManager.day, true, false), "final dağılımı build_plan ile aynı")
	StoryState.reset()
	# Bekleyen ek saldırı yönü de sayılır (ör. sağdan büyük saldırı ana yön olur).
	var base := wm.wave_side_counts(1, 1, false, false)
	wm.add_extra({"walker": base[0] + 20}, 1, 0.3)
	var es := wm.next_wave_sides()
	check(not es.is_empty() and es[0] == 1, "ek saldırı yönü ana yön olur")
	wm._pending_extra.clear()
	wm.queue_free()
	await get_tree().process_frame
	DayNightManager.reset()
