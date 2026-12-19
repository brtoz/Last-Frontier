extends Node
## B1: Aşama 9 arayüz ekran görüntüleri (xvfb, 1280x720). Ayar dosyasına ve ipucu kaydına yazmaz.
##   xvfb-run -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 res://scenes/ui/dev/b1_screenshots.tscn -- --lang tr|en
## Çıktı: docs/bolumler/B1-ekran/<dil>_*.png (HUD gündüz ve yağmurda, yönetim ekranı moral ve enfekte listesi,
## Ekipman sayfası, Game Over).

const OUT := "res://docs/bolumler/B1-ekran/"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--lang")
	var lang := args[i + 1] if i >= 0 and i + 1 < args.size() else "tr"
	Settings.language = lang
	TranslationServer.set_locale(lang)
	HintStore.path = "user://b1_shots_hints.cfg"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await _run(lang)
	HintStore.reset()
	get_tree().quit()

func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("[ekran] ", name)

func _run(lang: String) -> void:
	var map: Node = (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	add_child(map)
	await _frames(30)
	(map.get_node("UI/DialogueBox") as DialogueBox).abort()
	get_tree().paused = false
	var hud: Hud = map.get_node("UI/Hud")
	var hints: HintOverlay = map.get_node("UI/HintOverlay")
	hints.set_process(false)
	Equipment.grant(&"telsiz_yukseltici")
	Weather.set_forecast(Weather.RAIN)
	await _frames(5)
	await _shot("%s_01_hud_gunduz" % lang)
	# Yağmur: bugün yağmurlu, yarın sis; enfeksiyon uyarısı
	Weather.set_current(Weather.RAIN)
	Weather.set_forecast(Weather.FOG)
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	var units: Array = um.get_units()
	var sick: Node = units[0]
	sick.infected = true
	sick.infected_days = 2
	EventBus.unit_infection_warning.emit(sick, 1)
	Settlement.add_morale(-35.0, "Bir hayatta kalan öldü")
	hints.show_hint(&"weather")
	await _frames(40)
	await _shot("%s_02_hud_yagmur" % lang)
	Settlement.add_morale(3.0, "Kayıpsız bir gece")
	Settlement.add_morale(-4.0, "Yağmurlu gün")
	var second: Node = units[1]
	second.infected = true
	second.infected_days = 1
	Equipment.grant(&"fener")
	Equipment.grant(&"durbun")
	Equipment.grant(&"gaz_maskesi")
	var menu: ManagementMenu = map.get_node("UI/ManagementMenu")
	menu.open()
	await _frames(5)
	await _shot("%s_03_yonetim_moral" % lang)
	# Birlikler sayfasını enfekte listesi ve eşlik bölümüne kaydır
	var scroll := menu._pages[ManagementMenu.TAB_UNITS].get_parent() as ScrollContainer
	scroll.scroll_vertical = 10000
	await _frames(5)
	await _shot("%s_04_yonetim_enfekte_eslik" % lang)
	menu.select_tab(ManagementMenu.TAB_EQUIPMENT)
	await _frames(5)
	await _shot("%s_05_ekipman" % lang)
	menu.select_tab(ManagementMenu.TAB_BUILDINGS)
	await _frames(5)
	await _shot("%s_06_binalar" % lang)
	menu.close()
	var over: GameOverScreen = map.get_node("UI/GameOver")
	over.show_stats({"day": 6, "rescued": 4, "zombies_killed": 57, "play_time_sec": 1810.0, "quests_completed": 4,
		"resources": {Const.RES_WOOD: 120, Const.RES_METAL: 45}})
	await _frames(5)
	await _shot("%s_07_game_over" % lang)
	get_tree().paused = false
	Equipment.reset()
	Settlement.reset()
	Weather.reset()
