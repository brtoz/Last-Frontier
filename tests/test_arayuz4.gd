extends Node
## B1. Arayüz 4 ve Çeviri testleri. Çalıştır: tools/test.sh
## - HUD durum satırı sinyallerle güncellenir: moral simgesi/kademesi, bugünün havası ve yarının tahmini,
##   nüfus/sınır, Telsiz Yükselticisi varken gece dalgasının yönü.
## - Bildirimler: enfeksiyon, enfeksiyon uyarısı ("yarın ölecek"), iyileşme, ekipman, gizli oda, nüfus sınırı,
##   hava uyarısı, çanta teslimi, moral kademesi.
## - Yönetim ekranı: moral ayrıntısı ve son olaylar (çevrilmiş neden), nüfus + Karargâh, enfekte listesi ve kalan
##   gün, Eşlik düğmeleri sınırı (en çok 2) korur, atölye/jeneratör satırı.
## - Ekipman sayfası: bulunan (simge, ad, açıklama) ve bulunmayan ("?") durumları.
## - Game Over ve sonsöz ekranında "Tamamlanan görevler" satırı.
## - Bağlamsal ipuçları sıraya girer, bir kez gösterilir.
## - İngilizcede B1 ekranlarında Türkçe kalmaz ve taşma yok (Y1 denetim yöntemi: `test_dil_arayuz.gd`'nin
##   `check_english` / `check_overflow` işlevleri, 640x360, 780x360, 480x360).

const MAP_SCENE := preload("res://scenes/world/test_map.tscn")
const Y1 := preload("res://tests/test_dil_arayuz.gd")
const ASPECTS: Array[Vector2i] = [Vector2i(640, 360), Vector2i(780, 360), Vector2i(480, 360)]
const HINT_FILE := "user://b1_hints_test.cfg"

var failures := 0
var _old_hint_path := ""
var _old_cfg: SettlementConfig

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (arayuz4): ", msg)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _reset() -> void:
	get_tree().paused = false
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	JobBoard.reset()
	StoryState.reset()
	TechManager.reset()
	RegionManager.reset()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()

func run() -> int:
	_old_hint_path = HintStore.path
	HintStore.path = HINT_FILE
	HintStore.reset()
	_old_cfg = Settlement.config
	_reset()
	await _frames()
	await _test_hud_and_notices()
	await _test_management()
	await _test_quest_lines()
	await _test_hints()
	await _test_english()
	Settlement.config = _old_cfg
	_reset()
	HintStore.reset()
	HintStore.path = _old_hint_path
	Settings.language = "tr"
	TranslationServer.set_locale("tr")
	get_tree().paused = false
	return failures

func _viewport(size: Vector2i) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	return sv

func _map(size := Vector2i(640, 360)) -> Dictionary:
	var sv := _viewport(size)
	var map: Node = MAP_SCENE.instantiate()
	sv.add_child(map)
	await _frames(3)
	var ui := map.get_node("UI")
	return {"sv": sv, "map": map, "hud": ui.get_node("Hud"), "menu": ui.get_node("ManagementMenu"),
		"hints": ui.get_node("HintOverlay"), "over": ui.get_node("GameOver"), "ending": ui.get_node("EndingScreen"),
		"um": map.get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)}

static func _has_notice(hud: Hud, needle: String) -> bool:
	for i in hud.notice_count():
		if hud.notice_text(i).contains(needle):
			return true
	return false

## Settlement verisinin kopyası: Karargâh seviyelerinin sınırları test içinde değiştirilebilir.
func _test_cfg(caps: Array[int]) -> void:
	var c := _old_cfg.duplicate() as SettlementConfig
	c.hq_caps = caps
	Settlement.config = c

# --- HUD ---
func _test_hud_and_notices() -> void:
	_reset()
	var m: Dictionary = await _map()
	var hud: Hud = m.hud
	var um: UnitManager = m.um
	check(hud.status_row() != null and hud.status_row().is_visible_in_tree(), "HUD durum satırı görünür")
	check(hud.morale_text() == "%d" % roundi(Settlement.morale) and hud.morale_tier_shown() == &"normal", "moral başlangıçta: %s" % hud.morale_text())
	# Moral kademesi
	Settlement.add_morale(-50.0, "Yiyecek yetmedi")
	check(hud.morale_tier_shown() == &"low" and hud.morale_text() == "%d" % roundi(Settlement.morale), "moral düşük kademe")
	check(_has_notice(hud, "Moral düştü"), "moral düşünce bildirim")
	Settlement.set_morale(90.0)
	check(hud.morale_tier_shown() == &"high", "moral yüksek kademe")
	check(_has_notice(hud, "Moral yükseldi"), "moral yükselince bildirim")
	# Hava ve tahmin
	Weather.set_current(Weather.RAIN)
	check(hud.weather_shown() == &"rain", "bugünün havası yağmur")
	Weather.set_forecast(Weather.FOG)
	check(hud.forecast_shown() == &"fog", "yarının tahmini sis")
	check(_has_notice(hud, "Yarın sis bekleniyor"), "sis için bir gün önceden uyarı")
	Weather.set_forecast(Weather.RAIN)
	check(_has_notice(hud, "Yarın yağmur bekleniyor"), "yağmur için bir gün önceden uyarı")
	# Nüfus / sınır
	var pop := Settlement.population()
	check(pop > 0, "haritada birlik var: %d" % pop)
	check(hud.population_text() == "%d/%d" % [pop, Settlement.population_cap()], "nüfus metni: %s" % hud.population_text())
	_test_cfg([pop + 5, pop + 10, pop + 20])
	Settlement.set_hq_level(2)
	check(hud.population_text() == "%d/%d" % [pop, pop + 10], "sınır değişince nüfus metni: %s" % hud.population_text())
	check(not _has_notice(hud, "Nüfus sınırı doldu"), "sınır dolmadıkça bildirim yok")
	Settlement.set_hq_level(3)
	_test_cfg([pop - 1, pop, pop + 1])
	Settlement.set_hq_level(2)
	check(_has_notice(hud, "Nüfus sınırı doldu"), "nüfus sınırı doldu bildirimi")
	Settlement.config = _old_cfg
	# Dalga yönü oku: akşam ekipmansız belirir; Telsiz Yükselticisi sabahtan gösterir ve sayıyı yazar
	# (ayrıntı: test_gece.gd)
	hud.refresh_wave()
	check(hud.wave_sides_shown().is_empty(), "Telsiz Yükselticisi yokken sabah ok yok")
	Equipment.grant(&"telsiz_yukseltici")
	var wm: WaveManager = m.map.get_node_or_null("Systems/WaveManager")
	check(wm != null, "haritada WaveManager var")
	if wm != null:
		var sides := wm.next_wave_sides()
		check(not sides.is_empty() and hud.wave_sides_shown() == sides, "dalga yönü gösterilir: %s / %s" % [hud.wave_sides_shown(), sides])
		check(hud.wave_arrows.count_text(sides[0]) == str(wm.next_wave_counts()[sides[0]]), "okta zombi sayısı yazar")
	check(_has_notice(hud, "Ekipman bulundu"), "ekipman bildirimi")
	# Bildirimler
	var units: Array = um.get_units()
	var u: Unit = units[0]
	hud.notice_duration = 100.0
	hud.max_notices = 12
	EventBus.unit_infected.emit(u)
	check(_has_notice(hud, "enfekte oldu"), "enfeksiyon bildirimi")
	EventBus.unit_infection_warning.emit(u, 1)
	check(_has_notice(hud, "%s yarın ölecek, ilaç gerekli" % UiStyle.unit_label(u)), "enfeksiyon uyarısı: X yarın ölecek, ilaç gerekli")
	EventBus.unit_infection_warning.emit(u, 2)
	check(_has_notice(hud, "2 gün sonra ölecek"), "iki gün kala uyarı")
	EventBus.unit_cured.emit(u)
	check(_has_notice(hud, "iyileşti"), "iyileşme bildirimi")
	EventBus.secret_found.emit(&"orman", &"orman_gizli")
	check(_has_notice(hud, "Gizli oda bulundu"), "gizli oda bildirimi")
	EventBus.bag_deposited.emit({Const.RES_WOOD: 6, Const.RES_METAL: 2})
	check(_has_notice(hud, "Depoya: +6 Odun, +2 Metal"), "çanta teslimi bildirimi")
	check(UiStyle.unit_label(u).begins_with(UiStyle.role_name(u.role) + " "), "birlik adı rol + sıra: %s" % UiStyle.unit_label(u))
	# Taşma: HUD paneli ekran içinde, menü düğmesiyle çakışmıyor
	var vp: Vector2 = hud.get_viewport_rect().size
	check(Rect2(Vector2.ZERO, vp).encloses(hud.panel_rect()), "HUD ekran içinde: %s" % hud.panel_rect())
	# Sade görünüm: iki ince satır. En dar ekranda (480) menü düğmesine (x >= 432) değmemeli.
	check(hud.panel_rect().size.x <= 400.0 and hud.panel_rect().size.y <= 60.0, "HUD paneli ince ve dar kalır: %s" % hud.panel_rect())
	Equipment.reset()
	m.sv.free()
	await _frames()

# --- Yönetim ---
func _test_management() -> void:
	_reset()
	var m: Dictionary = await _map()
	var menu: ManagementMenu = m.menu
	var um: UnitManager = m.um
	Settlement.add_morale(-40.0, "Bir hayatta kalan öldü")
	Settlement.add_morale(5.0, "Kayıpsız bir gece")
	menu.open()
	await _frames()
	check(menu.morale_line().begins_with("Moral: %d (Düşük)" % roundi(Settlement.morale)), "moral satırı: %s" % menu.morale_line())
	check(menu.morale_effect_line().contains("×0.85"), "moral etkisi: %s" % menu.morale_effect_line())
	var rl := menu.recent_lines()
	check(rl.size() == 2 and rl[0].begins_with("+5: Kayıpsız bir gece") and rl[1].begins_with("-40: Bir hayatta kalan öldü"), "son olaylar (en yeni üstte): %s" % str(rl))
	check(menu.population_line().begins_with("Nüfus: %d/%d" % [Settlement.population(), Settlement.population_cap()]), "nüfus satırı: %s" % menu.population_line())
	check(menu.population_line().contains("Karargâh Sv.%d" % Settlement.hq_level) or (Settlement.hq_level == 0 and menu.population_line().contains("Karargâh yok")), "Karargâh seviyesi: %s" % menu.population_line())
	check(menu.infected_lines() == PackedStringArray(["Enfekte birlik yok"]), "enfekte yok: %s" % str(menu.infected_lines()))
	# Enfekte birlik
	var units: Array = um.get_units()
	var sick: Unit = units[units.size() - 1]
	sick.infected = true
	sick.infected_days = 1
	EventBus.unit_infected.emit(sick)
	await _frames(1)
	var il := menu.infected_lines()
	check(il.size() == 1 and il[0].contains(UiStyle.unit_label(sick)) and il[0].contains("%d gün kaldı" % sick.infection_days_left()), "enfekte satırı: %s" % str(il))
	sick.infected_days = 2
	menu.refresh()
	check(menu.infected_lines()[0].contains("yarın ölecek"), "son gün: %s" % str(menu.infected_lines()))
	sick.infected = false
	sick.infected_days = 0
	# Eşlik: üç asker; en çok iki eşlik
	for e in um.escorts():
		um.set_escort(e, false)
	# Oyun iki köylüyle başlar: üç asker için eksik kalan doğrudan doğurulur.
	while um.get_units().size() < 4:
		um.spawn_unit(Const.ROLE_SOLDIER, Vector2(um.setup.settlement_x, 0.0))
	var soldiers: Array = um.get_units(Const.ROLE_SOLDIER)
	units = um.get_units()
	var i := 0
	while soldiers.size() < 3 and i < units.size():
		var w: Unit = units[i]
		if w.role != Const.ROLE_SOLDIER and w != sick:
			w.role = Const.ROLE_SOLDIER
		soldiers = um.get_units(Const.ROLE_SOLDIER)
		i += 1
	menu.refresh()
	check(menu.escort_button_count() == soldiers.size() and soldiers.size() >= 3, "her asker için eşlik düğmesi: %d" % menu.escort_button_count())
	check(menu.escort_heading_text() == "Eşlik: 0/2", "eşlik başlığı: %s" % menu.escort_heading_text())
	menu.escort_button(0).pressed.emit()
	menu.escort_button(1).pressed.emit()
	check(um.escorts().size() == 2, "iki asker eşlikte")
	check(menu.escort_heading_text() == "Eşlik: 2/2", "eşlik başlığı 2/2")
	check(menu.escort_button(0).button_pressed and menu.escort_button(0).text == "Eşlik: açık", "açık düğme metni")
	check(menu.escort_button(2).disabled and menu.escort_button(2).text == "Eşlik: kapalı", "sınır dolunca üçüncü düğme kapalı")
	menu.escort_button(2).pressed.emit()
	check(um.escorts().size() == 2, "üçüncü asker sınırı aşamaz")
	menu.escort_button(0).pressed.emit()
	check(um.escorts().size() == 1 and not menu.escort_button(2).disabled, "biri kapanınca üçüncü düğme açılır")
	for e in um.escorts():
		um.set_escort(e, false)
	# Ekipman sayfası
	menu.select_tab(ManagementMenu.TAB_EQUIPMENT)
	await _frames()
	check(menu.page_visible(ManagementMenu.TAB_EQUIPMENT) and menu.tab_button(ManagementMenu.TAB_EQUIPMENT).text == "Ekipman", "Ekipman sekmesi")
	var cat := Equipment.catalog()
	var rows := menu.equipment_rows()
	check(rows.size() == cat.size() and cat.size() == 8, "her ekipman için satır: %d" % rows.size())
	check(rows.all(func(r: Dictionary) -> bool: return not r.owned and r.name == "?" and r.icon == UiIcons.icon(&"unknown")), "bulunmayanlar ?")
	check(menu.equipment_header_text() == "Bulunan ekipman: 0/8", "başlık 0/8: %s" % menu.equipment_header_text())
	Equipment.grant(&"fener")
	await _frames(1)
	rows = menu.equipment_rows()
	var fener: Dictionary = {}
	for r in rows:
		if r.id == &"fener":
			fener = r
	var fd := Equipment.get_data(&"fener")
	check(not fener.is_empty() and fener.owned and fener.name == fd.display_name and fener.description == fd.description and fener.icon == fd.icon and fd.icon != null, "bulunan: simge, ad, açıklama")
	check(rows.filter(func(r: Dictionary) -> bool: return r.name == "?").size() == 7, "kalan 7 ekipman ?")
	check(menu.equipment_header_text() == "Bulunan ekipman: 1/8", "başlık 1/8")
	menu.close()
	Equipment.reset()
	m.sv.free()
	await _frames()

# --- Görev satırı ---
func _test_quest_lines() -> void:
	_reset()
	var m: Dictionary = await _map()
	var over: GameOverScreen = m.over
	over.show_stats({"day": 4, "rescued": 3, "zombies_killed": 25, "play_time_sec": 600.0, "quests_completed": 3})
	await _frames()
	check(over.row_text("quests") == "Tamamlanan görevler: %d" % maxi(3, _qm_completed()), "Game Over görev satırı: %s" % over.row_text("quests"))
	get_tree().paused = false
	GameState.stats["quests_completed"] = 6
	var ending: EndingScreen = m.ending
	ending.fade_time = 0.0
	ending.show_ending(&"yeni_safak", "Yeni Şafak", "Son.")
	await _frames()
	check(ending.quests_label_text() == "Tamamlanan görevler: %d" % maxi(6, _qm_completed()), "sonsöz görev satırı: %s" % ending.quests_label_text())
	check(not ending.stats_label_text().contains("görev"), "özet satırında görev tekrarlanmaz")
	ending.continue_playing()
	get_tree().paused = false
	m.sv.free()
	await _frames()

func _qm_completed() -> int:
	var qm := QuestManager.find(get_tree())
	return qm.completed_quests().size() if qm != null else 0

# --- İpuçları ---
func _test_hints() -> void:
	_reset()
	HintStore.reset()
	var m: Dictionary = await _map()
	var hints: HintOverlay = m.hints
	var um: UnitManager = m.um
	EventBus.unit_infected.emit(um.get_units()[0])
	Weather.set_forecast(Weather.RAIN)
	EventBus.equipment_found.emit(&"fener")
	check(hints.queued_hints() == ([&"infection", &"weather", &"equipment"] as Array[StringName]), "bağlamsal ipuçları sırada: %s" % str(hints.queued_hints()))
	EventBus.unit_infected.emit(um.get_units()[0])
	check(hints.queued_hints().size() == 3, "aynı ipucu iki kez sıraya girmez")
	check(not hints.request_hint(&"yok_boyle"), "bilinmeyen ipucu yok sayılır")
	for id in [&"morale", &"infection", &"weather", &"secret", &"equipment", &"population"]:
		check(HintOverlay.context_text(id) != "", "ipucu metni: %s" % id)
	# Gösterim: sıradaki ilk ipucu, bekleme dolunca
	hints._process(hints.context_delay + 0.1)
	check(hints.is_showing() and hints.current_text() == HintOverlay.context_text(&"infection"), "enfeksiyon ipucu gösterilir: %s" % hints.current_text())
	check(HintStore.is_seen(&"infection"), "gösterilen ipucu görüldü sayılır")
	check(not hints.request_hint(&"infection"), "görülmüş ipucu bir daha istenmez")
	Settlement.add_morale(-1.0, "Yiyecek yetmedi")
	check(hints.queued_hints().has(&"morale"), "moral olayı ipucu ister")
	m.sv.free()
	HintStore.reset()
	await _frames()

# --- İngilizce: Türkçe kalmasın, taşma olmasın (Y1 yöntemi) ---
func _test_english() -> void:
	var y1: Node = Y1.new()
	add_child(y1)
	y1._load_catalog()
	Settings.language = "en"
	TranslationServer.set_locale("en")
	for size in ASPECTS:
		await _english_at(y1, size)
	failures += int(y1.failures)
	Settings.language = "tr"
	TranslationServer.set_locale("tr")
	y1.queue_free()
	await _frames()

func _english_at(y1: Node, size: Vector2i) -> void:
	_reset()
	var m: Dictionary = await _map(size)
	var vp := Vector2(size)
	var tag := " %s" % size
	var hud: Hud = m.hud
	var menu: ManagementMenu = m.menu
	var um: UnitManager = m.um
	# Doldurulmuş durum: moral olayları, yağmur/sis, enfekte, eşlik, Telsiz Yükselticisi, ekipman
	for r in ManagementMenu.MORALE_REASONS:
		Settlement.add_morale(-6.0, r)
	Weather.set_current(Weather.RAIN)
	Weather.set_forecast(Weather.FOG)
	Equipment.grant(&"telsiz_yukseltici")
	Equipment.grant(&"sahra_cantasi")
	var units: Array = um.get_units()
	var sick: Unit = units[0]
	sick.infected = true
	sick.infected_days = 1
	EventBus.unit_infected.emit(sick)
	EventBus.unit_infection_warning.emit(sick, 1)
	EventBus.bag_deposited.emit({Const.RES_WOOD: 6, Const.RES_METAL: 2})
	EventBus.secret_found.emit(&"orman", &"x")
	await _frames()
	check(hud.morale_text() != "" and not hud.wave_sides_shown().is_empty(), "İngilizce HUD dolu" + tag)
	check(y1.check_english(hud, "B1 HUD" + tag) >= 10, "HUD'da denetlenen metin var" + tag)
	y1.check_overflow(hud, vp, "B1 HUD" + tag)
	menu.open()
	await _frames(2)
	check(menu.tab_button(ManagementMenu.TAB_EQUIPMENT).text == "Gear", "Ekipman sekmesi İngilizce: %s" % menu.tab_button(ManagementMenu.TAB_EQUIPMENT).text)
	check(menu.morale_line().begins_with("Morale: "), "moral satırı İngilizce: %s" % menu.morale_line())
	for t in [ManagementMenu.TAB_UNITS, ManagementMenu.TAB_BUILDINGS, ManagementMenu.TAB_EQUIPMENT]:
		menu.select_tab(t)
		await _frames(2)
		check(y1.check_english(menu, "B1 yönetim/%s%s" % [t, tag]) >= 10, "yönetimde denetlenen metin var: %s%s" % [t, tag])
		y1.check_overflow(menu, vp, "B1 yönetim/%s%s" % [t, tag])
	# Sekme düğmeleri: yedisi de metni taşırmadan sığar
	for t in ManagementMenu.TABS:
		var b := menu.tab_button(t[0])
		if b.visible:
			check(Y1._text_width(b) <= b.size.x + 1.0, "sekme metni sığar: %s (%d > %d)%s" % [b.text, int(Y1._text_width(b)), int(b.size.x), tag])
	menu.close()
	# İpucu balonu (İngilizce bağlamsal ipucu)
	var hints: HintOverlay = m.hints
	for id in [&"infection", &"weather", &"secret", &"population", &"morale", &"equipment"]:
		hints.show_hint(id)
		await _frames(2)
		y1.check_english(hints, "B1 ipucu %s%s" % [id, tag])
		y1.check_overflow(hints, vp, "B1 ipucu %s%s" % [id, tag])
	# Game Over
	var over: GameOverScreen = m.over
	over.show_stats({"day": 4, "rescued": 3, "zombies_killed": 25, "play_time_sec": 600.0, "quests_completed": 2})
	await _frames(2)
	check(over.row_text("quests").begins_with("Quests completed: "), "Game Over görev satırı İngilizce: %s" % over.row_text("quests"))
	y1.check_english(over, "B1 game over" + tag)
	y1.check_overflow(over, vp, "B1 game over" + tag)
	get_tree().paused = false
	Equipment.reset()
	m.sv.free()
	HintStore.reset()
	await _frames(2)
