extends Node
## E. Arayüz testleri: HUD güncellemesi ve yerleşimi, yönetim ekranı (aç/kapa, duraklatma,
## sahte UnitManager, null durumu, bina listesi), Game Over (istatistikler, yeniden başlatma sinyali).

var failures := 0

## MIMARI "Birlik yönetimi sözleşmesi"ni taklit eden sahte UnitManager.
class FakeUnitManager extends Node:
	var counts := {Const.ROLE_WORKER: 2, Const.ROLE_SOLDIER: 1}
	var allow := true
	var calls: Array = []
	func get_counts() -> Dictionary:
		return counts.duplicate()
	func can_change_role(from_role: StringName, _to_role: StringName) -> bool:
		return allow and int(counts.get(from_role, 0)) > 0
	func change_role(from_role: StringName, to_role: StringName) -> bool:
		if not can_change_role(from_role, to_role):
			return false
		calls.append([from_role, to_role])
		counts[from_role] -= 1
		counts[to_role] = int(counts.get(to_role, 0)) + 1
		return true

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _action_event(pressed: bool) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = &"open_menu"
	ev.pressed = pressed
	return ev

func run() -> int:
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	get_tree().paused = false
	_test_style()
	_test_hud()
	_test_layout()
	_test_menu()
	_test_menu_units()
	_test_menu_sites()
	_test_game_over()
	_test_scene_wiring()
	get_tree().paused = false
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	return failures

func _test_style() -> void:
	check(UiStyle.format_clock(6.0) == "06:00", "saat biçimi 06:00")
	check(UiStyle.format_clock(20.5) == "20:30", "saat biçimi 20:30")
	check(UiStyle.format_clock(24.0) == "00:00", "saat 24 -> 00:00")
	check(UiStyle.format_duration(125.0) == "02:05", "süre biçimi dk:sn")
	check(UiStyle.format_duration(-3.0) == "00:00", "negatif süre 0")
	check(UiStyle.MIN_BUTTON_HEIGHT >= 32.0 and UiStyle.FONT_SIZE >= 10, "düğme ve yazı boyutu alt sınırı")
	var b := UiStyle.make_button("x")
	check(b.custom_minimum_size.y >= 32.0, "düğme en az 32 px")
	b.free()

func _test_hud() -> void:
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	check(hud.resource_text(Const.RES_WOOD) == "Odun %d" % Balance.STARTING_RESOURCES[Const.RES_WOOD], "HUD başlangıç odunu")
	check(hud.resource_text(Const.RES_METAL) == "Metal %d" % Balance.STARTING_RESOURCES[Const.RES_METAL], "HUD başlangıç metali")
	# K ile 6 kaynağın hepsi görünür (eski beklenti: yiyecek gizli).
	check(hud.resource_text(Const.RES_FOOD) == "Yiyecek %d" % ResourceManager.get_amount(Const.RES_FOOD), "yiyecek HUD'da görünür")
	ResourceManager.add(Const.RES_WOOD, 5)
	check(hud.resource_text(Const.RES_WOOD) == "Odun %d" % (Balance.STARTING_RESOURCES[Const.RES_WOOD] + 5), "odun artınca HUD güncellenir")
	ResourceManager.add(Const.RES_METAL, 3)
	check(hud.resource_text(Const.RES_METAL) == "Metal %d" % (Balance.STARTING_RESOURCES[Const.RES_METAL] + 3), "metal artınca HUD güncellenir")
	check(ResourceManager.spend({Const.RES_METAL: 2}), "harcama")
	check(hud.resource_text(Const.RES_METAL) == "Metal %d" % (Balance.STARTING_RESOURCES[Const.RES_METAL] + 1), "harcayınca HUD güncellenir")

	EventBus.player_health_changed.emit(100.0, 100.0)
	check(hud.health_text() == "100/100" and is_equal_approx(hud.health_ratio(), 1.0), "tam can")
	EventBus.player_health_changed.emit(40.0, 100.0)
	check(hud.health_text() == "40/100" and is_equal_approx(hud.health_ratio(), 0.4), "can sinyali HUD'u günceller")
	EventBus.player_health_changed.emit(0.0, 100.0)
	check(hud.health_text() == "0/100" and is_equal_approx(hud.health_ratio(), 0.0), "sıfır can")

	check(hud.day_text() == "Gün 1" and hud.clock_text() == "06:00" and hud.phase_text() == "Gündüz", "gün başlangıcı")
	DayNightManager.skip_phase()
	DayNightManager._process(0.0)
	hud.refresh_time()
	check(hud.phase_text() == "Gece" and hud.clock_text() == "20:00", "gece göstergesi ve saat")
	DayNightManager.skip_phase()
	DayNightManager._process(0.0)
	hud.refresh_time()
	check(hud.day_text() == "Gün 2" and hud.phase_text() == "Gündüz", "ertesi gün")
	DayNightManager.reset()

	# Başka kaynak göstermek yalnızca listeye eklemektir.
	var hud2: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	hud2.shown_resources = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]
	add_child(hud2)
	check(hud2.resource_text(Const.RES_FOOD) == "Yiyecek %d" % ResourceManager.get_amount(Const.RES_FOOD), "listeye eklenen kaynak görünür")
	hud.queue_free()
	hud2.queue_free()

func _rects_overlap(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b)

func _test_layout() -> void:
	var host := Control.new()
	add_child(host)
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	var touch: TouchControls = load("res://scenes/ui/touch_controls/touch_controls.tscn").instantiate()
	host.add_child(hud)
	host.add_child(touch)
	hud.layout()
	touch.layout()
	var vp := get_viewport().get_visible_rect().size
	var panel := hud.panel_rect()
	var joy := Rect2(touch.joystick.position, touch.joystick.size)
	var act := Rect2(touch.interact_button.position, touch.interact_button.size)
	var menu := Rect2(touch.menu_button.position, touch.menu_button.size)
	check(not _rects_overlap(panel, joy), "HUD joystick ile çakışmıyor")
	check(not _rects_overlap(panel, act), "HUD etkileşim butonu ile çakışmıyor")
	check(not _rects_overlap(panel, menu), "HUD menü butonu ile çakışmıyor")
	check(panel.position.x >= 0.0 and panel.position.y >= 0.0 and panel.end.x <= vp.x, "HUD ekran içinde")
	# En dar oran (640 genişlik) ve yüksek genişlikli ekranda panelin menü butonuna kadar uzanmaması.
	check(panel.end.x < vp.x - 80.0, "HUD sağ üst köşeyi boş bırakır")
	# Güvenli alan yardımcısı: A'nın hesabı kullanılıyor.
	var ins := TouchControls.compute_insets(Rect2i(20, 10, 1240, 700), Vector2i.ZERO, Vector2i(1280, 720), Vector2(640, 360), Vector2i(1280, 720))
	check(is_equal_approx(ins.x, 10.0) and is_equal_approx(ins.y, 5.0), "güvenli alan boşlukları görüntü birimine çevrilir")
	host.queue_free()

func _test_menu() -> void:
	get_tree().paused = false
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	check(menu.process_mode == Node.PROCESS_MODE_ALWAYS, "menü process_mode ALWAYS")
	check(not menu.visible and not menu.is_open() and not get_tree().paused, "menü başta kapalı")
	menu._unhandled_input(_action_event(true))
	check(not menu.is_open(), "basma anında açılmaz (bırakmada açılır)")
	menu._unhandled_input(_action_event(false))
	check(menu.is_open() and menu.visible and get_tree().paused, "open_menu bırakılınca açılır ve oyunu duraklatır")
	menu._unhandled_input(_action_event(false))
	check(not menu.is_open() and not menu.visible and not get_tree().paused, "ikinci open_menu kapatır ve duraklatmayı kaldırır")
	menu.open()
	check(get_tree().paused, "open() duraklatır")
	menu.close_button().pressed.emit()
	check(not menu.is_open() and not get_tree().paused, "Kapat düğmesi menüyü kapatır")
	check(menu.close_button().custom_minimum_size.y >= 32.0, "Kapat düğmesi dokunmatik boyutta")
	# Birlik yöneticisi yokken bölüm gizli ve hata yok.
	check(get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) == null, "test başında unit_manager yok")
	menu.open()
	check(not menu.pop_section_visible(), "UnitManager yoksa nüfus bölümü gizli")
	check(menu.resource_line(Const.RES_WOOD).begins_with("Odun: "), "kaynak durumu gösterilir")
	menu.close()
	# Game Over sırasında açılmaz.
	GameState.is_game_over = true
	menu.open()
	check(not menu.is_open(), "Game Over'dayken menü açılmaz")
	GameState.is_game_over = false
	var panel := menu.panel_rect()
	var vp := get_viewport().get_visible_rect().size
	check(panel.position.x >= 0.0 and panel.end.x <= vp.x and panel.position.y >= 0.0 and panel.end.y <= vp.y, "menü paneli ekran içinde")
	menu.queue_free()

func _test_menu_units() -> void:
	get_tree().paused = false
	var um := FakeUnitManager.new()
	um.add_to_group(Const.GROUP_UNIT_MANAGER)
	add_child(um)
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	check(menu.pop_section_visible(), "UnitManager varken nüfus bölümü görünür")
	check(menu.role_line_count() == 4, "4 rol satırı (K: doktor ve mühendis de listelenir)")
	check(not menu.swap_button(0).disabled and not menu.swap_button(1).disabled, "can_change_role true: düğmeler aktif")
	check(menu.swap_button(0).custom_minimum_size.y >= 32.0, "rol düğmesi dokunmatik boyutta")
	menu.swap_button(0).pressed.emit()
	check(um.calls.size() == 1 and um.calls[0][0] == Const.ROLE_WORKER and um.calls[0][1] == Const.ROLE_SOLDIER, "işçi -> asker change_role çağrıldı")
	check(um.counts[Const.ROLE_WORKER] == 1 and um.counts[Const.ROLE_SOLDIER] == 2, "sayılar değişti")
	menu.swap_button(2).pressed.emit()
	check(um.calls.size() == 2 and um.calls[1][0] == Const.ROLE_SOLDIER, "asker -> işçi change_role çağrıldı")
	# can_change_role false: düğme pasif, basılsa bile dönüşüm olmaz.
	um.allow = false
	EventBus.population_changed.emit(um.get_counts())
	check(menu.swap_button(0).disabled and menu.swap_button(1).disabled, "can_change_role false: düğmeler pasif")
	menu.swap_button(0).pressed.emit()
	check(um.calls.size() == 2, "pasif düğme dönüşüm yapmaz")
	# Son işçi dönüştürülünce o yönün düğmesi pasifleşir.
	um.allow = true
	um.counts = {Const.ROLE_WORKER: 1, Const.ROLE_SOLDIER: 0}
	menu.refresh()
	check(not menu.swap_button(0).disabled and menu.swap_button(2).disabled, "asker yokken Asker->İşçi pasif")
	# Yönetici sahneden çıkınca bölüm gizlenir.
	um.remove_from_group(Const.GROUP_UNIT_MANAGER)
	menu.refresh()
	check(not menu.pop_section_visible(), "UnitManager kaybolunca bölüm gizlenir")
	menu.close()
	menu.queue_free()
	um.queue_free()

func _test_menu_sites() -> void:
	get_tree().paused = false
	ResourceManager.reset()
	var site: BuildSite = load("res://scenes/buildings/build_site.tscn").instantiate()
	site.building_data = load("res://data/buildings/wall.tres")
	site.position = Vector2(-350, 0)
	add_child(site)
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	check(menu.site_row_count() >= 1, "bina listesi dolu")
	var row := ManagementMenu.site_row_text(site)
	check(String(row[0]).contains(site.building_data.display_name) and String(row[0]).ends_with("boş"), "boş nokta: '%s'" % row[0])
	check(menu.site_row_label(0).ends_with("boş"), "listede boş durum")
	menu.close()
	site._on_interact(null)
	check(site.state == BuildSite.State.BUILDING, "inşaat başladı")
	site.job.add_work(site.job.work_required * 0.5)
	row = ManagementMenu.site_row_text(site)
	check(String(row[0]).ends_with("inşa ediliyor %50"), "yarı inşa: '%s'" % row[0])
	menu.open()
	check(menu.site_row_label(0).ends_with("%50"), "listede inşaat yüzdesi")
	menu.close()
	site.job.add_work(site.job.work_required)
	row = ManagementMenu.site_row_text(site)
	check(String(row[0]).ends_with("tamam"), "bitmiş bina: '%s'" % row[0])
	menu.queue_free()
	if is_instance_valid(site.building):
		site.building.queue_free()
	site.queue_free()
	ResourceManager.reset()

func _test_game_over() -> void:
	get_tree().paused = false
	var over: GameOverScreen = load("res://scenes/ui/game_over.tscn").instantiate()
	add_child(over)
	check(over.process_mode == Node.PROCESS_MODE_ALWAYS and not over.visible, "Game Over başta gizli, ALWAYS")
	var stats := {
		"day": 4, "rescued": 3, "zombies_killed": 17, "play_time_sec": 125.4, "quests_completed": 0,
		"resources": {Const.RES_WOOD: 12, Const.RES_METAL: 5, Const.RES_FOOD: 0},
	}
	EventBus.game_over.emit(stats)
	check(over.visible and over.is_shown() and get_tree().paused, "game_over sinyali ekranı açar ve duraklatır")
	check(over.row_text("day").ends_with("4"), "gün gösterilir")
	check(over.row_text("rescued").ends_with("3"), "kurtarılan insan gösterilir")
	check(over.row_text("zombies_killed").ends_with("17"), "öldürülen zombi gösterilir")
	check(over.row_text("time").ends_with("02:05"), "hayatta kalma süresi dk:sn: '%s'" % over.row_text("time"))
	check(over.row_text("resources").contains("Odun 12") and over.row_text("resources").contains("Metal 5"), "toplam kaynaklar: '%s'" % over.row_text("resources"))
	check(over.restart_button().custom_minimum_size.y >= 32.0, "Yeniden Başla dokunmatik boyutta")
	# Yeniden başlatma sinyali (GameState.restart sahneyi yeniden yüklerdi: testte bağlantısı geçici kesilir).
	EventBus.game_restart_requested.disconnect(GameState.restart)
	var count := [0]
	var on_restart := func() -> void: count[0] += 1
	EventBus.game_restart_requested.connect(on_restart)
	over.restart_button().pressed.emit()
	check(count[0] == 1, "Yeniden Başla game_restart_requested yayar")
	check(over.restart_button().disabled, "çift basma engellenir")
	EventBus.game_restart_requested.disconnect(on_restart)
	EventBus.game_restart_requested.connect(GameState.restart)
	# Menü açıkken Game Over gelirse menü kapanır, oyun duraklı kalır.
	get_tree().paused = false
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	GameState.is_game_over = true
	EventBus.game_over.emit(stats)
	check(not menu.is_open() and get_tree().paused, "Game Over menüyü kapatır, duraklatma sürer")
	GameState.is_game_over = false
	menu.queue_free()
	over.queue_free()
	get_tree().paused = false

func _test_scene_wiring() -> void:
	var map: Node = load("res://scenes/world/test_map.tscn").instantiate()
	check(map.get_node_or_null("UI/Hud") is Hud, "test_map UI/Hud")
	check(map.get_node_or_null("UI/ManagementMenu") is ManagementMenu, "test_map UI/ManagementMenu")
	check(map.get_node_or_null("UI/GameOver") is GameOverScreen, "test_map UI/GameOver")
	map.free()
