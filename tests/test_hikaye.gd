extends Node
## Q. Hikâye İçeriği testleri: görev zincirinin bütünlüğü (bölüm 1→10, ön şartlar, diyalog/belge/bayrak
## referansları), iki karar dalı uçtan uca, iki final sinyali ve sonsöz değişkenleri, Leyla bayrağı,
## belgelerin işaretlere yerleşmesi, StoryPoint, telsiz yayınları, yan görev bayrakları, kayıt/yükleme.

const QM_SCENE := preload("res://scenes/systems/quest_manager.tscn")
const DIRECTOR_SCENE := preload("res://scenes/systems/story_director.tscn")
const POINT_SCENE := preload("res://scenes/story/story_point.tscn")
const WAVE_SCENE := preload("res://scenes/systems/wave_manager.tscn")
const REGION_IDS: Array[String] = ["orman", "kasaba", "askeri", "hastane", "sanayi", "yeralti", "sehir", "siginak"]
const STORY_REGIONS: Array[String] = ["kasaba", "orman", "askeri", "hastane", "sanayi", "yeralti", "sehir", "siginak"]
## Görev verisi dışında konan bayraklar (kim koyar).
const EXTERNAL_FLAGS := {
	"denek0_olduruldu": "O", "final_gecesi_tamam": "O", "arac_onarildi": "P",
	"leyla_katildi": "Q/StoryDirector", "karar1_yardim": "Q/StoryDirector", "karar1_zorla": "Q/StoryDirector",
	"karar2_yayin": "Q/StoryDirector", "anahtar_kart": "Q (görev ödülü / StoryDirector)",
	"dort_asker": "Q/StoryDirector", "besinci_gece": "Q/StoryDirector", "kayipsiz_gece": "Q/StoryDirector",
	"brute_duvarsiz": "Q/StoryDirector", "duvar_onarildi": "Q/StoryDirector",
}

class FakeUnits extends Node:
	var rescued_ids: Array[String] = []
	var units: Array = []
	var counts := {}
	func get_counts() -> Dictionary:
		return counts
	func get_units(_role: StringName = &"") -> Array:
		return units.duplicate()

class FakeUnit extends Node:
	var join_index := 0

class FakeZombie extends Node:
	var stats: Resource

const ENCOUNTERS: EncounterConfig = preload("res://data/encounters/encounters.tres")
var failures := 0
var qm: QuestManager
var director: StoryDirector
var fake_units: FakeUnits
var _junk: Array[Node] = []
var _regions: Array[Region] = []
var _dialogues: Array = []
var _endings: Array = []
var _join := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	EventBus.dialogue_requested.connect(_on_dialogue)
	EventBus.story_ending_reached.connect(_on_ending)
	_test_data_integrity()
	_test_document_placement()
	_test_branch_help_broadcast()
	_test_branch_force_surrender()
	_test_epilogue_variants()
	_test_leyla_and_deaths()
	_test_director_flags()
	await _test_force_attack()
	await _test_story_point()
	_test_save_load()
	EventBus.dialogue_requested.disconnect(_on_dialogue)
	EventBus.story_ending_reached.disconnect(_on_ending)
	_teardown()
	return failures

# --- Yardımcılar ---
func _on_dialogue(d: Resource) -> void:
	_dialogues.append(d)

func _on_ending(id: StringName, title: String, epilogue: String) -> void:
	_endings.append({"id": id, "title": title, "epilogue": epilogue})

func _reset_world() -> void:
	ResourceManager.reset()
	ResourceManager.set_capacity(Const.RES_FOOD, -1)
	StoryState.reset()
	RegionManager.reset()
	GameState.reset()
	DayNightManager.reset()

func _setup(with_regions := true) -> void:
	_teardown()
	_reset_world()
	fake_units = FakeUnits.new()
	add_child(fake_units)
	fake_units.add_to_group(Const.GROUP_UNIT_MANAGER)
	# Haritadaki sıra: StoryDirector bölüm sinyaline QuestManager'dan önce bağlanır.
	director = DIRECTOR_SCENE.instantiate()
	add_child(director)
	var m: QuestManager = QM_SCENE.instantiate()
	m.auto_begin = false
	add_child(m)
	qm = m
	if with_regions:
		for i in REGION_IDS.size():
			var r := Region.new()
			r.id = StringName(REGION_IDS[i])
			r.unlocked_by_default = false
			r.position = Vector2(200000.0 + 10000.0 * i, 0)
			add_child(r)
			_regions.append(r)
	_dialogues.clear()
	_endings.clear()

func _teardown() -> void:
	for n in _junk + _regions:
		if is_instance_valid(n):
			n.free()
	_junk.clear()
	_regions.clear()
	if qm != null and is_instance_valid(qm):
		qm.remove_from_group(QuestManager.GROUP)
		qm.remove_from_group(Const.GROUP_SAVEABLE)
		qm.free()
	qm = null
	if director != null and is_instance_valid(director):
		director.remove_from_group(StoryDirector.GROUP)
		director.remove_from_group(Const.GROUP_SAVEABLE)
		director.free()
	director = null
	if fake_units != null and is_instance_valid(fake_units):
		for u in fake_units.units:
			if is_instance_valid(u):
				u.free()
		fake_units.remove_from_group(Const.GROUP_UNIT_MANAGER)
		fake_units.free()
	fake_units = null
	RegionManager.reset()

func _make_building(id: String) -> Building:
	var b := Building.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	b.add_child(hc)
	var d := BuildingData.new()
	d.id = id
	d.max_health = 10.0
	b.setup(d, null)
	add_child(b)
	_junk.append(b)
	return b

func _region_node(id: String) -> Region:
	var r := Region.new()
	r.id = StringName(id)
	_junk.append(r)
	return r

func _rescue(survivor_id: String) -> FakeUnit:
	var u := FakeUnit.new()
	u.join_index = _join
	_join += 1
	add_child(u)
	fake_units.units.append(u)
	fake_units.rescued_ids.append(survivor_id)
	EventBus.survivor_rescued.emit(u)
	return u

func _kill(type_id: String) -> void:
	var z := FakeZombie.new()
	var st := ZombieStats.new()
	st.id = type_id
	z.stats = st
	EventBus.zombie_died.emit(z)
	z.free()

## Etkin görevin hedeflerini sırayla sağlar. choice: dialogue_choice hedeflerinde seçilecek seçenek.
func _finish(quest_id: StringName, choice := 0) -> void:
	var guard := 0
	while qm.is_active(quest_id) and guard < 20:
		guard += 1
		var obj := qm.current_objective(quest_id)
		if obj == null:
			break
		match StringName(obj.type):
			QuestObjective.BUILD:
				for i in obj.amount:
					EventBus.building_completed.emit(_make_building(obj.target))
			QuestObjective.UPGRADE:
				var b := _make_building(obj.target)
				b.level = obj.level
				EventBus.building_upgraded.emit(b, obj.level)
			QuestObjective.SURVIVE_NIGHTS:
				for i in obj.amount:
					EventBus.day_started.emit(DayNightManager.day + 1 + i)
			QuestObjective.ROLE:
				var um := UnitManager.new()
				um.spawn_start_units = false
				add_child(um)
				for i in obj.amount:
					um.spawn_unit(StringName(obj.target), Vector2.ZERO)
				for u: Unit in um.get_units():
					u.free()
				um.free()
			QuestObjective.REACH_REGION:
				EventBus.region_entered.emit(_region_node(obj.target))
			QuestObjective.UNLOCK_REGION:
				RegionManager.unlock(StringName(obj.target))
			QuestObjective.RESCUE:
				_rescue(obj.target)
			QuestObjective.FIND_DOCUMENT:
				check(qm.get_document(StringName(obj.target)) != null, "belge verisi var: " + obj.target)
				qm.add_document(qm.get_document(StringName(obj.target)))
			QuestObjective.FLAG:
				StoryState.set_flag(StringName(obj.target))
			QuestObjective.KILL:
				for i in obj.amount:
					_kill(obj.target if obj.target != "" else "walker")
			QuestObjective.RESEARCH:
				EventBus.research_completed.emit(StringName(obj.target))
			QuestObjective.COLLECT:
				ResourceManager.add(StringName(obj.target), obj.amount)
			QuestObjective.DIALOGUE_CHOICE:
				EventBus.dialogue_finished.emit(obj.dialogue_id(), choice)
	check(qm.is_completed(quest_id), "görev tamamlanır: " + String(quest_id))

func _dialogue_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for d in _dialogues:
		out.append((d as DialogueData).id)
	return out

# --- 1. Verinin bütünlüğü ---
func _test_data_integrity() -> void:
	_setup(false)
	var quests := qm.all_quests()
	var ids := {}
	for q in quests:
		ids[String(q.id)] = q
	# Her bölümün ana görevi var; set_chapter 1→10 kesintisiz.
	for ch in range(1, 11):
		var has_main := false
		var advances := false
		for q in quests:
			if q.is_main and q.chapter == ch:
				has_main = true
				if q.set_chapter == ch + 1:
					advances = true
		check(has_main, "bölüm %d ana görevi var" % ch)
		if ch < 10:
			check(advances, "bölüm %d → %d geçişi (set_chapter)" % [ch, ch + 1])
	for q in quests:
		if q.is_main and q.set_chapter > 0:
			check(q.set_chapter == q.chapter + 1, "%s bölümü bir ileri taşır" % q.id)
	# Bayrak üreticileri: ödül bayrakları + StoryPoint bayrakları + dış sistemler.
	var produced := {}
	for q in quests:
		for f in q.reward_flags:
			produced[String(f)] = true
	for f in _story_point_flags():
		produced[f] = true
	for f in EXTERNAL_FLAGS:
		produced[f] = true
	var survivors := _survivor_ids()
	for q in quests:
		check(q.title != "" and q.description != "" and not q.description.begins_with("(Yer tutucu)"), "%s başlık/açıklama" % q.id)
		check(not q.objectives.is_empty(), "%s hedefi var" % q.id)
		for pq in q.prerequisite_quests:
			check(ids.has(String(pq)), "%s ön şart görevi var: %s" % [q.id, pq])
		for pf in q.prerequisite_flags:
			check(produced.has(String(pf)), "%s ön şart bayrağını biri koyar: %s" % [q.id, pf])
		for sd in [q.start_dialogue, q.complete_dialogue]:
			if sd != null:
				check(sd.id != &"" and not sd.lines.is_empty(), "%s diyaloğu dolu" % q.id)
				for line in sd.lines:
					check(not String(line.get("text", "")).begins_with("(Yer tutucu)"), "%s yer tutucu metin kalmadı" % sd.id)
		for obj in q.objectives:
			check(obj.description != "", "%s hedef metni" % q.id)
			match StringName(obj.type):
				QuestObjective.FIND_DOCUMENT:
					check(qm.get_document(StringName(obj.target)) != null, "%s belgesi var: %s" % [q.id, obj.target])
				QuestObjective.FLAG:
					check(produced.has(obj.target), "%s bayrağını biri koyar: %s" % [q.id, obj.target])
				QuestObjective.RESCUE:
					check(obj.target == "" or survivors.has(obj.target), "%s kurtarılacak kişi haritada: %s" % [q.id, obj.target])
				QuestObjective.UNLOCK_REGION, QuestObjective.REACH_REGION:
					check(REGION_IDS.has(obj.target) or obj.target == "baslangic", "%s bölge kimliği: %s" % [q.id, obj.target])
				QuestObjective.DIALOGUE_CHOICE:
					check(obj.dialogue != null and obj.dialogue.choices.size() == 2 and obj.choice_values.size() == 2, "%s karar diyaloğu 2 seçenekli" % q.id)
			if obj.dialogue != null:
				check(not obj.dialogue.lines.is_empty(), "%s hedef diyaloğu dolu" % q.id)
	# Kararlar ve MIMARI bayrakları.
	var k1 := ids.get("bolum7_buyuk_topluluk") as QuestData
	var k2 := ids.get("bolum10_son_sinir") as QuestData
	check(k1 != null and k1.objectives.back().choice_key == "choice_1" and Array(k1.objectives.back().choice_values) == ["help", "force"], "Karar 1 = choice_1 help|force")
	check(k2 != null and k2.objectives.back().choice_key == "choice_2" and Array(k2.objectives.back().choice_values) == ["broadcast", "surrender"], "Karar 2 = choice_2 broadcast|surrender")
	for f in ["askeri_kayitlari", "anahtar_kart", "yeralti_kayitlari", "erdem_telsizi", "denek0_gecesi"]:
		check(produced.has(f), "MIMARI bayrağı konuyor: " + f)
	check(produced.has("askeri_kayitlari") and (ids["bolum5_askeri_bolge"] as QuestData).reward_flags.has("askeri_kayitlari"), "askeri_kayitlari Bölüm 5'te")
	check((ids["bolum8_yeralti"] as QuestData).reward_flags.has("yeralti_kayitlari") and (ids["bolum8_yeralti"] as QuestData).reward_flags.has("denek0_gecesi"), "yeralti_kayitlari + denek0_gecesi Bölüm 8'de")
	check((ids["bolum9_gercek"] as QuestData).reward_flags.has("erdem_telsizi"), "erdem_telsizi Bölüm 9'da")
	# Yan görevler: en az 5 HIKAYE örneği + özel karakterler.
	var side := 0
	for q in quests:
		if not q.is_main:
			side += 1
	check(side >= 10, "en az 10 yan görev (%d)" % side)
	for sid in ["yan_kis_hazirligi", "yan_eczaci", "yan_gozetleme_kulesi", "yan_duvar_onarimi", "yan_kayipsiz_gece", "yan_brute", "yan_atlas_gunlugu",
			"yan_kemal_arac", "yan_leyla_ilac", "yan_selim_fabrika", "yan_erdem_tukurenler"]:
		check(ids.has(sid), "yan görev var: " + sid)
	var kis := ids["yan_kis_hazirligi"] as QuestData
	check(kis.prerequisite_quests.has("bolum3_buyuk_saldiri") and kis.objectives[0].type == "upgrade", "Kış Hazırlığı başlar başlamaz bitmez (Bölüm 3 sonrası, önce depo geliştirme)")
	# Telsiz yayınları her bölüm için.
	for ch in range(2, 11):
		var b := director.broadcast(ch)
		check(b != null and not b.lines.is_empty() and String(b.lines[0].speaker) == "Telsiz", "bölüm %d telsiz yayını" % ch)
	# Sonsöz verisi dolu.
	var e := director.epilogue
	check(e != null and e.intro_yeni_safak != "" and e.intro_kapali_kapilar != "" and e.kemal_dead != "" and e.leyla_alive_kapali_kapilar != "", "sonsöz verisi dolu")

func _story_point_flags() -> Array[String]:
	var out: Array[String] = []
	for region in STORY_REGIONS:
		var root := (load("res://scenes/world/regions/%s.tscn" % region) as PackedScene).instantiate()
		for n in _all_children(root):
			if n is StoryPoint and (n as StoryPoint).set_flag != "":
				out.append((n as StoryPoint).set_flag)
		root.free()
	return out

func _survivor_ids() -> Array[String]:
	var out: Array[String] = []
	for region in ["baslangic"] + STORY_REGIONS:
		var root := (load("res://scenes/world/regions/%s.tscn" % region) as PackedScene).instantiate()
		for n in _all_children(root):
			if n is Survivor:
				out.append((n as Survivor).survivor_id)
		root.free()
	return out

func _all_children(n: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all_children(c))
	return out

# --- 2. Belgeler işaretlere yerleşti ---
func _test_document_placement() -> void:
	var placed := {}
	for region in STORY_REGIONS:
		var root := (load("res://scenes/world/regions/%s.tscn" % region) as PackedScene).instantiate()
		var markers := root.get_node_or_null("StoryMarkers")
		check(markers != null, region + " StoryMarkers var")
		for n in _all_children(root):
			var doc: DocumentData = null
			if n is DocumentPickup:
				doc = (n as DocumentPickup).document
			elif n is StoryPoint:
				doc = (n as StoryPoint).document
			if doc != null:
				check(markers != null and markers.is_ancestor_of(n), "%s belgesi StoryMarkers altında" % doc.id)
				check(n.get_parent() is Marker2D, "%s belgesi bir işaretin üzerinde" % doc.id)
				check(not placed.has(doc.id), "%s belgesi bir kez yerleşir" % doc.id)
				placed[doc.id] = region
				check(String(doc.region) == region, "%s belgesinin bölgesi %s" % [doc.id, region])
				var x: float = (n.get_parent() as Node2D).position.x + (n as Node2D).position.x
				check(x > 0.0 and x < (root as Region).width, "%s belgesi bölgenin içinde: %.0f" % [doc.id, x])
				# Ana görev Kasaba'da buraya tek başına yollar: okurken karşılaşma zombileri sataşmasın.
				if region == "kasaba":
					for e: Node2D in root.get_node("Encounters").get_children():
						check(absf(e.position.x - x) > ENCOUNTERS.aggro_range + ENCOUNTERS.wander_radius, "%s belgesi %s zombilerinin uzağında" % [doc.id, e.name])
		root.free()
	# Başlangıç belgesi test haritasındaki Story kapsayıcısında.
	var map := (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	var story := map.get_node_or_null("Story")
	check(story != null, "test_map Story kapsayıcısı")
	if story:
		for n in _all_children(story):
			if n is DocumentPickup and (n as DocumentPickup).document:
				placed[(n as DocumentPickup).document.id] = "baslangic"
				var x := (n as Node2D).position.x
				check(x > -1000.0 and x < 1000.0, "Başlangıç belgesi Başlangıç bölgesinde")
	check(map.get_node_or_null("Systems/StoryDirector") is StoryDirector, "test_map → Systems/StoryDirector")
	map.free()
	# Her belge verisi bir yere yerleşti; Bölüm 4 belgeleri Kasaba'da, günlüğün 5 parçası 5 bölgede.
	var all_docs := DirAccess.get_files_at("res://data/quests/documents")
	var count := 0
	for f in all_docs:
		var fname := f.trim_suffix(".remap")
		if not fname.ends_with(".tres"):
			continue
		count += 1
		var d := load("res://data/quests/documents/" + fname) as DocumentData
		check(d != null and placed.has(d.id), "belge haritada: " + fname)
		check(d != null and d.title != "" and d.text.length() > 40, "belge metni dolu: " + fname)
	check(count >= 15, "en az 15 belge (%d)" % count)
	for id in ["atlas_logosu", "karantina_emri", "kasaba_tahliye_listesi"]:
		check(placed.get(StringName(id), "") == "kasaba", id + " Kasaba'da")
	check(placed.get(&"komutanlik_kayitlari", "") == "askeri", "komutanlık kayıtları Askerî'de")
	check(placed.get(&"sinir7_dosyasi", "") == "hastane", "SINIR-7 dosyası Hastane'de")
	check(placed.get(&"laboratuvar_kayitlari", "") == "yeralti", "laboratuvar kayıtları Yer Altı'nda")
	var diary_regions := {}
	for i in range(1, 6):
		var r: String = placed.get(StringName("atlas_gunlugu_%d" % i), "")
		check(r != "", "günlük %d/5 yerleşti" % i)
		diary_regions[r] = true
	check(diary_regions.size() == 5, "günlüğün 5 parçası 5 ayrı bölgede")

# --- 3. Dal: yardım + yayın ---
func _main_chain_to_7() -> void:
	qm.begin()
	check(StoryState.chapter == 1, "hikâye bölüm 1'de başlar")
	check(_dialogue_ids() == ([&"bolum1_baslangic"] as Array[StringName]), "açılışta tek diyalog: %s" % str(_dialogue_ids()))
	check(qm.is_active(&"bolum1_ilk_siginak"), "Bölüm 1 başlar")
	check(not qm.is_active(&"yan_kis_hazirligi"), "Kış Hazırlığı başta etkin değil")
	var chain: Array[StringName] = [&"bolum1_ilk_siginak", &"bolum2_hayatta_kalanlar", &"bolum3_buyuk_saldiri",
		&"bolum4_kasabanin_sirlari", &"bolum5_askeri_bolge", &"bolum6_ipuclari"]
	for i in chain.size():
		check(qm.is_active(chain[i]), "%s etkin" % chain[i])
		check(StoryState.chapter == i + 1, "%s sırasında bölüm %d" % [chain[i], i + 1])
		_finish(chain[i])
		check(StoryState.chapter == i + 2, "%s sonrası bölüm %d" % [chain[i], i + 2])
		check(_dialogue_ids().has(StringName("telsiz_bolum%d" % (i + 2))), "bölüm %d telsiz yayını" % (i + 2))
	check(StoryState.has_flag(&"askeri_kayitlari"), "Bölüm 5: askeri_kayitlari")
	check(StoryState.has_flag(&"leyla_katildi"), "Bölüm 6: Leyla kurtarılınca leyla_katildi")
	check(_dialogue_ids().has(&"kemal_tanisma") and _dialogue_ids().has(&"leyla_tanisma"), "Kemal ve Leyla tanışma diyalogları")
	var seq := _dialogue_ids()
	check(seq.find(&"bolum1_bitis") < seq.find(&"telsiz_bolum2") and seq.find(&"telsiz_bolum2") < seq.find(&"bolum2_baslangic"),
		"sıra: bölüm bitişi → telsiz yayını → yeni bölüm başlangıcı")
	check(qm.is_active(&"yan_kis_hazirligi"), "Kış Hazırlığı Bölüm 3 sonrası etkin")
	ResourceManager.add(Const.RES_FOOD, 100)
	check(qm.is_active(&"yan_kis_hazirligi"), "Kış Hazırlığı yalnız yiyecekle bitmez (önce depo geliştirme)")
	check(qm.is_active(&"bolum7_buyuk_topluluk"), "Bölüm 7 başlar")

func _chain_8_to_10() -> void:
	check(StoryState.chapter == 8 and qm.is_active(&"bolum8_yeralti"), "Bölüm 8 başlar")
	_finish(&"bolum8_yeralti")
	check(StoryState.has_flag(&"yeralti_kayitlari") and StoryState.has_flag(&"denek0_gecesi"), "Bölüm 8: yeralti_kayitlari, denek0_gecesi")
	check(qm.is_active(&"yan_denek0"), "Denek 0 yan görevi açılır")
	check(StoryState.chapter == 9 and qm.is_active(&"bolum9_gercek"), "Bölüm 9 başlar")
	_finish(&"bolum9_gercek")
	check(StoryState.has_flag(&"erdem_telsizi"), "Bölüm 9: erdem_telsizi")
	check(StoryState.chapter == 10 and qm.is_active(&"bolum10_son_sinir"), "Bölüm 10 başlar")

func _test_branch_help_broadcast() -> void:
	_setup()
	_main_chain_to_7()
	_finish(&"bolum7_buyuk_topluluk", 0)
	check(StoryState.get_choice(&"choice_1") == &"help", "Karar 1 = help")
	check(StoryState.has_flag(&"karar1_yardim") and not StoryState.has_flag(&"karar1_zorla"), "yardım bayrağı")
	check(not StoryState.has_flag(&"anahtar_kart"), "yardımda kart hemen verilmez")
	check(qm.is_active(&"bolum7_yardim") and not qm.is_active(&"bolum7_zorla"), "yardım görevi açılır")
	check(not StoryState.has_flag(&"sanayi_saldirisi"), "yardımda ek saldırı yok")
	_finish(&"bolum7_yardim")
	check(StoryState.has_flag(&"anahtar_kart") and StoryState.has_flag(&"selim_muttefik"), "yardım sonunda kart + Selim müttefik")
	check(qm.is_active(&"yan_selim_fabrika"), "Selim'in yan görevi açılır")
	_chain_8_to_10()
	_finish(&"bolum10_son_sinir", 0)
	check(StoryState.get_choice(&"choice_2") == &"broadcast", "Karar 2 = broadcast")
	check(StoryState.has_flag(&"final_gecesi") and StoryState.has_flag(&"karar2_yayin"), "yayın: final_gecesi")
	check(_endings.is_empty(), "final gecesi bitmeden final yok")
	check(qm.is_active(&"bolum10_final_gecesi"), "son gece görevi açılır")
	StoryState.set_flag(&"final_gecesi_tamam")
	check(_endings.size() == 1 and _endings[0].id == StoryDirector.ENDING_NEW_DAWN, "final_gecesi_tamam → yeni_safak")
	if _endings.size() == 1:
		check(_endings[0].title == "Yeni Şafak", "final başlığı Yeni Şafak")
		var ep: String = _endings[0].epilogue
		check(ep.contains(director.epilogue.choice1_help_yeni_safak), "sonsöz: Karar 1 yardım")
		check(ep.contains(director.epilogue.kemal_alive) and ep.contains(director.epilogue.leyla_alive_yeni_safak), "sonsöz: Kemal ve Leyla yaşıyor")
	check(qm.is_completed(&"bolum10_final_gecesi"), "son gece görevi tamam")
	StoryState.set_flag(&"final_gecesi_tamam")
	director.reach_ending(StoryDirector.ENDING_NEW_DAWN)
	check(_endings.size() == 1, "final bir kez yayılır")

# --- 4. Dal: zor + teslim ---
func _test_branch_force_surrender() -> void:
	_setup()
	_main_chain_to_7()
	_finish(&"bolum7_buyuk_topluluk", 1)
	check(StoryState.get_choice(&"choice_1") == &"force", "Karar 1 = force")
	check(StoryState.has_flag(&"karar1_zorla") and StoryState.has_flag(&"anahtar_kart"), "zorla: kart hemen")
	check(StoryState.has_flag(&"sanayi_saldirisi"), "zorla: o gece ek saldırı istenir")
	check(qm.is_active(&"bolum7_zorla") and not qm.is_active(&"bolum7_yardim"), "zorla görevi açılır")
	check(StoryState.chapter == 7 and not qm.is_active(&"bolum8_yeralti"), "Bölüm 8 misilleme gecesinden önce başlamaz")
	_finish(&"bolum7_zorla")
	check(not qm.is_active(&"yan_selim_fabrika") and not qm.is_completed(&"yan_selim_fabrika"), "zorla dalında Selim yan görevi yok")
	_chain_8_to_10()
	_finish(&"bolum10_son_sinir", 1)
	check(StoryState.get_choice(&"choice_2") == &"surrender", "Karar 2 = surrender")
	check(not StoryState.has_flag(&"final_gecesi"), "teslimde son savunma yok")
	check(not qm.is_active(&"bolum10_final_gecesi"), "teslimde son gece görevi yok")
	check(_endings.size() == 1 and _endings[0].id == StoryDirector.ENDING_CLOSED_DOORS, "teslim → kapali_kapilar")
	check(_dialogue_ids().has(&"final_teslim"), "teslim diyaloğu")
	if _endings.size() == 1:
		check(_endings[0].title == "Kapalı Kapılar", "final başlığı Kapalı Kapılar")
		check(String(_endings[0].epilogue).contains(director.epilogue.choice1_force_kapali_kapilar), "sonsöz: Karar 1 zor")

# --- 5. Sonsöz değişkenleri ---
func _test_epilogue_variants() -> void:
	_setup(false)
	var e := director.epilogue
	GameState.stats.rescued = 2
	var t := director.epilogue_text(StoryDirector.ENDING_NEW_DAWN)
	check(t.contains(e.rescued_few.replace("%d", "2")), "az kurtarılan metni ve sayı")
	check(t.contains(e.kemal_missing) and t.contains(e.leyla_missing), "kurtarılmayan Kemal/Leyla metni")
	check(t.contains(e.intro_yeni_safak) and t.contains(e.outro_yeni_safak), "Yeni Şafak giriş/kapanış")
	GameState.stats.rescued = 8
	check(director.epilogue_text(StoryDirector.ENDING_NEW_DAWN).contains(e.rescued_mid.replace("%d", "8")), "orta kurtarılan metni")
	GameState.stats.rescued = 15
	check(director.epilogue_text(StoryDirector.ENDING_CLOSED_DOORS).contains(e.rescued_many.replace("%d", "15")), "çok kurtarılan metni")
	_rescue("kemal")
	_rescue("leyla")
	StoryState.set_flag(&"kemal_oldu")
	StoryState.set_choice(&"choice_1", &"force")
	t = director.epilogue_text(StoryDirector.ENDING_CLOSED_DOORS)
	check(t.contains(e.kemal_dead), "ölen Kemal metni")
	check(t.contains(e.leyla_alive_kapali_kapilar), "yaşayan Leyla (Kapalı Kapılar) metni")
	check(t.contains(e.choice1_force_kapali_kapilar) and not t.contains(e.choice1_help_kapali_kapilar), "Karar 1 zor metni")
	check(t.contains(e.intro_kapali_kapilar) and not t.contains(e.intro_yeni_safak), "Kapalı Kapılar girişi")
	check(not t.contains("%d"), "sonsözde biçim işareti kalmaz")

# --- 6. Leyla ve ölümler ---
func _test_leyla_and_deaths() -> void:
	_setup(false)
	_rescue("hastane_isci_1")
	check(not StoryState.has_flag(&"leyla_katildi"), "başkası kurtarılınca leyla_katildi yok")
	var leyla := _rescue("leyla")
	check(StoryState.has_flag(&"leyla_katildi"), "Leyla kurtarılınca leyla_katildi")
	check(director.character_status("leyla") == &"alive", "Leyla yaşıyor")
	check(director.tracked_unit("leyla") == leyla, "Leyla'nın birliği izleniyor")
	var kemal := _rescue("kemal")
	EventBus.unit_died.emit(leyla)
	check(StoryState.has_flag(&"leyla_oldu") and director.character_status("leyla") == &"dead", "Leyla ölünce leyla_oldu")
	check(director.character_status("kemal") == &"alive" and not StoryState.has_flag(&"kemal_oldu"), "Kemal yaşıyor")
	check(director.tracked_unit("kemal") == kemal, "Kemal'in birliği izleniyor")
	check(director.character_status("selim") == &"missing", "kurtarılmayan karakter 'missing'")
	# Kayıttan sonra (bayrak yok, kurtarılmış): StoryDirector bayrağı tamamlar.
	StoryState.clear_flag(&"leyla_katildi")
	director.load_save_data({})
	check(StoryState.has_flag(&"leyla_katildi"), "yüklemede Leyla kurtarılmışsa leyla_katildi")

# --- 7. Bölüm/yan görev bayrakları ---
func _test_director_flags() -> void:
	_setup(false)
	qm.begin()
	EventBus.population_changed.emit({Const.ROLE_SOLDIER: 3})
	check(not StoryState.has_flag(&"dort_asker"), "3 asker yetmez")
	EventBus.population_changed.emit({Const.ROLE_SOLDIER: 4, Const.ROLE_WORKER: 1})
	check(StoryState.has_flag(&"dort_asker"), "4 asker: dort_asker")
	EventBus.day_started.emit(5)
	check(not StoryState.has_flag(&"besinci_gece"), "5. gün sabahı: büyük gece henüz değil")
	EventBus.day_started.emit(6)
	check(StoryState.has_flag(&"besinci_gece"), "5. gece atlatılınca besinci_gece")
	# Kayıpsız gece ve Brute yalnız ilgili yan görev etkinken sayılır.
	EventBus.night_started.emit(6)
	EventBus.day_started.emit(7)
	check(not StoryState.has_flag(&"kayipsiz_gece"), "yan görev yokken kayipsiz_gece konmaz")
	qm.register(_side(&"yan_kayipsiz_gece", "kayipsiz_gece"))
	qm.register(_side(&"yan_brute", "brute_duvarsiz"))
	qm.start(&"yan_kayipsiz_gece")
	qm.start(&"yan_brute")
	EventBus.night_started.emit(7)
	EventBus.building_destroyed.emit(_make_building("farm"))
	EventBus.day_started.emit(8)
	check(not StoryState.has_flag(&"kayipsiz_gece"), "bina kaybedilen gece sayılmaz")
	EventBus.night_started.emit(8)
	var wall := _make_building("wall")
	EventBus.building_destroyed.emit(wall)
	_kill("brute")
	check(not StoryState.has_flag(&"brute_duvarsiz"), "duvar kaybedildikten sonra Brute sayılmaz")
	EventBus.day_started.emit(9)
	EventBus.night_started.emit(9)
	_kill("walker")
	check(not StoryState.has_flag(&"brute_duvarsiz"), "Walker sayılmaz")
	_kill("brute")
	check(StoryState.has_flag(&"brute_duvarsiz"), "duvar kaybetmeden Brute: brute_duvarsiz")
	EventBus.day_started.emit(10)
	check(StoryState.has_flag(&"kayipsiz_gece"), "kayıpsız gece: kayipsiz_gece")
	check(qm.is_completed(&"yan_kayipsiz_gece") and qm.is_completed(&"yan_brute"), "yan görevler biter")
	# Duvar onarımı: hasar alıp tam cana dönen duvar.
	qm.register(_side(&"yan_duvar_onarimi", "duvar_onarildi"))
	qm.start(&"yan_duvar_onarimi")
	var w2 := _make_building("wall")
	var hc := HealthComponent.of(w2)
	hc.set_health(hc.max_health * 0.5)
	director._check_walls()
	check(not StoryState.has_flag(&"duvar_onarildi"), "hasarlı duvar henüz onarılmadı")
	hc.set_health(hc.max_health)
	director._check_walls()
	check(StoryState.has_flag(&"duvar_onarildi"), "tam cana dönen duvar: duvar_onarildi")

func _side(id: StringName, flag: String) -> QuestData:
	var q := QuestData.new()
	q.id = id
	q.title = String(id)
	q.objectives.append(QuestObjective.make(QuestObjective.FLAG, flag))
	return q

# --- 8. Karar 1 = force ek saldırısı ---
func _test_force_attack() -> void:
	_setup(false)
	var wm: WaveManager = WAVE_SCENE.instantiate()
	wm.spawn_points = [Vector2(-1900, 0), Vector2(1900, 0)]
	add_child(wm)
	_junk.append(wm)
	wm.set_process(false)
	StoryState.set_chapter(7)
	director.apply_choice_1(&"force")
	EventBus.night_started.emit(9)
	await get_tree().process_frame
	var extra := 0
	for k in director.force_attack:
		extra += int(director.force_attack[k])
	var base := wm.wave_size_for_day(9)
	check(wm.plan.size() == base + extra, "ek saldırı plana eklendi (%d + %d = %d)" % [base, extra, wm.plan.size()])
	var right_brutes := 0
	for e in wm.plan:
		if int(e["side"]) == director.force_attack_side and (e["stats"] as ZombieStats).id == "brute":
			right_brutes += 1
	check(right_brutes >= int(director.force_attack.get("brute", 0)), "ek saldırı Sanayi (sağ) yönünden")
	var sorted := true
	for i in range(1, wm.plan.size()):
		if float(wm.plan[i]["time"]) < float(wm.plan[i - 1]["time"]):
			sorted = false
	check(sorted, "plan zamana göre sıralı kalır")
	check(StoryState.has_flag(&"sanayi_saldirisi_yapildi"), "ek saldırı bir kez")
	EventBus.night_started.emit(10)
	await get_tree().process_frame
	check(wm.plan.size() == wm.wave_size_for_day(10), "ertesi gece ek saldırı yok")
	wm.plan.clear()
	wm.wave_active = false

# --- 9. StoryPoint ---
func _test_story_point() -> void:
	_setup(false)
	var p: StoryPoint = POINT_SCENE.instantiate()
	p.verb = "Çalıştır"
	p.title = "Jeneratör"
	p.required_flags = PackedStringArray(["anahtar_kart"])
	p.cost = {"fuel": 4}
	p.set_flag = "jenerator_calisti"
	p.dialogue = DialogueData.make(&"t_jen", [["", "Uğultu."]])
	p.document = load("res://data/quests/documents/laboratuvar_kayitlari.tres")
	add_child(p)
	_junk.append(p)
	await get_tree().process_frame
	check(not p.visible and not p.can_interact(null), "bayraksız nokta gizli ve kapalı")
	StoryState.set_flag(&"anahtar_kart")
	check(p.visible, "bayrakla nokta görünür")
	check(p.can_interact(null) and not p.can_afford() and p.get_prompt().contains("yetersiz"), "yakıtsızken hedeflenir, istem 'yetersiz'")
	p.interact(null)
	check(not StoryState.has_flag(&"jenerator_calisti") and not qm.has_document(&"laboratuvar_kayitlari"), "yakıtsız etkileşim bir şey yapmaz")
	check(p.get_prompt().begins_with("Çalıştır: Jeneratör"), "istem metni")
	ResourceManager.add(Const.RES_FUEL, 5)
	check(p.can_afford(), "yakıtla bedel ödenebilir")
	_dialogues.clear()
	p.interact(null)
	check(ResourceManager.get_amount(Const.RES_FUEL) == 1, "bedel harcanır")
	check(StoryState.has_flag(&"jenerator_calisti"), "bayrak konur")
	check(qm.has_document(&"laboratuvar_kayitlari"), "belge arşive eklenir")
	check(_dialogue_ids().has(&"t_jen"), "diyalog istenir")
	check(not p.visible and not p.can_interact(null), "yapılınca gizlenir")
	# Revir: istemi yok, yakınından geçen yaralı lider iyileşir, yine iyileştirir.
	var camp := _infirmary()
	check(camp != null and camp.heal_radius > 0.0, "Selim'in kampında revir var")
	if camp != null:
		_junk.append(camp)
		StoryState.clear_flag(&"selim_tanisildi")
		add_child(camp)
		var leader := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		_junk.append(leader)
		add_child(leader)
		camp.global_position = leader.global_position + Vector2(camp.heal_radius - 5.0, 0)
		leader.health.set_health(10.0)
		camp._physics_process(0.1)
		check(is_equal_approx(leader.health.health, 10.0), "yardımdan önce revir kapalı")
		StoryState.set_flag(&"selim_tanisildi")
		for i in 2:
			leader.health.set_health(10.0)
			camp._physics_process(0.1)
			check(is_equal_approx(leader.health.health, leader.health.max_health), "revir yarayı sarar (%d)" % i)
		check(camp.visible and not camp.can_interact(leader), "revir görünür, istemi yok")
		leader.health.set_health(10.0)
		camp.global_position.x += 100.0
		_test_first_aid(leader)
		leader.health.set_health(10.0)
		camp._physics_process(0.1)
		check(is_equal_approx(leader.health.health, 10.0), "uzaktan iyileştirmez")
	# Haritadaki noktalar: Selim, jeneratör, laboratuvar, Erdem, prototip, yayın odası, kule.
	var expected := {"sanayi": ["selim_tanisildi", "selim_ikmal"], "yeralti": ["jenerator_calisti", "lab_kayitlari_alindi"],
		"sehir": ["erdem_konusuldu"], "siginak": ["tedavi_prototipi", "yayin_odasi"], "orman": ["orman_kulesi"]}
	var flags := _story_point_flags()
	for region in expected:
		for f in expected[region]:
			check(flags.has(f), "%s hikâye noktası: %s" % [region, f])

## Sanayi sahnesindeki revir, sahneden ayrılmış.
## İlk yardım noktaları: bayraksız açıktır, ancak dinlenen lideri Karargâh'ın yanındaki hızla iyileştirir.
func _test_first_aid(leader: Player) -> void:
	var post := (load("res://scenes/story/first_aid.tscn") as PackedScene).instantiate() as StoryPoint
	_junk.append(post)
	add_child(post)
	post.global_position = leader.global_position
	leader.health.set_health(10.0)
	leader.gun._stand_time = 1.0
	leader.gun._calm_time = 0.0
	post._physics_process(1.0)
	check(is_equal_approx(leader.health.health, 10.0), "çatışmadan yeni çıkan lider ilk yardımda iyileşmez")
	leader.gun._calm_time = 100.0
	post._physics_process(1.0)
	check(is_equal_approx(leader.health.health, 10.0 + leader.gun.config.heal_per_sec), "ilk yardım yavaş iyileştirir: %s" % leader.health.health)
	check(not post.can_interact(leader) and post.is_in_group(StoryPoint.GROUP_HEAL), "ilk yardımın istemi yok")

func _infirmary() -> StoryPoint:
	var r := (load("res://scenes/world/regions/sanayi.tscn") as PackedScene).instantiate()
	var p := r.get_node_or_null("StoryMarkers/StorySpot2/Revir") as StoryPoint
	if p != null:
		p.owner = null
		p.get_parent().remove_child(p)
	r.free()
	return p

# --- 10. Kayıt/yükleme ---
func _test_save_load() -> void:
	_setup()
	_main_chain_to_7()
	_rescue("isci_x")
	var kemal_unit := director.tracked_unit("kemal")
	var leyla_unit := director.tracked_unit("leyla")
	check(kemal_unit != null and leyla_unit != null, "Kemal ve Leyla izleniyor")
	var story_data: Variant = JSON.parse_string(JSON.stringify(StoryState.get_save_data()))
	var quest_data: Variant = JSON.parse_string(JSON.stringify(qm.get_save_data()))
	var dir_data: Variant = JSON.parse_string(JSON.stringify(director.get_save_data()))
	var played := director.played_broadcasts.duplicate()
	var kemal_rank := fake_units.units.find(kemal_unit)
	var leyla_rank := fake_units.units.find(leyla_unit)
	# Yeni oturum: birlikler aynı sırayla yeniden doğar (yeni nesneler).
	var old_units: Array = fake_units.units.duplicate()
	fake_units.units.clear()
	for u in old_units:
		var nu := FakeUnit.new()
		nu.join_index = 1000 + int(u.join_index)
		add_child(nu)
		fake_units.units.append(nu)
		u.free()
	StoryState.reset()
	StoryState.load_save_data(story_data)
	var d2: StoryDirector = DIRECTOR_SCENE.instantiate()
	director.remove_from_group(StoryDirector.GROUP)
	director.remove_from_group(Const.GROUP_SAVEABLE)
	director.free()
	director = d2
	add_child(d2)
	d2.load_save_data(dir_data)
	check(d2.played_broadcasts == played, "oynatılan yayınlar geri gelir")
	check(d2.tracked_unit("kemal") == fake_units.units[kemal_rank], "Kemal'in birliği yüklemede bulunur")
	check(d2.tracked_unit("leyla") == fake_units.units[leyla_rank], "Leyla'nın birliği yüklemede bulunur")
	_dialogues.clear()
	check(not d2.play_broadcast(7), "oynatılmış yayın yeniden çalmaz")
	EventBus.unit_died.emit(fake_units.units[kemal_rank])
	check(StoryState.has_flag(&"kemal_oldu"), "yüklemeden sonra Kemal'in ölümü izlenir")
	qm.load_save_data(quest_data)
	check(qm.is_active(&"bolum7_buyuk_topluluk") and StoryState.chapter == 7, "görev ve bölüm geri gelir")
	_finish(&"bolum7_buyuk_topluluk", 1)
	check(StoryState.has_flag(&"anahtar_kart") and qm.is_active(&"bolum7_zorla"), "yüklemeden sonra Karar 1 çalışır")
	d2.reach_ending(StoryDirector.ENDING_CLOSED_DOORS)
	var after: Variant = JSON.parse_string(JSON.stringify(d2.get_save_data()))
	check(String(after.get("ending", "")) == "kapali_kapilar", "final kayda girer")
	check(d2.get_save_id() == "story_director", "kayıt kimliği story_director")
