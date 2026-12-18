extends Node
## Aşama 7 ortak temel testleri (koordinatör): VisualComponent, Settings, AudioManager, ses kanalları.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	await _test_visual()
	_test_settings()
	await _test_audio()
	return failures

func _frames() -> SpriteFrames:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	var sf := SpriteFrames.new()
	sf.add_frame(&"default", tex)
	sf.add_animation(&"idle")
	sf.add_frame(&"idle", tex)
	sf.add_animation(&"walk")
	sf.add_frame(&"walk", tex)
	sf.add_frame(&"walk", tex)
	return sf

func _test_visual() -> void:
	# Kare dosyası yok: yer tutucu kalır, çağrılar hata vermez.
	var host := Node2D.new()
	var ph := ColorRect.new()
	ph.name = "Visual"
	host.add_child(ph)
	var v := VisualComponent.new()
	host.add_child(v)
	add_child(host)
	check(not v.has_frames() and ph.visible, "kare yokken yer tutucu görünür")
	v.play(&"walk")
	v.face(-1.0)
	check(VisualComponent.of(host) == v, "VisualComponent.of bulur")
	host.queue_free()
	# Kare dosyası var: sprite kurulur, yer tutucu gizlenir.
	var host2 := Node2D.new()
	var ph2 := ColorRect.new()
	ph2.name = "Visual"
	host2.add_child(ph2)
	var v2 := VisualComponent.new()
	v2.frames = _frames()
	host2.add_child(v2)
	add_child(host2)
	check(v2.has_frames() and not ph2.visible, "kare varken yer tutucu gizlenir")
	check(v2.sprite.animation == &"idle", "varsayılan animasyon idle")
	v2.play(&"walk")
	check(v2.sprite.animation == &"walk" and v2.sprite.is_playing(), "walk oynar")
	v2.play(&"death")
	check(v2.sprite.animation == &"idle", "olmayan animasyon idle'a düşer")
	v2.face(-1.0)
	check(v2.sprite.flip_h and v2.facing() < 0.0, "sola bakınca çevrilir")
	v2.face(1.0)
	check(not v2.sprite.flip_h, "sağa bakınca düz")
	host2.queue_free()
	await get_tree().process_frame

func _test_settings() -> void:
	for b in Settings.BUSES:
		check(AudioServer.get_bus_index(b) >= 0, "ses kanalı var: %s" % b)
	var old := Settings.get_volume(&"Music")
	Settings.set_volume(&"Music", 0.5)
	var i := AudioServer.get_bus_index(&"Music")
	check(is_equal_approx(AudioServer.get_bus_volume_db(i), linear_to_db(0.5)), "ses düzeyi kanala uygulanır")
	Settings.set_volume(&"Music", 0.0)
	check(AudioServer.is_bus_mute(i), "0 ses düzeyi kanalı susturur")
	Settings.set_volume(&"Music", old)
	Settings.set_fps_limit(45)
	check(Settings.fps_limit == 60, "FPS sınırı 30 ya da 60")
	Settings.set_fps_limit(30)
	check(Engine.max_fps == 30, "FPS sınırı uygulanır")
	Settings.set_fps_limit(60)
	Settings.set_quality(7)
	check(Settings.quality == Settings.Quality.HIGH, "kalite sınırda kalır")

func _test_audio() -> void:
	check(not AudioManager.play_sfx(&"yok_boyle_ses"), "olmayan ses sessizce yok sayılır")
	AudioManager.set_music(&"day")
	check(AudioManager.music_state == &"day", "müzik durumu dosyasız da değişir")
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	wav.data = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	var e := SoundEntry.new()
	e.streams = [wav]
	e.max_instances = 2
	var old_bank: SoundBank = AudioManager.bank
	var bank := SoundBank.new()
	bank.entries = {&"deneme": e}
	bank.music = {&"night": &"deneme"}
	AudioManager.bank = bank
	check(AudioManager.play_sfx(&"deneme", Vector2(10, 0)), "konumlu ses çalar")
	check(AudioManager.play_ui(&"deneme"), "arayüz sesi çalar")
	check(not AudioManager.play_sfx(&"deneme"), "eşzamanlı sınır aşılmaz")
	AudioManager.set_music(&"night")
	check(AudioManager.music_state == &"night", "müzik durumu geçer")
	AudioManager.stop_all()
	AudioManager.bank = old_bank
	await get_tree().process_frame
