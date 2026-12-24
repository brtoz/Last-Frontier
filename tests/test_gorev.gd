extends Node
## M. Görev ve Diyalog testleri: hedef türleri, ön şartlar ve auto_start, ödüller, diyalog isteği ve
## seçim kaydı, başarısızlık, belge bulma, kayıt/yükleme, örnek görevler.

const QM_SCENE := preload("res://scenes/systems/quest_manager.tscn")
const DOC_SCENE := preload("res://scenes/world/documents/document_pickup.tscn")

var failures := 0
var qm: QuestManager
var _dialogues: Array = []
var _events: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_reset_world()
	EventBus.dialogue_requested.connect(_on_dialogue)
	EventBus.quest_started.connect(_on_started)
	EventBus.quest_completed.connect(_on_completed)
	EventBus.quest_failed.connect(_on_failed)

	_test_objective_types()
	await _test_build_and_upgrade()
	_test_region_types()
	_test_prerequisites_and_auto_start()
	_test_rewards_and_dialogue()
	_test_dialogue_choice()
	_test_fail_flag()
	await _test_documents()
	_test_save_load()
	await _test_sample_quests()

	EventBus.dialogue_requested.disconnect(_on_dialogue)
	EventBus.quest_started.disconnect(_on_started)
	EventBus.quest_completed.disconnect(_on_completed)
	EventBus.quest_failed.disconnect(_on_failed)
	_free_manager()
	_reset_world()
	return failures

# --- Yardımcılar ---
func _on_dialogue(d: Resource) -> void:
	_dialogues.append((d as DialogueData).id)

func _on_started(id: StringName) -> void:
	_events.append("start:" + String(id))

func _on_completed(id: StringName) -> void:
	_events.append("done:" + String(id))

func _on_failed(id: StringName) -> void:
	_events.append("fail:" + String(id))

func _reset_world() -> void:
	ResourceManager.reset()
	StoryState.reset()
	RegionManager.reset()
	GameState.reset()

## Görev klasörü okunmayan, elle başlatılan yeni yönetici.
func _new_manager(load_dirs := false) -> QuestManager:
	_free_manager()
	var m: QuestManager = QM_SCENE.instantiate()
	m.auto_begin = false
	if not load_dirs:
		m.quest_dir = ""
		m.document_dir = ""
	add_child(m)
	qm = m
	_dialogues.clear()
	_events.clear()
	return m

func _free_manager() -> void:
	if qm != null and is_instance_valid(qm):
		qm.remove_from_group(QuestManager.GROUP)
		qm.remove_from_group(Const.GROUP_SAVEABLE)
		qm.free()
	qm = null

func _quest(id: StringName, objectives: Array) -> QuestData:
	var q := QuestData.new()
	q.id = id
	q.title = String(id)
	for o in objectives:
		q.objectives.append(o)
	return q

func _obj(type: StringName, target := "", amount := 1) -> QuestObjective:
	return QuestObjective.make(type, target, amount)

## Tek hedefli görevi kurar, başlatır.
func _single(id: StringName, o: QuestObjective) -> void:
	qm.register(_quest(id, [o]))
	check(qm.start(id), "%s başlar" % id)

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
	return b

# --- Hedef türleri ---
func _test_objective_types() -> void:
	_reset_world()
	_new_manager()
	qm.begin()

	# collect
	ResourceManager.set_capacity(Const.RES_FOOD, -1)
	_single(&"t_collect", _obj(QuestObjective.COLLECT, "food", 40))
	ResourceManager.add(Const.RES_FOOD, 5)
	var amount := ResourceManager.get_amount(Const.RES_FOOD)
	check(int(qm.progress(&"t_collect").progress) == mini(amount, 40), "collect ilerlemesi depo miktarı")
	ResourceManager.add(Const.RES_FOOD, 100)
	check(qm.is_completed(&"t_collect"), "collect tamam")

	# rescue (sayı)
	_single(&"t_rescue_n", _obj(QuestObjective.RESCUE, "", 2))
	EventBus.survivor_rescued.emit(null)
	check(qm.is_active(&"t_rescue_n") and int(qm.progress(&"t_rescue_n").progress) == 1, "rescue 1/2")
	EventBus.survivor_rescued.emit(null)
	check(qm.is_completed(&"t_rescue_n"), "rescue 2/2 tamam")

	# rescue (belirli survivor_id)
	var fake_um := Node.new()
	var s := GDScript.new()
	s.source_code = "extends Node\nvar rescued_ids: Array[String] = []\n"
	s.reload()
	fake_um.set_script(s)
	fake_um.add_to_group(Const.GROUP_UNIT_MANAGER)
	add_child(fake_um)
	_single(&"t_rescue_id", _obj(QuestObjective.RESCUE, "kemal"))
	fake_um.rescued_ids.append("baskasi")
	EventBus.survivor_rescued.emit(null)
	check(qm.is_active(&"t_rescue_id"), "başka kişi kurtarılınca rescue_id bitmez")
	fake_um.rescued_ids.append("kemal")
	EventBus.survivor_rescued.emit(null)
	check(qm.is_completed(&"t_rescue_id"), "belirli kişi kurtarılınca biter")
	fake_um.free()

	# survive_nights
	_single(&"t_nights", _obj(QuestObjective.SURVIVE_NIGHTS, "", 2))
	EventBus.day_started.emit(2)
	check(int(qm.progress(&"t_nights").progress) == 1, "survive 1/2")
	EventBus.day_started.emit(3)
	check(qm.is_completed(&"t_nights"), "survive 2/2 tamam")

	# flag (önceden konmuş bayrak hemen tamamlar)
	_single(&"t_flag", _obj(QuestObjective.FLAG, "test_bayrak"))
	check(qm.is_active(&"t_flag"), "bayrak yokken flag etkin")
	StoryState.set_flag(&"test_bayrak")
	check(qm.is_completed(&"t_flag"), "bayrak konunca flag tamam")
	_single(&"t_flag2", _obj(QuestObjective.FLAG, "test_bayrak"))
	check(qm.is_completed(&"t_flag2"), "bayrak zaten varsa hemen tamam")

	# kill
	_single(&"t_kill", _obj(QuestObjective.KILL, "runner", 2))
	var walker: Node = load("res://scenes/enemies/zombie.tscn").instantiate()
	walker.stats = load("res://data/zombies/walker.tres")
	var runner: Node = load("res://scenes/enemies/zombie.tscn").instantiate()
	runner.stats = load("res://data/zombies/runner.tres")
	EventBus.zombie_died.emit(walker)
	check(int(qm.progress(&"t_kill").progress) == 0, "başka tür sayılmaz")
	EventBus.zombie_died.emit(runner)
	EventBus.zombie_died.emit(runner)
	check(qm.is_completed(&"t_kill"), "kill 2 runner tamam")
	_single(&"t_kill_any", _obj(QuestObjective.KILL, "", 1))
	EventBus.zombie_died.emit(walker)
	check(qm.is_completed(&"t_kill_any"), "tür boşsa her zombi sayılır")
	walker.free()
	runner.free()

	# research
	_single(&"t_research", _obj(QuestObjective.RESEARCH, "guclu_duvar"))
	EventBus.research_completed.emit(&"baska")
	check(qm.is_active(&"t_research"), "başka araştırma sayılmaz")
	EventBus.research_completed.emit(&"guclu_duvar")
	check(qm.is_completed(&"t_research"), "research tamam")

	# find_document
	_single(&"t_doc", _obj(QuestObjective.FIND_DOCUMENT, "belge_x"))
	qm.add_document(DocumentData.make(&"belge_y", "Y"))
	check(qm.is_active(&"t_doc"), "başka belge sayılmaz")
	qm.add_document(DocumentData.make(&"belge_x", "X"))
	check(qm.is_completed(&"t_doc"), "find_document tamam")

	# Sıralı hedefler: ikinci hedef ancak birinci bitince etkin olur.
	qm.register(_quest(&"t_seq", [_obj(QuestObjective.SURVIVE_NIGHTS, "", 1), _obj(QuestObjective.FLAG, "seq_bayrak")]))
	qm.start(&"t_seq")
	StoryState.set_flag(&"seq_bayrak")
	check(qm.is_active(&"t_seq") and int(qm.progress(&"t_seq").objective) == 0, "sıradaki hedef önce sayılmaz")
	EventBus.day_started.emit(4)
	check(qm.is_completed(&"t_seq"), "ikinci hedef durum tabanlı: bayrak zaten var, görev biter")

func _test_build_and_upgrade() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	_single(&"t_build", _obj(QuestObjective.BUILD, "wall", 2))
	var w1 := _make_building("wall")
	EventBus.building_completed.emit(w1)
	check(int(qm.progress(&"t_build").progress) == 1, "build 1/2")
	var t := _make_building("watchtower")
	EventBus.building_completed.emit(t)
	check(int(qm.progress(&"t_build").progress) == 1, "başka bina sayılmaz")
	var w2 := _make_building("wall")
	EventBus.building_completed.emit(w2)
	check(qm.is_completed(&"t_build"), "build 2/2 tamam")

	var u := _obj(QuestObjective.UPGRADE, "wall")
	u.level = 3
	_single(&"t_upgrade", u)
	check(int(qm.progress(&"t_upgrade").progress) == 1, "seviye alanı yoksa bina seviye 1 sayılır")
	EventBus.building_upgraded.emit(w1, 2)
	check(qm.is_active(&"t_upgrade") and int(qm.progress(&"t_upgrade").progress) == 2, "upgrade 2/3")
	EventBus.building_upgraded.emit(t, 3)
	check(qm.is_active(&"t_upgrade"), "başka binanın seviyesi sayılmaz")
	EventBus.building_upgraded.emit(w2, 3)
	check(qm.is_completed(&"t_upgrade"), "upgrade tamam")
	for b in [w1, w2, t]:
		b.queue_free()
	await get_tree().process_frame

func _test_region_types() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	var r := Region.new()
	r.id = &"test_bolge"
	r.unlocked_by_default = false
	r.position = Vector2(50000, 0)
	add_child(r)
	_single(&"t_reach", _obj(QuestObjective.REACH_REGION, "test_bolge"))
	EventBus.region_entered.emit(r)
	check(qm.is_completed(&"t_reach"), "reach_region tamam")
	_single(&"t_unlock", _obj(QuestObjective.UNLOCK_REGION, "test_bolge"))
	check(qm.is_active(&"t_unlock"), "kilitliyken unlock_region etkin")
	RegionManager.unlock(&"test_bolge")
	check(qm.is_completed(&"t_unlock"), "unlock_region tamam")
	r.free()
	RegionManager.reset()

# --- Ön şartlar ve auto_start ---
func _test_prerequisites_and_auto_start() -> void:
	_reset_world()
	_new_manager()
	var a := _quest(&"p_a", [_obj(QuestObjective.FLAG, "p_bitti")])
	a.auto_start = true
	var b := _quest(&"p_b", [_obj(QuestObjective.FLAG, "p_b_bitti")])
	b.auto_start = true
	b.prerequisite_quests = PackedStringArray(["p_a"])
	b.prerequisite_flags = PackedStringArray(["p_izin"])
	var main2 := _quest(&"p_main2", [_obj(QuestObjective.FLAG, "yok")])
	main2.auto_start = true
	main2.is_main = true
	main2.chapter = 2
	var manual := _quest(&"p_manual", [_obj(QuestObjective.FLAG, "yok")])
	qm.register(a)
	qm.register(b)
	qm.register(main2)
	qm.register(manual)
	check(qm.active_quests().is_empty(), "begin öncesi hiçbir görev başlamaz")
	qm.begin()
	check(StoryState.chapter == 1, "yeni oyunda bölüm 1 olur")
	check(qm.is_active(&"p_a"), "şartsız auto_start başlar")
	check(not qm.is_active(&"p_manual"), "auto_start olmayan başlamaz")
	check(not qm.is_active(&"p_main2"), "bölüm 2 görevi bölüm 1'de başlamaz")
	check(not qm.can_start(&"p_b"), "ön şartlı görev başlatılamaz")
	check(not qm.start(&"p_b"), "start ön şartı arar")
	StoryState.set_flag(&"p_bitti")
	check(qm.is_completed(&"p_a"), "p_a biter")
	check(not qm.is_active(&"p_b"), "bayrak eksikken p_b başlamaz")
	StoryState.set_flag(&"p_izin")
	check(qm.is_active(&"p_b"), "bayrak ve görev şartı sağlanınca p_b kendiliğinden başlar")
	StoryState.set_chapter(2)
	check(qm.is_active(&"p_main2"), "bölüm 2 olunca ana görev başlar")
	check(qm.start(&"p_manual") and qm.is_active(&"p_manual"), "elle başlatma")
	check(not qm.start(&"p_manual"), "etkin görev yeniden başlamaz")
	check(not qm.start(&"yok_boyle"), "bilinmeyen görev başlamaz")
	check(qm.active_quests().has(&"p_b") and qm.active_quests().has(&"p_main2"), "active_quests")

# --- Ödüller ve diyalog ---
func _test_rewards_and_dialogue() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	var start_d := DialogueData.make(&"d_basla", [["Ece", "Başla"]])
	var end_d := DialogueData.make(&"d_bitti", [["Ece", "Bitti"]])
	var q := _quest(&"r_q", [_obj(QuestObjective.FLAG, "r_hedef")])
	q.start_dialogue = start_d
	q.complete_dialogue = end_d
	q.reward_resources = {"wood": 7, "metal": 1000}
	q.reward_flags = PackedStringArray(["r_odul"])
	q.set_chapter = 4
	q.start_quests = PackedStringArray(["r_next"])
	var next := _quest(&"r_next", [_obj(QuestObjective.FLAG, "yok")])
	qm.register(q)
	qm.register(next)
	ResourceManager.set_capacity(Const.RES_METAL, 50)
	var wood0 := ResourceManager.get_amount(Const.RES_WOOD)
	check(qm.start(&"r_q"), "ödüllü görev başlar")
	check(_dialogues == [&"d_basla"], "başlarken diyalog istenir")
	StoryState.set_flag(&"r_hedef")
	check(qm.is_completed(&"r_q"), "ödüllü görev biter")
	check(_dialogues == [&"d_basla", &"d_bitti"], "biterken diyalog istenir")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood0 + 7, "kaynak ödülü")
	check(ResourceManager.get_amount(Const.RES_METAL) == 50, "kapasite dolunca fazlası kaybolur")
	check(StoryState.has_flag(&"r_odul"), "bayrak ödülü")
	check(StoryState.chapter == 4, "bölüm ödülü")
	check(qm.is_active(&"r_next"), "ödül görevi başlatır")
	check(_events.find("done:r_q") < _events.find("start:r_next"), "önce tamamlandı, sonra yeni görev")
	# Günü gelmeden biten görev kaynak vermez (6. bölümün ilacı ilk 9 günün dengesini değiştirmez).
	var day0 := DayNightManager.day
	for late in [false, true]:
		var g := _quest(StringName("r_gun%s" % late), [_obj(QuestObjective.FLAG, "r_gun%s" % late)])
		g.reward_resources = {"wood": 3}
		g.reward_from_day = 10
		qm.register(g)
		check(qm.start(g.id), "gün şartlı görev başlar")
		var w := ResourceManager.get_amount(Const.RES_WOOD)
		DayNightManager.day = 10 if late else 9
		StoryState.set_flag(StringName("r_gun%s" % late))
		check(qm.is_completed(g.id) and ResourceManager.get_amount(Const.RES_WOOD) == w + (3 if late else 0), "ödül %s" % ("gününde verilir" if late else "erken verilmez"))
	DayNightManager.day = day0
	var b6: QuestData = load("res://data/quests/bolum6_ipuclari.tres")
	check(int(b6.reward_resources.get("medicine", 0)) > 0 and b6.reward_from_day == 10, "6. bölümün ilacı 10. günden başlar")
	ResourceManager.set_capacity(Const.RES_METAL, -1)

func _test_dialogue_choice() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	var decision := DialogueData.make(&"d_karar", [["Selim", "Ne yapacaksın?"]], PackedStringArray(["Yardım et", "Zorla al"]))
	var o := QuestObjective.new()
	o.type = "dialogue_choice"
	o.dialogue = decision
	o.choice = -1
	o.choice_key = "choice_1"
	o.choice_values = PackedStringArray(["help", "force"])
	_single(&"c_q", o)
	check(_dialogues.has(&"d_karar"), "hedef diyaloğu etkinleşince istenir")
	EventBus.dialogue_finished.emit(&"baska_diyalog", 0)
	check(qm.is_active(&"c_q"), "başka diyalog sayılmaz")
	EventBus.dialogue_finished.emit(&"d_karar", 1)
	check(qm.is_completed(&"c_q"), "dialogue_choice tamam")
	check(StoryState.get_choice(&"choice_1") == &"force", "seçim StoryState'e yazılır")

	# Belirli seçenek bekleyen hedef: başka seçenek kaydedilir ama hedef bitmez.
	var o2 := _obj(QuestObjective.DIALOGUE_CHOICE, "d_karar2")
	o2.choice = 0
	o2.choice_key = "choice_2"
	o2.choice_values = PackedStringArray(["broadcast", "surrender"])
	_single(&"c_q2", o2)
	EventBus.dialogue_finished.emit(&"d_karar2", 1)
	check(qm.is_active(&"c_q2") and StoryState.get_choice(&"choice_2") == &"surrender", "yanlış seçenek: kayıt var, hedef sürer")
	EventBus.dialogue_finished.emit(&"d_karar2", 0)
	check(qm.is_completed(&"c_q2") and StoryState.get_choice(&"choice_2") == &"broadcast", "doğru seçenek tamamlar")

func _test_fail_flag() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	var q := _quest(&"f_q", [_obj(QuestObjective.FLAG, "yok")])
	q.fail_flag = "f_kaybedildi"
	qm.register(q)
	qm.start(&"f_q")
	StoryState.set_flag(&"f_kaybedildi")
	check(qm.is_failed(&"f_q") and not qm.is_active(&"f_q"), "fail_flag görevi başarısız yapar")
	check(_events.has("fail:f_q"), "quest_failed yayılır")
	check(not qm.start(&"f_q"), "başarısız görev yeniden başlamaz")

# --- Belgeler ---
func _test_documents() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	var found: Array = []
	var cb := func(id: StringName) -> void: found.append(id)
	EventBus.document_found.connect(cb)
	var doc := DocumentData.make(&"d_test", "Test Belgesi", "Metin", &"kasaba")
	var p: DocumentPickup = DOC_SCENE.instantiate()
	p.document = doc
	add_child(p)
	await get_tree().process_frame
	check(p.can_interact(null), "belge okunabilir")
	check(p.get_prompt() == "Oku: Test Belgesi", "belge metni")
	p.interact(null)
	check(found == [&"d_test"], "document_found yayılır")
	check(qm.has_document(&"d_test"), "arşive eklenir")
	check(qm.documents().size() == 1 and qm.documents()[0] == doc, "documents() belgeyi verir")
	check(not p.can_interact(null) and not p.visible, "bulunan belge gizlenir")
	check(not qm.add_document(doc), "aynı belge ikinci kez eklenmez")
	check(found.size() == 1, "document_found bir kez")
	EventBus.document_found.disconnect(cb)

	# Yeni sahnede (kayıt sonrası) aynı belge bulunmuş görünür.
	var p2: DocumentPickup = DOC_SCENE.instantiate()
	p2.document = doc
	add_child(p2)
	await get_tree().process_frame
	check(p2.found and not p2.visible, "arşivdeki belge yeni sahnede gizli")
	p.queue_free()
	p2.queue_free()

# --- Kayıt ---
func _test_save_load() -> void:
	_reset_world()
	_new_manager()
	qm.begin()
	qm.register(_quest(&"s_done", [_obj(QuestObjective.FLAG, "s_f")]))
	qm.register(_quest(&"s_multi", [_obj(QuestObjective.SURVIVE_NIGHTS, "", 1), _obj(QuestObjective.KILL, "", 5)]))
	var dec := DialogueData.make(&"s_karar", [["Ece", "?"]], PackedStringArray(["A", "B"]))
	var o := QuestObjective.new()
	o.type = "dialogue_choice"
	o.dialogue = dec
	qm.register(_quest(&"s_dlg", [o]))
	qm.register(_quest(&"s_fail", [_obj(QuestObjective.FLAG, "yok")]))
	qm.start(&"s_done")
	qm.start(&"s_multi")
	qm.start(&"s_dlg")
	qm.start(&"s_fail")
	qm.fail(&"s_fail")
	StoryState.set_flag(&"s_f")
	EventBus.day_started.emit(2)
	EventBus.zombie_died.emit(null)
	EventBus.zombie_died.emit(null)
	qm.add_document(DocumentData.make(&"s_belge", "Belge"))
	var data: Dictionary = JSON.parse_string(JSON.stringify(qm.get_save_data()))
	check(qm.get_save_id() == "quests", "kayıt kimliği")

	var quests := qm.all_quests()
	_new_manager()
	for q in quests:
		qm.register(q)
	qm.register_document(DocumentData.make(&"s_belge", "Belge"))
	qm.load_save_data(data)
	check(qm.has_begun(), "yükleme hikâyeyi başlamış sayar")
	check(qm.is_completed(&"s_done"), "tamamlanan görev döner")
	check(qm.is_failed(&"s_fail"), "başarısız görev döner")
	check(qm.is_active(&"s_multi"), "etkin görev döner")
	var pr := qm.progress(&"s_multi")
	check(int(pr.objective) == 1 and int(pr.progress) == 2 and int(pr.goal) == 5, "hedef ilerlemesi döner")
	check(qm.has_document(&"s_belge") and qm.documents().size() == 1, "belgeler döner")
	check(_dialogues.has(&"s_karar"), "bekleyen karar diyaloğu yüklenince yeniden istenir")
	check(not _events.has("start:s_multi"), "yüklemede quest_started yeniden yayılmaz")
	EventBus.zombie_died.emit(null)
	EventBus.zombie_died.emit(null)
	EventBus.zombie_died.emit(null)
	check(qm.is_completed(&"s_multi"), "yüklemeden sonra ilerleme sürer")

# --- Örnek görevler (data/quests) ---
func _test_sample_quests() -> void:
	_reset_world()
	_new_manager(true)
	check(qm.get_quest(&"bolum1_ilk_siginak") != null, "Bölüm 1 verisi yüklenir")
	check(qm.get_quest(&"yan_kis_hazirligi") != null, "yan görev verisi yüklenir")
	check(qm.get_document(&"karantina_emri") != null, "belge verisi yüklenir")
	qm.begin()
	check(qm.is_active(&"bolum1_ilk_siginak"), "oyun açılışında Bölüm 1 kendiliğinden başlar")
	check(_dialogues.has(&"bolum1_baslangic"), "Bölüm 1 başlangıç diyaloğu istenir")
	check(not qm.is_active(&"yan_eczaci"), "yan görev Bölüm 1 bitmeden başlamaz")
	# Yerleşim Karargâh'la başlar: ilk hedef Karargâh'ı kurmak.
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 0, "ilk hedef Karargâh")
	EventBus.building_completed.emit(_make_building("headquarters"))
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 1, "Karargâh sonrası duvar hedefi")
	var walls := [_make_building("wall"), _make_building("wall")]
	for w in walls:
		EventBus.building_completed.emit(w)
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 2, "iki duvar sonrası gece hedefi")
	EventBus.day_started.emit(1)
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 2, "ilk günün kendisi gece sayılmaz")
	EventBus.day_started.emit(2)
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 3, "ilk gece sonrası asker hedefi")
	var um := (load("res://scenes/systems/unit_manager.tscn") as PackedScene).instantiate() as UnitManager
	um.spawn_start_units = false
	add_child(um)
	var w := um.spawn_unit(Const.ROLE_WORKER, Vector2.ZERO)
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 3, "işçi asker hedefini tamamlamaz")
	w.set_role(Const.ROLE_SOLDIER)
	check(int(qm.progress(&"bolum1_ilk_siginak").objective) == 4 and qm.main_build_target() == "watchtower", "ilk asker sonrası kule hedefi")
	w.free()
	um.free()
	var tower := _make_building("watchtower")
	EventBus.building_completed.emit(tower)
	check(qm.is_completed(&"bolum1_ilk_siginak"), "kule kurulunca Bölüm 1 biter")
	# Görevin istediği kişi nüfus sınırını aşar (yoksa dolu yerleşimde Bölüm 2 kilitlenir).
	check(qm.wants_survivor("kasaba_isci_2") and not qm.wants_survivor("KampBati_1"), "Bölüm 2 sıradaki kişileri ister")
	var cap := Settlement.population_cap()
	var crowd := (load("res://scenes/systems/unit_manager.tscn") as PackedScene).instantiate() as UnitManager
	crowd.spawn_start_units = false
	add_child(crowd)
	for i in cap:
		crowd.spawn_unit(Const.ROLE_WORKER, Vector2(i, 0))
	for id: String in ["kasaba_isci_2", "siradan"]:
		var sv := Survivor.new()
		sv.survivor_id = id
		add_child(sv)
		check(sv.has_room() == (id == "kasaba_isci_2"), "nüfus doluyken %s" % id)
		sv.free()
	for u: Unit in crowd.get_units():
		u.free()
	crowd.free()
	check(StoryState.chapter == 2, "Bölüm 1 ödülü: bölüm 2")
	check(StoryState.has_flag(&"bolum1_tamam"), "bolum1_tamam bayrağı")
	check(_dialogues.has(&"bolum1_bitis"), "Bölüm 1 bitiş diyaloğu")
	# Q: "Kış Hazırlığı" artık Bölüm 3'ten sonra açılıyor; Bölüm 1 sonrası yan görev "Kasabanın Eczacısı".
	check(qm.is_active(&"yan_eczaci"), "Bölüm 1 sonrası yan görev başlar")
	check(not qm.is_active(&"yan_kis_hazirligi"), "Kış Hazırlığı Bölüm 1 sonrası başlamaz")
	for b in walls + [tower]:
		b.queue_free()
	await get_tree().process_frame
