extends Node
## R. Arayüz 3 testleri: diyalog kutusu (kuyruk, seçim, duraklatma, dokunmatik engeli), görev ve belge ekranı,
## HUD görev satırı, geliştirme ve araştırma düğmeleri, araç yolculuk listesi, final ekranı.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const QM_SCENE := preload("res://scenes/systems/quest_manager.tscn")
const RM_SCENE := preload("res://scenes/systems/research_manager.tscn")
const DIALOGUE_SCENE := preload("res://scenes/ui/dialogue_box.tscn")
const MENU_SCENE := preload("res://scenes/ui/management_menu.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const VEHICLE_MENU_SCENE := preload("res://scenes/ui/vehicle_menu.tscn")
const ENDING_SCENE := preload("res://scenes/ui/ending_screen.tscn")
const VEHICLE := preload("res://scenes/world/vehicle/vehicle.tscn")
const WALL := preload("res://data/buildings/wall.tres")
const ENG := preload("res://data/buildings/engineering_workshop.tres")
const DESK := preload("res://data/buildings/research_desk.tres")

var failures := 0
var _finished: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _on_finished(id: StringName, choice: int) -> void:
	_finished.append([id, choice])

func _reset() -> void:
	get_tree().paused = false
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	JobBoard.reset()
	StoryState.reset()
	TechManager.reset()
	RegionManager.reset()

func run() -> int:
	await _frames()
	_reset()
	await _test_dialogue_queue()
	await _test_dialogue_pause_and_touch()
	await _test_quests_hud_and_documents()
	await _test_upgrade_buttons()
	await _test_research_page()
	await _test_vehicle_menu()
	await _test_ending()
	_test_layout()
	_reset()
	return failures

## Diyalog kutusunu, kardeşi sahte TouchControls ile bir "UI" düğümüne koyar.
func _make_ui() -> Dictionary:
	var ui := Node.new()
	var touch := Control.new()
	touch.name = "TouchControls"
	ui.add_child(touch)
	var box: DialogueBox = DIALOGUE_SCENE.instantiate()
	ui.add_child(box)
	add_child(ui)
	return {"ui": ui, "box": box, "touch": touch}

# --- Diyalog kuyruğu ---
func _test_dialogue_queue() -> void:
	var m := _make_ui()
	var box: DialogueBox = m.box
	_finished.clear()
	EventBus.dialogue_finished.connect(_on_finished)
	var a := DialogueData.make(&"a", [["Ece", "Merhaba."], ["", "Rüzgâr esiyor."]])
	var b := DialogueData.make(&"b", [["Kemal", "Ne yapacağız?"]], PackedStringArray(["Yardım et", "Zorla"]))
	EventBus.dialogue_requested.emit(a)
	EventBus.dialogue_requested.emit(b)
	check(box.visible and box.current_id() == &"a" and box.queue_size() == 1, "ilk diyalog gösterilir, ikincisi kuyrukta")
	check(box.speaker_text() == "Ece" and box.body_text() == "Merhaba.", "ilk satır: konuşan ve metin")
	box.advance()
	check(box.speaker_text() == "" and box.body_text() == "Rüzgâr esiyor.", "ikinci satır: anlatıcı (konuşan yok)")
	check(_finished.is_empty(), "a bitmeden finished yok")
	box.advance()
	check(_finished == [[&"a", -1]], "a bitti, seçimsiz: -1 (%s)" % [_finished])
	check(box.current_id() == &"b" and box.queue_size() == 0, "sıradaki diyalog b açıldı")
	check(box.speaker_text() == "Kemal" and box.choice_count() == 0, "seçenekler son satırdan sonra")
	box.advance()
	check(box.choice_count() == 2 and box.choice_button(0).text == "Yardım et", "iki seçenek düğmesi")
	check(box.choice_button(0).custom_minimum_size.y >= 32.0 and box.choice_button(1).custom_minimum_size.y >= 32.0, "seçenek düğmeleri en az 32 px")
	box.advance()
	check(box.current_id() == &"b" and box.choice_count() == 2, "seçenek varken dokunmak geçmez")
	box.choice_button(1).pressed.emit()
	check(_finished == [[&"a", -1], [&"b", 1]], "b seçim 1 ile bitti: %s" % [_finished])
	check(not box.visible and not box.is_busy(), "kuyruk bitince kutu kapanır")
	# Tek satır + tek istek sırada: tekrar girişe dayanıklı (bitiş işleyicisi yeni diyalog ister).
	var chain := func(id: StringName, _c: int) -> void:
		if id == &"c1":
			EventBus.dialogue_requested.emit(DialogueData.make(&"c2", [["Ece", "Zincir."]]))
	EventBus.dialogue_finished.connect(chain)
	_finished.clear()
	EventBus.dialogue_requested.emit(DialogueData.make(&"c1", [["Ece", "Bir."]]))
	box.advance()
	check(box.current_id() == &"c2", "bitiş işleyicisinin istediği diyalog sırayla açılır")
	box.advance()
	check(_finished == [[&"c1", -1], [&"c2", -1]], "zincir sırayla bitti: %s" % [_finished])
	EventBus.dialogue_finished.disconnect(chain)
	# Boş diyalog takılmaz.
	EventBus.dialogue_requested.emit(DialogueData.make(&"bos", []))
	check(_finished.back() == [&"bos", -1] and not box.is_busy(), "satırsız diyalog hemen biter")
	# Sıfır seçenekli diyalog yalnızca seçenekle de gösterilebilir.
	_finished.clear()
	var only_choice := DialogueData.make(&"sec", [], PackedStringArray(["Evet", "Hayır"]))
	EventBus.dialogue_requested.emit(only_choice)
	check(box.choice_count() == 2, "satırsız ama seçenekli diyalog seçenekleri gösterir")
	box.choose(0)
	check(_finished == [[&"sec", 0]], "seçim 0")
	# Geçersiz kaynak yok sayılır.
	EventBus.dialogue_requested.emit(DialogueData.new())
	box.abort()
	EventBus.dialogue_finished.disconnect(_on_finished)
	m.ui.queue_free()
	await _frames()

# --- Duraklatma ve dokunmatik engeli ---
func _test_dialogue_pause_and_touch() -> void:
	var m := _make_ui()
	var box: DialogueBox = m.box
	var touch: Control = m.touch
	_finished.clear()
	EventBus.dialogue_finished.connect(_on_finished)
	var normal := DialogueData.make(&"n", [["Ece", "Normal."]])
	EventBus.dialogue_requested.emit(normal)
	check(not get_tree().paused, "pauses_game kapalıyken oyun durmaz")
	check(touch.visible and not box.controls_hidden() and not box.is_blocking(), "oyunu durdurmayan diyalog kontrolleri gizlemez")
	box.advance()
	var pausing := DialogueData.make(&"p", [["Ece", "Karar zamanı."]], PackedStringArray(["Tamam"]))
	pausing.pauses_game = true
	EventBus.dialogue_requested.emit(pausing)
	check(get_tree().paused and box.process_mode == Node.PROCESS_MODE_ALWAYS, "pauses_game oyunu durdurur, kutu ALWAYS")
	check(not touch.visible and box.controls_hidden() and box.is_blocking(), "duraklatan diyalogda dokunmatik kontroller gizli")
	box.advance()
	box.choose(0)
	check(not get_tree().paused and touch.visible, "bitince oyun devam eder")
	# İki diyalog: duraklatan, ardından normal: arada oyun açılır.
	var p2 := DialogueData.make(&"p2", [["Ece", "Dur."]])
	p2.pauses_game = true
	EventBus.dialogue_requested.emit(p2)
	EventBus.dialogue_requested.emit(DialogueData.make(&"n2", [["Ece", "Devam."]]))
	check(get_tree().paused, "birinci diyalog duraklatır")
	box.advance()
	check(box.current_id() == &"n2" and not get_tree().paused and touch.visible, "duraklatmayan sıradaki diyaloğa geçince oyun ve kontroller açılır")
	box.advance()
	# Yönetim ekranı açıkken biten diyalog oyunu açmaz.
	var menu: ManagementMenu = MENU_SCENE.instantiate()
	menu.name = "ManagementMenu"
	m.ui.add_child(menu)
	await _frames()
	var p3 := DialogueData.make(&"p3", [["Ece", "Menü açık."]])
	p3.pauses_game = true
	EventBus.dialogue_requested.emit(p3)
	menu.open()
	box.advance()
	check(menu.is_open() and get_tree().paused, "menü açıkken diyalog bitince oyun açılmaz")
	menu.close()
	check(not get_tree().paused, "menü kapanınca oyun devam eder")
	# Oyun bitince kuyruk temizlenir.
	EventBus.dialogue_requested.emit(DialogueData.make(&"g", [["Ece", "Son."]]))
	EventBus.game_over.emit({})
	check(not box.is_busy() and not box.visible and touch.visible, "game_over diyaloğu kapatır")
	get_tree().paused = false
	EventBus.dialogue_finished.disconnect(_on_finished)
	m.ui.queue_free()
	await _frames()

# --- Görev ekranı, HUD satırı, belgeler ---
func _test_quests_hud_and_documents() -> void:
	_reset()
	var qm: QuestManager = QM_SCENE.instantiate()
	qm.auto_begin = false
	qm.quest_dir = ""
	qm.document_dir = ""
	add_child(qm)
	var main_q := QuestData.new()
	main_q.id = &"t_ana"
	main_q.title = "Kasaba Kurtarma"
	main_q.description = "Kasaba'yı güvene al."
	main_q.is_main = true
	main_q.objectives.append(QuestObjective.make(QuestObjective.SURVIVE_NIGHTS, "", 3, "Geceleri geç"))
	main_q.objectives.append(QuestObjective.make(QuestObjective.FLAG, "t_bayrak", 1, "Bayrağı kaldır"))
	qm.register(main_q)
	var side_q := QuestData.new()
	side_q.id = &"t_yan"
	side_q.title = "Yan İş"
	side_q.objectives.append(QuestObjective.make(QuestObjective.FLAG, "t_yan_bayrak", 1, "Yan hedef"))
	qm.register(side_q)

	var hud: Hud = HUD_SCENE.instantiate()
	add_child(hud)
	var menu: ManagementMenu = MENU_SCENE.instantiate()
	add_child(menu)
	await _frames()
	check(hud.quest_text() == "", "görev yokken HUD satırı boş/gizli")
	check(qm.start(&"t_ana"), "ana görev başladı")
	check(hud.quest_text() == "Görev: Geceleri geç 0/3", "HUD hedef + ilerleme: '%s'" % hud.quest_text())
	check(hud.notice_count() >= 1 and hud.notice_text(hud.notice_count() - 1) == "Yeni görev: Kasaba Kurtarma", "görev başlayınca bildirim: '%s'" % hud.notice_text(hud.notice_count() - 1))
	EventBus.day_started.emit(2)
	check(hud.quest_text() == "Görev: Geceleri geç 1/3", "ilerleme sinyali satırı günceller: '%s'" % hud.quest_text())
	EventBus.day_started.emit(3)
	EventBus.day_started.emit(4)
	check(hud.quest_text() == "Görev: Bayrağı kaldır", "sonraki hedefe geçince satır değişir; tek adımlıkta p/g yok: '%s'" % hud.quest_text())
	# Yan görev varken ana görev öncelikli.
	qm.start(&"t_yan")
	check(hud.quest_text() == "Görev: Bayrağı kaldır", "ana görev yan görevden önce")
	# Görev ekranı
	menu.open()
	menu.select_tab(ManagementMenu.TAB_QUESTS)
	var qp := menu.quest_page()
	var lines := qp.quest_lines()
	check(lines.has("Ana görev") and lines.has("Kasaba Kurtarma") and lines.has("Yan görevler") and lines.has("Yan İş"), "ana ve yan görev başlıkları: %s" % [lines])
	check(lines.has("  ✓ Geceleri geç") and lines.has("  ► Bayrağı kaldır"), "biten hedef ✓, etkin hedef ►: %s" % [lines])
	check(not lines.has("Tamamlananlar"), "tamamlanan yok")
	menu.close()
	# Görev bitişi
	StoryState.set_flag(&"t_bayrak")
	check(qm.is_completed(&"t_ana"), "ana görev bitti")
	check(hud.quest_text() == "Görev: Yan hedef", "ana görev bitince etkin olan yan görev gösterilir: '%s'" % hud.quest_text())
	var found := false
	for i in hud.notice_count():
		found = found or hud.notice_text(i) == "Görev tamamlandı: Kasaba Kurtarma"
	check(found, "görev bitince kısa bildirim")
	menu.open()
	check(menu.quest_page().quest_lines().has("Tamamlananlar") and menu.quest_page().quest_lines().has("✓ Kasaba Kurtarma"), "tamamlananlar listesi")
	# Belgeler
	var qp2 := menu.quest_page()
	qp2.select_sub(QuestPage.SUB_DOCS)
	check(qp2.document_count() == 0, "belge yokken liste boş")
	var doc := DocumentData.make(&"t_belge", "Karantina Emri", "Satır 1\nSatır 2\n".repeat(40), &"kasaba")
	qm.add_document(doc)
	check(qp2.document_count() == 1, "belge bulununca listeye girer (menü açıkken güncellenir)")
	check(qp2.document_button(0).text == "Karantina Emri" and qp2.document_button(0).custom_minimum_size.y >= 32.0, "belge düğmesi adı ve boyutu")
	qp2.document_button(0).pressed.emit()
	check(qp2.reader_title() == "Karantina Emri" and qp2.reader_text().begins_with("Satır 1"), "okuyucu başlık ve metin")
	check(qp2.reader_scroll().horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and qp2.reader_scroll().get_child(0) is Label, "okuyucu kaydırılabilir kapsayıcıda")
	menu.close()
	menu.free()
	hud.free()
	qm.remove_from_group(QuestManager.GROUP)
	qm.remove_from_group(Const.GROUP_SAVEABLE)
	qm.free()
	_reset()

# --- Geliştirme düğmeleri ---
func _site(data: BuildingData, site_name: String, x: float) -> BuildSite:
	var s: BuildSite = SITE_SCENE.instantiate()
	s.name = site_name
	s.building_data = data
	s.position = Vector2(x, 0)
	add_child(s)
	return s

func _build(s: BuildSite) -> void:
	s.interact(null)
	if s.job:
		s.job.add_work(s.job.work_required)

func _test_upgrade_buttons() -> void:
	_reset()
	var menu: ManagementMenu = MENU_SCENE.instantiate()
	add_child(menu)
	await _frames()
	ResourceManager.add(Const.RES_WOOD, 50)
	ResourceManager.add(Const.RES_METAL, 50)
	var site := _site(WALL, "UpWall", 200.0)
	menu.open()
	check(menu.upgrade_button_count() == 0, "inşa edilmemiş noktada geliştirme düğmesi yok")
	menu.close()
	_build(site)
	check(site.state == BuildSite.State.BUILT and site.level() == 1, "duvar kuruldu Sv.1")
	ResourceManager.reset()
	# Başlangıç stoğu 2. seviyeye yeter; eksik durumu için boşalt.
	for t in [Const.RES_WOOD, Const.RES_METAL]:
		ResourceManager.spend({t: ResourceManager.get_amount(t)})
	menu.open()
	check(menu.upgrade_button_count() == 1, "kurulu binada geliştirme düğmesi")
	var info := ManagementMenu.upgrade_info(site)
	check(String(info[0]).contains("Sv.1/3") and String(info[0]).contains("Sv.2") and String(info[0]).contains("10 odun"), "seviye, sonraki seviye ve maliyet: '%s'" % info[0])
	check(String(info[0]).contains("can ×1.5"), "etki metni: '%s'" % info[0])
	check(String(info[0]).contains("eksik") and menu.upgrade_button(0).disabled, "kaynak eksik: neden yazılır, düğme pasif: '%s'" % info[0])
	check(menu.upgrade_button(0).custom_minimum_size.y >= 32.0, "geliştir düğmesi en az 32 px")
	ResourceManager.add(Const.RES_WOOD, 20)
	ResourceManager.add(Const.RES_METAL, 20)
	menu.close()
	menu.open()
	check(not menu.upgrade_button(0).disabled, "kaynak yeterli: düğme aktif")
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	menu.upgrade_button(0).pressed.emit()
	check(site.is_upgrading(), "düğme start_upgrade çağırdı")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood - 10, "maliyet ödendi")
	check(String(ManagementMenu.upgrade_info(site)[0]).contains("geliştiriliyor"), "geliştirme sürerken yüzde gösterilir")
	check(menu.upgrade_button_count() == 1 and menu.upgrade_button(0).disabled, "geliştirilirken düğme pasif")
	site.job.add_work(site.job.work_required)
	menu.close()
	menu.open()
	check(site.level() == 2 and String(ManagementMenu.upgrade_info(site)[0]).contains("Sv.2/3"), "seviye 2 yansır")
	# Sv.3 araştırma ister.
	var info3 := ManagementMenu.upgrade_info(site)
	check(String(info3[0]).contains("araştırması gerekli"), "araştırma şartı nedeni: '%s'" % info3[0])
	check(menu.upgrade_button(0).disabled, "araştırma yokken düğme pasif")
	menu.close()
	menu.free()
	site.queue_free()
	await _frames()
	_reset()

# --- Araştırma ekranı ---
func _test_research_page() -> void:
	_reset()
	var rm: ResearchManager = RM_SCENE.instantiate()
	add_child(rm)
	var menu: ManagementMenu = MENU_SCENE.instantiate()
	add_child(menu)
	await _frames()
	var page := menu.research_page()
	menu.open()
	menu.select_tab(ManagementMenu.TAB_RESEARCH)
	check(page.row_ids().size() == rm.all_research().size(), "her araştırma için satır (%d)" % page.row_ids().size())
	check(page.warning_text().contains("Araştırma Masası"), "masa yoksa uyarı: '%s'" % page.warning_text())
	check(page.row_title(&"ilk_yardim").get_theme_color("font_color") == UiStyle.PAPER, "uygun araştırma normal renkte")
	check(page.row_title(&"celik_takviye").get_theme_color("font_color") == UiStyle.STONE_MID, "kilitli araştırma soluk")
	check(page.row_button(&"ilk_yardim").visible and page.row_button(&"ilk_yardim").disabled, "masa yokken Başlat pasif")
	check(page.row_info(&"ilk_yardim").contains("Araştırma Masası gerekli"), "başlatılamama nedeni: '%s'" % page.row_info(&"ilk_yardim"))
	check(not page.row_button(&"celik_takviye").visible, "kilitli araştırmada Başlat yok")
	check(page.row_info(&"celik_takviye").contains("Önce:"), "kilitli neden ön şart: '%s'" % page.row_info(&"celik_takviye"))
	# Masayı kur.
	menu.close()
	for t in Const.ALL_RESOURCES:
		ResourceManager.add(t, 200)
	var eng := _site(ENG, "RsEng", -300.0)
	var desk := _site(DESK, "RsDesk", -185.0)
	_build(eng)
	_build(desk)
	check(rm.has_desk(), "masa kuruldu")
	menu.open()
	check(page.warning_text() == "", "masa varken uyarı yok")
	var btn := page.row_button(&"ilk_yardim")
	check(not btn.disabled and btn.custom_minimum_size.y >= 32.0, "masa + kaynak: Başlat aktif ve ≥32 px")
	var food := ResourceManager.get_amount(Const.RES_FOOD)
	btn.pressed.emit()
	check(rm.active() == &"ilk_yardim", "Başlat ResearchManager.start çağırdı")
	check(ResourceManager.get_amount(Const.RES_FOOD) < food, "maliyet ödendi")
	check(page.row_title(&"ilk_yardim").get_theme_color("font_color") == UiStyle.LAMP and not page.row_button(&"ilk_yardim").visible, "sürüyor: renk LAMP, Başlat yok")
	check(page.active_text() == "Sürüyor: İlk Yardım Eğitimi" and page.cancel_button().visible, "aktif araştırma adı ve İptal")
	check(page.row_info(&"asker_egitimi").contains("Başka araştırma sürüyor"), "diğerleri: başka araştırma sürüyor")
	check(page.row_button(&"asker_egitimi").disabled, "aktifken diğerleri başlatılamaz")
	# İlerleme çubuğu
	var j := rm.current_job()
	j.add_work(j.work_required * 0.5)
	page.update_progress()
	check(absf(page.progress_ratio() - 0.5) < 0.02, "ilerleme çubuğu %%50 (%.2f)" % page.progress_ratio())
	# İptal: iade
	page.cancel_button().pressed.emit()
	check(rm.active() == &"" and ResourceManager.get_amount(Const.RES_FOOD) == food, "İptal ResearchManager.cancel çağırdı, tam iade")
	check(page.active_text() == "Aktif araştırma yok" and not page.cancel_button().visible, "iptal sonrası çubuk gizli")
	# Bitiş rengi
	page.row_button(&"ilk_yardim").pressed.emit()
	rm.current_job().add_work(rm.current_job().work_required)
	menu.close()
	menu.open()
	check(rm.is_done(&"ilk_yardim") and page.row_title(&"ilk_yardim").get_theme_color("font_color") == UiStyle.GOOD, "bitti: renk GOOD")
	check(page.row_title(&"ilk_yardim").text.contains("bitti") and not page.row_button(&"ilk_yardim").visible, "bitti etiketi, Başlat yok")
	menu.close()
	menu.free()
	eng.queue_free()
	desk.queue_free()
	rm.queue_free()
	await _frames()
	_reset()

# --- Araç yolculuk listesi ---
func _region(id: StringName, x: float, w: float, open: bool) -> Region:
	var r := Region.new()
	r.id = id
	r.width = w
	r.unlocked_by_default = open
	r.position = Vector2(x, 0)
	add_child(r)
	return r

func _test_vehicle_menu() -> void:
	_reset()
	var home := _region(&"p_home", -1000, 2000, true)
	var right := _region(&"p_right", 1000, 3000, true)
	var far := _region(&"p_far", 4000, 3000, true)
	var locked := _region(&"p_left", -4000, 3000, false)
	var player := CharacterBody2D.new()
	player.add_to_group(Const.GROUP_PLAYER)
	add_child(player)
	StoryState.set_flag(&"arac_onarildi")
	var vm: VehicleMenu = VEHICLE_MENU_SCENE.instantiate()
	add_child(vm)
	var v := VEHICLE.instantiate() as Vehicle
	add_child(v)
	await _frames()
	ResourceManager.set_capacity(Const.RES_FUEL, -1)
	ResourceManager.spend({Const.RES_FUEL: ResourceManager.get_amount(Const.RES_FUEL)})
	check(v.menu_available(), "yolculuk ekranı dinliyor")
	var selector := v.get_node("Selector") as VehiclePoint
	check(not selector.visible and not selector.can_interact(null), "hedef tabelası gizli ve etkileşimsiz")
	var drive := v.get_node("Drive") as VehiclePoint
	check(drive.get_prompt() == "Sür: hedef seç", "Sür noktası hedef seçtirir: '%s'" % drive.get_prompt())
	drive.interact(null)
	check(vm.is_open() and get_tree().paused, "Sür noktasına dokunmak listeyi açar, oyun durur")
	check(v.at_home(), "liste açılınca araç yola çıkmaz")
	check(vm.destination_ids() == [&"p_right", &"p_far"], "hedefler yakından uzağa, kilitli yok: %s" % [vm.destination_ids()])
	check(vm.destination_button(&"p_right").text.contains("p_right") and vm.destination_button(&"p_right").text.contains("%d yakıt" % v.fuel_cost(&"p_right")), "bölge adı ve yakıt maliyeti: '%s'" % vm.destination_button(&"p_right").text)
	check(vm.destination_button(&"p_right").disabled and vm.reason_text(&"p_right").contains("yakıt eksik"), "yakıt yok: pasif ve neden: '%s'" % vm.reason_text(&"p_right"))
	check(vm.destination_button(&"p_right").custom_minimum_size.y >= 32.0, "hedef düğmesi ≥32 px")
	vm.select_destination(&"p_right")
	check(v.at_home() and vm.is_open(), "yakıtsız seçim yolculuk yapmaz")
	# Yakıt: yakın bölgeye yeter, uzağa yetmez.
	var near_cost := v.fuel_cost(&"p_right")
	ResourceManager.add(Const.RES_FUEL, near_cost)
	check(v.fuel_cost(&"p_far") > near_cost, "uzak bölge daha pahalı")
	check(not vm.destination_button(&"p_right").disabled and vm.reason_text(&"p_right") == "", "yakıt yeter: aktif, neden yok")
	check(vm.destination_button(&"p_far").disabled and vm.reason_text(&"p_far").contains("yakıt eksik"), "uzak: neden yakıt eksik: '%s'" % vm.reason_text(&"p_far"))
	check(vm.fuel_text() == "Yakıt: %d" % near_cost, "yakıt göstergesi: '%s'" % vm.fuel_text())
	# Gece
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	vm.refresh()
	check(vm.destination_button(&"p_right").disabled and vm.reason_text(&"p_right") == "Yalnız gündüz", "gece neden: yalnız gündüz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	vm.refresh()
	# Seçim
	var traveled: Array = []
	var cb := func(id: StringName) -> void: traveled.append(id)
	EventBus.vehicle_traveled.connect(cb)
	vm.destination_button(&"p_right").pressed.emit()
	check(v.location == &"p_right" and traveled == [&"p_right"], "seçilince travel_to çağrıldı")
	check(not vm.is_open() and not get_tree().paused, "yolculuktan sonra ekran kapanır, oyun devam eder")
	check(ResourceManager.get_amount(Const.RES_FUEL) == 0, "yakıt harcandı")
	EventBus.vehicle_traveled.disconnect(cb)
	# Kapat düğmesi
	v.return_home()
	vm.open(v)
	vm.close_button().pressed.emit()
	check(not vm.is_open() and not get_tree().paused, "Kapat düğmesi")
	# Menü yokken (arayüzsüz sahne) eski davranış: seçili hedefe gider.
	vm.free()
	check(not v.menu_available(), "ekran yokken menu_available false")
	v.free()
	for r in [home, right, far, locked]:
		r.free()
	player.free()
	_reset()

# --- Final ekranı ---
func _test_ending() -> void:
	_reset()
	GameState.stats["rescued"] = 7
	GameState.stats["zombies_killed"] = 42
	GameState.stats["quests_completed"] = 5
	GameState.stats["play_time_sec"] = 125.0
	var m := _make_ui()
	var box: DialogueBox = m.box
	var ending: EndingScreen = ENDING_SCENE.instantiate()
	ending.fade_time = 0.0
	m.ui.add_child(ending)
	await _frames()
	check(not ending.visible, "başta gizli")
	# Diyalog açıkken final bekler.
	EventBus.dialogue_requested.emit(DialogueData.make(&"son", [["Ece", "Son söz."]]))
	EventBus.story_ending_reached.emit(&"yeni_safak", "Yeni Şafak", "Uzun bir sonsöz.\n".repeat(30))
	check(not ending.is_shown(), "açık diyalog varken final beklemede")
	box.advance()
	check(ending.is_shown() and ending.visible, "diyalog bitince final gösterilir")
	check(get_tree().paused, "final oyunu durdurur")
	check(ending.title_text() == "Yeni Şafak" and ending.epilogue_text().begins_with("Uzun bir sonsöz."), "başlık ve sonsöz")
	check(ending.ending_id() == &"yeni_safak", "bitiş kimliği")
	await _frames()
	check(Rect2(Vector2.ZERO, ending.get_viewport_rect().size).encloses(ending.panel_rect()), "uzun sonsöz panele sığar, kaydırılır (%s)" % ending.panel_rect())
	check(ending.epilogue_scroll().get_child(0) is Label and ending.epilogue_scroll().horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "sonsöz kaydırılabilir")
	var st := ending.stats_label_text()
	check(st.contains("Kurtarılan 7") and st.contains("Öldürülen zombi 42") and st.contains("02:05"), "istatistik özeti: '%s'" % st)
	check(ending.quests_label_text() == "Tamamlanan görevler: 5", "görev satırı (B1): '%s'" % ending.quests_label_text())
	check(ending.new_game_button().custom_minimum_size.y >= 32.0 and ending.continue_button().custom_minimum_size.y >= 32.0, "düğmeler ≥32 px")
	# Devam Et
	ending.continue_button().pressed.emit()
	check(not ending.visible and not get_tree().paused, "Devam Et: ekran kapanır, oyun sürer")
	# Yeni Oyun: game_restart_requested yayılır (GameState.restart sahneyi yeniden yüklerdi; burada dinleyici yok).
	var restarts := [0]
	var cb := func() -> void: restarts[0] += 1
	EventBus.game_restart_requested.connect(cb)
	# Test sahnesini yeniden yüklememek için GameState.restart bağlantısını geçici koparıp sonra geri kuruyoruz.
	var gs_restart := Callable(GameState, "restart")
	var had_gs := EventBus.game_restart_requested.is_connected(gs_restart)
	if had_gs:
		EventBus.game_restart_requested.disconnect(gs_restart)
	EventBus.story_ending_reached.emit(&"kapali_kapilar", "Kapalı Kapılar", "Son.")
	check(ending.is_shown() and ending.title_text() == "Kapalı Kapılar", "devamdan sonra yeni final gösterilebilir")
	ending.new_game_button().pressed.emit()
	check(restarts[0] == 1, "Yeni Oyun game_restart_requested yayar")
	EventBus.game_restart_requested.disconnect(cb)
	if had_gs:
		EventBus.game_restart_requested.connect(gs_restart)
	get_tree().paused = false
	m.ui.queue_free()
	await _frames()
	_reset()

# --- Yerleşim: ekrana sığma ve dokunmatik düğme boyutu ---
func _test_layout() -> void:
	var m := _make_ui()
	var box: DialogueBox = m.box
	EventBus.dialogue_requested.emit(DialogueData.make(&"l", [["Ece", "Uzun bir konuşma metni. ".repeat(12)]], PackedStringArray(["Bir", "İki", "Üç"])))
	box.advance()
	var r := box.panel_rect()
	var vp := box.get_viewport_rect().size
	check(r.position.x >= 0.0 and r.end.x <= vp.x and r.position.y >= 0.0 and r.end.y <= vp.y, "diyalog paneli yatayda ekrana sığar (%s)" % r)
	box.abort()
	m.ui.queue_free()
	var vm: VehicleMenu = VEHICLE_MENU_SCENE.instantiate()
	add_child(vm)
	var vr := vm.panel_rect()
	check(Rect2(Vector2.ZERO, vm.get_viewport_rect().size).encloses(vr), "yolculuk paneli ekrana sığar (%s)" % vr)
	vm.free()

