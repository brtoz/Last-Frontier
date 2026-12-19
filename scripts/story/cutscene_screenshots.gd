extends Node
## B2: ekran görüntüleri (yalnız inceleme; oyun kullanmaz). Her ara sahneden bir pano ve oyunda çalan bir
## ses kaydının altyazısı. Ayar dosyasına yazmaz.
##   xvfb-run -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 res://scenes/story/cutscene_screenshots.tscn -- [--lang tr|en]
## Çıktı: art/onizleme/cutscenes/ekran_<dil>_*.png

const OUT := "res://art/onizleme/cutscenes/"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--lang")
	var lang := args[i + 1] if i >= 0 and i + 1 < args.size() else "tr"
	Settings.path = "user://b2_ekran_settings.cfg"
	Settings.language = lang
	TranslationServer.set_locale(lang)
	await _run(lang)
	DirAccess.remove_absolute(Settings.path)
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
	var lib := CutsceneLibrary.get_default()
	var player := (load("res://scenes/story/cutscene_player.tscn") as PackedScene).instantiate() as CutscenePlayer
	add_child(player)
	player.fade_time = 0.0
	var pick := {&"acilis": 3, &"buyuk_saldiri": 1, &"yeralti": 2, &"yeni_safak": 2, &"kapali_kapilar": 2}
	var n := 1
	for d in lib.cutscenes:
		player.play(d, true)
		for k in int(pick.get(d.id, 0)):
			player.advance()
			player.advance()
		player._t = player._hold * 0.4
		player.advance()  # metin tamam
		await _frames(3)
		await _shot("ekran_%s_%d_%s" % [lang, n, d.id])
		player.skip()
		n += 1
	player.queue_free()
	get_tree().paused = false
	# Oyunda: Hastane'deki teyp alınmış gibi, Leyla'nın ses notu altyazıyla (ses dosyası yok: sessiz kip).
	var map := (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	add_child(map)
	await _frames(20)
	var cs := get_tree().get_first_node_in_group(CutscenePlayer.GROUP) as CutscenePlayer
	if cs != null and cs.is_playing():
		cs.skip()
	var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null:
		box.abort()
	get_tree().paused = false
	await _frames(10)
	var rp := RecordingPlayer.ensure(get_tree())
	rp.play(lib.get_recording(&"leyla_ses_notu"))
	rp._process(rp.total_time() * 0.45)
	await _frames(5)
	await _shot("ekran_%s_6_kayit_altyazi" % lang)
