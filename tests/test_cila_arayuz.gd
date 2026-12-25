extends Node
## X1. Cila: Arayüz testleri. İkon/portre dosyaları (boyut, alfa 0/255), HUD'da ikonlar, portre eşlemesi,
## diyalog kutusunda portre, menü arka planı ve başlık, ipucu bayrağının Settings'te saklanması/sıfırlanması/
## taşınması, dört en-boy oranında HUD ve menü taşmaması, yönetim/araştırma ikonları.

const RES_ICONS := ["wood", "metal", "food", "ammo", "medicine", "fuel", "health", "day", "night", "build", "upgrade"]
const ROLE_ICONS := ["role_worker", "role_soldier", "role_doctor", "role_engineer"]
const BUILDINGS := ["wall", "watchtower", "storage", "farm", "engineering_workshop", "ammo_workshop", "hospital", "research_desk", "site"]
const PORTRAITS := ["lider", "ece", "kemal", "leyla", "selim", "erdem", "telsiz", "genel", "leyla_notlari"]
const ASPECTS: Array[Vector2i] = [Vector2i(640, 360), Vector2i(780, 360), Vector2i(640, 480), Vector2i(480, 360)]
const TEST_SETTINGS := "user://x1_test_settings.cfg"
const TEST_LEGACY := "user://x1_test_hints.cfg"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_test_icon_files()
	_test_portrait_files()
	_test_portrait_mapping()
	await _test_dialogue_portrait()
	_test_hud_icons()
	await _test_hud_aspects()
	await _test_menu_art()
	_test_hint_settings()
	await _test_management_icons()
	return failures

# --- Dosyalar ---
func _check_pixels(path: String, w: int, h: int, label: String) -> void:
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	check(tex != null, "%s yükleniyor (%s)" % [label, path])
	if tex == null:
		return
	check(tex.get_width() == w and tex.get_height() == h, "%s boyutu %dx%d: %dx%d" % [label, w, h, tex.get_width(), tex.get_height()])
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var bad := 0
	var opaque := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := roundi(img.get_pixel(x, y).a * 255.0)
			if a != 0 and a != 255:
				bad += 1
			elif a == 255:
				opaque += 1
	check(bad == 0, "%s alfa yalnız 0/255 (yarı saydam: %d)" % [label, bad])
	check(opaque > 0, "%s boş değil" % label)

func _test_icon_files() -> void:
	for n in RES_ICONS + ROLE_ICONS:
		_check_pixels("res://assets/ui/icon_%s.png" % n, 16, 16, "ikon %s" % n)
	for b in BUILDINGS:
		_check_pixels("res://assets/ui/icon_bld_%s.png" % b, 16, 16, "bina ikonu %s" % b)
	# Her BuildingData kimliğinin ikonu var (genel ikona düşmez).
	var dir := DirAccess.open("res://data/buildings")
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".tres"):
				var d = load("res://data/buildings/" + f)
				if d is BuildingData:
					check(ResourceLoader.exists("res://assets/ui/icon_bld_%s.png" % d.id), "bina ikonu var: %s" % d.id)
	check(UiIcons.building_icon(&"yok_boyle_bina") == UiIcons.icon(&"bld_site"), "bilinmeyen bina → genel ikon")
	check(UiIcons.role_icon(Const.ROLE_ENGINEER) != null and UiIcons.resource_icon(Const.RES_FUEL) != null, "rol/kaynak eşlemesi")
	# Uygulama simgesi (koordinatör eki)
	_check_pixels("res://assets/ui/app_icon/icon_192.png", 192, 192, "uygulama simgesi 192")
	_check_pixels("res://assets/ui/app_icon/icon_bg_432.png", 432, 432, "uyarlanabilir arka plan")
	var fg: Texture2D = load("res://assets/ui/app_icon/icon_fg_432.png")
	check(fg != null and fg.get_width() == 432 and fg.get_height() == 432, "uyarlanabilir ön plan 432")
	if fg != null:
		var used := fg.get_image().get_used_rect()
		check(Rect2i(84, 84, 264, 264).encloses(used), "ön plan 264 px güvenli alanda: %s" % used)

func _test_portrait_files() -> void:
	for p in PORTRAITS:
		_check_pixels("res://assets/ui/portraits/%s.png" % p, 48, 48, "portre %s" % p)

func _test_portrait_mapping() -> void:
	check(Portraits.id_for("Ece") == &"ece", "Ece → ece")
	check(Portraits.id_for("Kemal") == &"kemal" and Portraits.id_for("Usta Kemal") == &"kemal", "Kemal eşlemesi")
	check(Portraits.id_for("Erdem") == &"erdem" and Portraits.id_for("Yüzbaşı Erdem") == &"erdem", "Erdem eşlemesi")
	check(Portraits.id_for("Leyla") == &"leyla", "Leyla → leyla")
	check(Portraits.id_for("Selim") == &"selim" and Portraits.id_for("Lider") == &"lider", "Selim, Lider")
	check(Portraits.id_for("Telsiz") == &"telsiz", "Telsiz → telsiz")
	check(Portraits.id_for("Leyla'nın Notları") == &"leyla_notlari", "Leyla'nın Notları → not portresi")
	check(Portraits.id_for("Yabancı Adam") == Portraits.GENERIC, "bilinmeyen ad → genel portre")
	check(Portraits.id_for("") == &"" and Portraits.texture_for("") == null, "anlatıcı (boş ad) portresiz")
	check(Portraits.texture_for("Bilinmeyen") != null, "genel portre dokusu yükleniyor")
	# Diyalog verisindeki bütün konuşanlar bir portreye eşleniyor (genel dahil, dosyası var).
	var dir := DirAccess.open("res://data/dialogues")
	var speakers := {}
	if dir != null:
		for f in dir.get_files():
			if not f.ends_with(".tres"):
				continue
			var d = load("res://data/dialogues/" + f)
			if d is DialogueData:
				for line in d.lines:
					speakers[String(line.get("speaker", ""))] = true
	for sp in speakers:
		if sp != "":
			check(Portraits.texture_for(sp) != null, "konuşanın portresi var: %s" % sp)
			check(Portraits.id_for(sp) != Portraits.GENERIC, "diyalog konuşanı genel portreye düşmüyor: %s" % sp)

func _test_dialogue_portrait() -> void:
	get_tree().paused = false
	var box: DialogueBox = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	add_child(box)
	var d := DialogueData.new()
	d.id = &"x1_test"
	d.pauses_game = false
	d.lines = [{"speaker": "Ece", "text": "Deneme"}, {"speaker": "Leyla'nın Notları", "text": "Notta: ..."},
			{"speaker": "Kimse", "text": "?"}, {"speaker": "", "text": "Anlatıcı"}]
	EventBus.dialogue_requested.emit(d)
	await get_tree().process_frame
	check(box.portrait_id() == &"ece" and box.portrait_texture() != null, "diyalogda Ece portresi")
	box.advance()
	check(box.portrait_id() == &"leyla_notlari" and box.portrait_texture() != null, "diyalogda not portresi")
	box.advance()
	check(box.portrait_id() == &"genel" and box.portrait_texture() != null, "bilinmeyen konuşan genel portre")
	box.advance()
	check(box.portrait_id() == &"", "anlatıcı satırında portre yok")
	box.advance()
	check(not box.is_busy(), "diyalog bitti")
	box.queue_free()
	await get_tree().process_frame

# --- HUD ---
func _test_hud_icons() -> void:
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	for type in hud.shown_resources:
		var ic := hud.resource_icon_node(type)
		check(ic != null and ic.texture != null, "HUD kaynak ikonu: %s" % type)
		if ic != null:
			check(ic.custom_minimum_size == Vector2(16, 16), "ikon 16 px (tam sayı ölçek): %s" % type)
	check(hud.phase_icon().texture == UiIcons.icon(&"day"), "gündüz ikonu")
	check(hud.health_icon().texture == UiIcons.icon(&"health"), "can ikonu")
	check(hud.icon_count() >= hud.shown_resources.size() + 2, "HUD'da ikonlar: %d" % hud.icon_count())
	DayNightManager.reset()
	check(hud.phase_icon().is_visible_in_tree(), "gündüz ikonu sabah gün numarasıyla durur")
	DayNightManager.skip_phase()
	DayNightManager._process(0.0)
	hud._process(0.1)
	check(not hud.phase_icon().is_visible_in_tree(), "gece gündüz ikonu durmaz")
	DayNightManager.reset()
	EventBus.day_started.emit(1)
	check(hud.phase_icon().is_visible_in_tree(), "sabah gündüz ikonu yeniden belirir")
	hud.queue_free()

func _test_hud_aspects() -> void:
	for vp_size in ASPECTS:
		var sv := SubViewport.new()
		sv.size = vp_size
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
		var touch: TouchControls = load("res://scenes/ui/touch_controls/touch_controls.tscn").instantiate()
		sv.add_child(hud)
		sv.add_child(touch)
		# En uzun içerik: bildirim satırları da açık.
		hud.notify("Görev tamamlandı: Kasabanın sırları ve uzun bir başlık")
		await get_tree().process_frame
		await get_tree().process_frame
		hud.layout()
		touch.layout()
		var full := Rect2(Vector2.ZERO, Vector2(vp_size))
		var panel := hud.panel_rect()
		check(full.encloses(panel), "HUD %s içinde: %s" % [vp_size, panel])
		var menu := Rect2(touch.menu_button.position, touch.menu_button.size)
		var joy := Rect2(touch.joystick.position, touch.joystick.size)
		var act := Rect2(touch.interact_button.position, touch.interact_button.size)
		check(not panel.intersects(menu), "HUD menü düğmesiyle çakışmıyor %s" % vp_size)
		check(not panel.intersects(joy) and not panel.intersects(act), "HUD kontrollerle çakışmıyor %s" % vp_size)
		check(full.encloses(hud.notice_rect()), "bildirimler %s içinde" % vp_size)
		check(touch.menu_button.size.y >= 32.0 and touch.interact_button.size.y >= 32.0, "düğmeler en az 32 px")
		sv.free()
	await get_tree().process_frame

# --- Menü ---
func _test_menu_art() -> void:
	check(ResourceLoader.exists(MainMenu.BG_PATH), "menü arka planı dosyası")
	var bg: Texture2D = load(MainMenu.BG_PATH)
	check(bg != null and bg.get_size() == Vector2(1024, 360), "menü arka planı 1024x360 (geniş telefonda döşenmeden kaplar)")
	check(ResourceLoader.exists(MainMenu.TITLE_PATH), "başlık görseli")
	check(ResourceLoader.exists(UiStyle.FRAME_PATH) and UiStyle.frame_box() is StyleBoxTexture, "panel çerçevesi dokulu")
	for vp_size in ASPECTS:
		var sv := SubViewport.new()
		sv.size = vp_size
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var mm := (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
		sv.add_child(mm)
		await get_tree().process_frame
		await get_tree().process_frame
		var full := Rect2(Vector2.ZERO, Vector2(vp_size))
		check(mm.has_background_art() and mm.has_title_art(), "menü çizimi ve başlık kullanılıyor %s" % vp_size)
		var o := mm.background_origin()
		check(o == o.floor(), "arka plan tam piksel konumunda %s: %s" % [vp_size, o])
		check(full.encloses(mm.panel_rect()), "menü paneli %s içinde: %s" % [vp_size, mm.panel_rect()])
		for b: Button in [mm.new_game_button(), mm.settings_button(), mm.quit_button()]:
			check(b.size.y >= 32.0, "menü düğmesi en az 32 px")
		sv.free()
	await get_tree().process_frame

# --- İpucu bayrağı (KARARLAR 44) ---
func _test_hint_settings() -> void:
	var old_path: String = Settings.path
	var old_hints: Dictionary = Settings.hints_seen.duplicate()
	var old_store := HintStore.path
	HintStore.path = HintStore.PATH
	Settings.path = TEST_SETTINGS
	if FileAccess.file_exists(TEST_SETTINGS):
		DirAccess.remove_absolute(TEST_SETTINGS)
	Settings.hints_seen.clear()
	check(not HintStore.is_seen(&"move"), "başta ipucu görülmemiş")
	HintStore.mark_seen(&"move")
	check(HintStore.is_seen(&"move") and Settings.is_hint_seen(&"move"), "HintStore Settings'e yazar")
	var cf := ConfigFile.new()
	check(cf.load(TEST_SETTINGS) == OK and bool(cf.get_value("hints", "move", false)), "settings.cfg [hints] bölümünde saklanır")
	check(cf.has_section_key("audio", "Master"), "ses ayarları da korunur")
	# dosyadan yeniden okuma
	Settings.hints_seen.clear()
	Settings._load_from_file()
	check(Settings.is_hint_seen(&"move"), "yeniden yüklemede ipucu bayrağı kalır")
	HintStore.reset()
	check(not HintStore.is_seen(&"move"), "sıfırlanır")
	cf = ConfigFile.new()
	cf.load(TEST_SETTINGS)
	check(not cf.has_section("hints") or not bool(cf.get_value("hints", "move", false)), "sıfırlama dosyaya yazılır")
	# eski hints.cfg taşınması (bir kez)
	var legacy := ConfigFile.new()
	legacy.set_value("seen", "build", true)
	legacy.set_value("seen", "menu", true)
	legacy.save(TEST_LEGACY)
	check(Settings.migrate_legacy_hints(TEST_LEGACY) == 2, "eski ipucu dosyasından 2 kayıt taşındı")
	check(Settings.is_hint_seen(&"build") and Settings.is_hint_seen(&"menu"), "taşınan ipuçları görülmüş")
	check(not FileAccess.file_exists(TEST_LEGACY), "eski dosya silindi")
	check(Settings.migrate_legacy_hints(TEST_LEGACY) == 0, "ikinci kez taşıma yok")
	# temizlik
	DirAccess.remove_absolute(TEST_SETTINGS)
	Settings.path = old_path
	Settings.hints_seen = old_hints
	HintStore.path = old_store

# --- Yönetim ve araştırma ---
func _test_management_icons() -> void:
	get_tree().paused = false
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	await get_tree().process_frame
	# 6 kaynak ikonu en azından (kaynak sayfası her zaman kurulu)
	check(menu.icon_count() >= 6, "yönetim ekranında ikonlar: %d" % menu.icon_count())
	menu.close()
	menu.queue_free()
	var box := UiIcons.cost_box({Const.RES_WOOD: 5, Const.RES_METAL: 2}, "Maliyet:", {Const.RES_METAL: true})
	check(UiIcons.count_icons(box) == 2, "maliyet satırında 2 ikon")
	var red := 0
	for c in box.get_children():
		if c is Label and (c as Label).get_theme_color("font_color") == UiStyle.BAD:
			red += 1
	check(red == 1, "eksik kaynak kırmızı")
	box.free()
	var empty := UiIcons.cost_box({}, "", {}, "yok")
	check(UiIcons.count_icons(empty) == 0 and empty.get_child_count() == 1, "boş maliyet 'yok'")
	empty.free()
	await get_tree().process_frame
