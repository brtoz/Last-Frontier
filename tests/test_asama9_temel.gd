extends Node
## Aşama 9 ortak temeli (koordinatör): Settlement, Weather, Equipment ve TechManager çarpan kaynakları.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	TechManager.reset()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()
	_test_morale()
	_test_population()
	_test_weather()
	_test_equipment()
	_test_save_roundtrip()
	_test_old_save()
	TechManager.reset()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()
	return failures

func _test_morale() -> void:
	check(is_equal_approx(Settlement.morale, 60.0), "başlangıç morali 60")
	check(Settlement.morale_tier() == Settlement.TIER_NORMAL, "60 normal kademe")
	check(is_equal_approx(TechManager.modifier(&"build_speed"), 1.0), "normal moralde çarpan 1")
	Settlement.add_morale(-40.0, "Test kaybı")
	check(Settlement.morale_tier() == Settlement.TIER_LOW, "20 düşük kademe")
	check(is_equal_approx(TechManager.modifier(&"build_speed"), 0.85), "düşük moral iş ×0,85")
	check(is_equal_approx(TechManager.modifier(&"soldier_damage"), 0.9), "düşük moral hasar ×0,9")
	TechManager.add(&"build_speed", 1.2)
	check(is_equal_approx(TechManager.modifier(&"build_speed"), 0.85 * 1.2), "araştırma × moral")
	TechManager.clear()
	check(is_equal_approx(TechManager.modifier(&"build_speed"), 0.85), "clear yalnızca araştırmayı siler")
	Settlement.add_morale(100.0)
	check(is_equal_approx(Settlement.morale, 100.0), "moral 100'de kırpılır")
	check(is_equal_approx(TechManager.modifier(&"production_speed"), 1.10), "yüksek moral iş ×1,10")
	check(Settlement.recent.size() == 1, "yalnız nedenli olaylar listeye girer")
	Settlement.reset()

func _test_population() -> void:
	check(Settlement.population_cap() == 10, "Karargâh yokken sınır 10")
	Settlement.set_hq_level(2)
	check(Settlement.population_cap() == 16, "seviye 2 → 16")
	Settlement.set_hq_level(9)
	check(Settlement.population_cap() == 24, "üst seviye son değere kırpılır")
	check(Settlement.can_accept_survivor(true), "hikâye karakteri her zaman katılır")
	Settlement.reset()

func _test_weather() -> void:
	Weather.seed_rng(1)
	check(Weather.roll(1) == Weather.CLEAR, "erken günlerde hava açık")
	var seen := {}
	for i in 400:
		seen[Weather.roll(10)] = true
	check(seen.has(Weather.RAIN) and seen.has(Weather.FOG) and seen.has(Weather.CLEAR), "üç hava da çıkabilir")
	Weather.block_fog = true
	var fog := false
	for i in 400:
		fog = fog or Weather.roll(10) == Weather.FOG
	check(not fog, "block_fog sis zarını engeller")
	Weather.block_fog = false
	Weather.set_current(Weather.RAIN)
	check(is_equal_approx(TechManager.modifier(&"build_speed"), 0.85), "yağmurda iş ×0,85")
	Weather.set_current(Weather.FOG)
	var night := DayNightManager.is_night()
	check(is_equal_approx(TechManager.modifier(&"soldier_range"), 0.75 if night else 1.0), "sis yalnız gece menzil kısaltır")
	Weather.set_forecast(Weather.RAIN)
	EventBus.day_started.emit(10)
	check(Weather.current == Weather.RAIN, "bugünün havası dünkü tahmin")
	Weather.reset()

func _test_equipment() -> void:
	var d := EquipmentData.new()
	d.id = &"test_durbun"
	d.modifiers = {&"soldier_range": 1.1}
	d.bonuses = {&"bag_capacity": 10}
	Equipment._catalog[d.id] = d
	check(not Equipment.has(&"test_durbun"), "başta yok")
	check(Equipment.grant(&"test_durbun"), "ilk verişte true")
	check(not Equipment.grant(&"test_durbun"), "ikinci verişte false")
	check(is_equal_approx(TechManager.modifier(&"soldier_range"), 1.1), "ekipman çarpanı")
	check(is_equal_approx(Equipment.bonus(&"bag_capacity"), 10.0), "ekipman ek değeri")

func _test_save_roundtrip() -> void:
	Settlement.add_morale(-20.0, "Kayıp")
	Settlement.set_hq_level(2)
	Weather.set_current(Weather.RAIN)
	Weather.set_forecast(Weather.FOG)
	var s := Settlement.get_save_data()
	var w := Weather.get_save_data()
	var e := Equipment.get_save_data()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()
	Settlement.load_save_data(JSON.parse_string(JSON.stringify(s)))
	Weather.load_save_data(JSON.parse_string(JSON.stringify(w)))
	Equipment.load_save_data(JSON.parse_string(JSON.stringify(e)))
	check(is_equal_approx(Settlement.morale, 40.0) and Settlement.hq_level == 2, "yerleşim kaydı geri gelir")
	check(Settlement.recent.size() == 1, "moral olayları kayda girer")
	check(Weather.current == Weather.RAIN and Weather.forecast == Weather.FOG, "hava kaydı geri gelir")
	check(Equipment.has(&"test_durbun"), "ekipman kaydı geri gelir")
	Equipment._catalog.erase(&"test_durbun")

func _test_old_save() -> void:
	# 1.0.0 kaydında bu bölümler yoktur: boş veriyle varsayılanlar.
	Settlement.load_save_data({})
	Weather.load_save_data({})
	Equipment.load_save_data({})
	check(is_equal_approx(Settlement.morale, 60.0) and Settlement.hq_level == 0, "eski kayıt: yerleşim varsayılan")
	check(Weather.current == Weather.CLEAR, "eski kayıt: hava açık")
	check(Equipment.owned().is_empty(), "eski kayıt: ekipman yok")
