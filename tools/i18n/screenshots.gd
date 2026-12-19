extends Node
## Y1: İngilizce arayüz ekran görüntüleri (xvfb, 1280x720). Ayar dosyasına yazmaz.
##   xvfb-run -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 res://tools/i18n/screenshots.tscn -- [--lang en|tr]
## Çıktı: tools/i18n/ekran/<dil>_*.png

const OUT := "res://tools/i18n/ekran/"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--lang")
	var lang := args[i + 1] if i >= 0 and i + 1 < args.size() else "en"
	Settings.language = lang
	TranslationServer.set_locale(lang)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await _run(lang)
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
	var mm := (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(mm)
	await _frames(10)
	await _shot("%s_01_ana_menu" % lang)
	mm.settings_screen().open()
	await _frames(5)
	await _shot("%s_02_ayarlar_dil" % lang)
	mm.queue_free()
	await _frames(2)
	var map: Node = (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	add_child(map)
	await _frames(30)
	# Açılıştaki telsiz yayını HUD görüntüsünü kapatmasın.
	(map.get_node("UI/DialogueBox") as DialogueBox).abort()
	get_tree().paused = false
	await _frames(3)
	var hud: Hud = map.get_node("UI/Hud")
	hud.notify(tr("Yeni görev: %s") % tr("Kasabayı keşfet"), UiStyle.LAMP)
	await _frames(3)
	await _shot("%s_03_hud" % lang)
	var menu: ManagementMenu = map.get_node("UI/ManagementMenu")
	menu.open()
	await _frames(3)
	await _shot("%s_04_yonetim_birlikler" % lang)
	menu.select_tab(ManagementMenu.TAB_BUILDINGS)
	await _frames(3)
	await _shot("%s_05_yonetim_binalar" % lang)
	menu.select_tab(ManagementMenu.TAB_RESEARCH)
	await _frames(3)
	await _shot("%s_06_yonetim_arastirma" % lang)
	menu.select_tab(ManagementMenu.TAB_QUESTS)
	await _frames(3)
	await _shot("%s_07_yonetim_gorevler" % lang)
	menu.close()
	await _frames(2)
	EventBus.dialogue_requested.emit(load("res://data/dialogues/karar1.tres"))
	await _frames(5)
	await _shot("%s_08_diyalog" % lang)
	var box: DialogueBox = map.get_node("UI/DialogueBox")
	for k in 10:
		if box.choice_count() > 0 or not box.is_showing():
			break
		box.advance()
		await _frames(2)
	await _frames(3)
	await _shot("%s_09_diyalog_secenek" % lang)
	box.abort()
	var pause: PauseMenu = map.get_node("UI/PauseMenu")
	pause.open()
	await _frames(3)
	await _shot("%s_10_duraklatma" % lang)
	pause.close()
