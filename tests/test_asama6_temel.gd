extends Node
## Aşama 6 ortak temel testleri (koordinatör): StoryState, TechManager, DialogueData, 9 bölgeli harita.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_test_story()
	_test_tech()
	_test_dialogue()
	await _test_map()
	StoryState.reset()
	TechManager.reset()
	_test_night_hold()
	return failures

## KARARLAR 38: gece tutulurken sabah olmaz; bırakılınca ya da güvenlik sınırında gün doğar.
func _test_night_hold() -> void:
	DayNightManager.reset()
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.night_hold = true
	DayNightManager.phase_time = DayNightManager.night_length - 0.1
	DayNightManager._process(1.0)
	check(DayNightManager.is_night() and DayNightManager.day == 1, "tutulan gece bitmez")
	DayNightManager._process(5.0)
	check(DayNightManager.is_night(), "tutma sürerken hâlâ gece")
	DayNightManager.night_hold = false
	DayNightManager._process(1.0)
	check(not DayNightManager.is_night() and DayNightManager.day == 2, "bırakılınca gün doğar")
	DayNightManager.reset()
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.night_hold = true
	DayNightManager.phase_time = DayNightManager.night_length
	DayNightManager._process(DayNightManager.night_hold_max_sec + 1.0)
	check(not DayNightManager.is_night() and not DayNightManager.night_hold, "güvenlik sınırında gün doğar")
	DayNightManager.reset()

func _test_story() -> void:
	StoryState.reset()
	var got: Array = []
	var cb := func(f: StringName) -> void: got.append(f)
	EventBus.story_flag_set.connect(cb)
	StoryState.set_flag(&"test_bayrak")
	StoryState.set_flag(&"test_bayrak")
	EventBus.story_flag_set.disconnect(cb)
	check(StoryState.has_flag(&"test_bayrak"), "bayrak kondu")
	check(got.size() == 1, "bayrak sinyali bir kez yayılır")
	check(StoryState.has_all([&"test_bayrak"]) and not StoryState.has_all([&"test_bayrak", &"yok"]), "has_all")
	check(StoryState.has_all([]), "boş liste true")
	StoryState.set_chapter(3)
	StoryState.set_choice(&"choice_1", &"help")
	var saved := StoryState.get_save_data()
	StoryState.reset()
	check(StoryState.chapter == 0 and not StoryState.has_flag(&"test_bayrak"), "reset temizler")
	StoryState.load_save_data(JSON.parse_string(JSON.stringify(saved)))
	check(StoryState.chapter == 3, "bölüm kayıttan döner")
	check(StoryState.has_flag(&"test_bayrak"), "bayrak kayıttan döner")
	check(StoryState.get_choice(&"choice_1") == &"help", "karar kayıttan döner")
	check(StoryState.get_choice(&"choice_2") == &"" and not StoryState.has_choice(&"choice_2"), "verilmemiş karar boş")

func _test_tech() -> void:
	TechManager.reset()
	check(TechManager.modifier(&"wall_health") == 1.0, "bilinmeyen anahtar 1.0")
	TechManager.add(&"wall_health", 1.2)
	TechManager.add(&"wall_health", 1.1)
	check(is_equal_approx(TechManager.modifier(&"wall_health"), 1.32), "çarpanlar çarpılır")
	TechManager.set_modifier(&"heal_rate", 2.0)
	check(TechManager.modifier(&"heal_rate") == 2.0, "set_modifier")
	TechManager.clear()
	check(TechManager.modifier(&"wall_health") == 1.0 and TechManager.all().is_empty(), "clear")

func _test_dialogue() -> void:
	var d := DialogueData.make(&"test_d", [["Ece", "Merhaba"], ["", "Anlatıcı"]], PackedStringArray(["Evet", "Hayır"]))
	check(d.id == &"test_d" and d.lines.size() == 2, "DialogueData.make satırlar")
	check(String(d.lines[0]["speaker"]) == "Ece" and String(d.lines[1]["text"]) == "Anlatıcı", "satır alanları")
	check(d.choices.size() == 2, "seçenekler")

func _test_map() -> void:
	var map: Node = (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	add_child(map)
	await get_tree().process_frame
	var regs := RegionManager.regions()
	var ids: Array[StringName] = []
	for r in regs:
		ids.append(r.id)
	var expected: Array[StringName] = [&"yeralti", &"hastane", &"orman", &"baslangic", &"kasaba", &"askeri", &"sanayi", &"sehir", &"siginak"]
	check(ids == expected, "9 bölge soldan sağa: %s" % str(ids))
	var contiguous := true
	for i in range(1, regs.size()):
		if not is_equal_approx(regs[i - 1].x_max(), regs[i].x_min()):
			contiguous = false
	check(contiguous, "bölgeler boşluksuz yan yana")
	var left := map.get_node("WorldBounds/Left") as Node2D
	var right := map.get_node("WorldBounds/Right") as Node2D
	check(regs.size() == 9 and is_equal_approx(left.position.x, regs[0].x_min()) and is_equal_approx(right.position.x, regs[8].x_max()), "dünya sınırları bölgeleri kapsar")
	var opened := 0
	for r in regs:
		if r.unlocked_by_default:
			opened += 1
	check(opened == 2, "yalnız Başlangıç ve Kasaba açık başlar")
	map.queue_free()
	await get_tree().process_frame
