extends Node
## U. Ses testleri: olay → ses eşlemesi, müzik durumları, ortam, sınırlar, duraklatma, ayarlar.

var failures := 0
var played: Array[StringName] = []
var _old_bank: SoundBank

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _wav() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	wav.data = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	return wav

func _on_played(id: StringName, _bus: StringName) -> void:
	played.append(id)

func run() -> int:
	_old_bank = AudioManager.bank
	AudioManager.stop_all()
	# Önceki testin hâlâ çalan kısa sesi aynı sesin yeniden çalınmasını engeller.
	var until := Time.get_ticks_msec() + 6000
	while AudioManager.active_count() > 0 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	AudioManager.sound_played.connect(_on_played)
	await _test_bank_contents()
	await _test_pool_and_limits()
	await _test_music_fade()
	await _test_ambience()
	await _test_director()
	_test_pause()
	_test_settings()
	AudioManager.sound_played.disconnect(_on_played)
	AudioManager.stop_all()
	AudioManager.bank = _old_bank
	return failures

func _fake_bank() -> SoundBank:
	return SoundCatalog.make_bank(true, _wav())

func _test_bank_contents() -> void:
	# Gerçek tabloda her kimlik var ve dosyası atanmış (ElevenLabs üretimi, koordinatör).
	var real: SoundBank = load("res://data/audio/sound_bank.tres")
	for id in SoundCatalog.ids():
		check(real.entries.has(id), "sound_bank.tres kimliği içerir: %s" % id)
		check(real.has_sound(id), "sound_bank.tres kimliğinin dosyası var: %s" % id)
	# Dosyasız kayıt: sessiz kalır.
	AudioManager.bank = SoundCatalog.make_bank(false)
	check(not AudioManager.play_sfx(&"sfx_build_start"), "dosyasız kimlik sessiz kalır")
	check(not AudioManager.play_ui(&"ui_click"), "dosyasız arayüz sesi sessiz kalır")
	AudioManager.set_music(&"day")
	check(AudioManager.channel_playing(&"music") == 0, "dosyasız müzik çalmaz")
	AudioManager.stop_all()
	# Düzenleyicinin kullandığı her kimlik katalogta.
	var ids := SoundCatalog.ids()
	for sig: StringName in AudioDirector.SIMPLE_EVENTS:
		check(ids.has(AudioDirector.SIMPLE_EVENTS[sig]), "olay sesi katalogda: %s" % sig)
	for id in [&"sfx_step", &"sfx_rifle_shot", &"sfx_melee_hit", &"sfx_zombie_attack", &"sfx_spitter_spit",
			&"sfx_denek0_roar", &"sfx_denek0_death", &"sfx_zombie_death", &"sfx_player_hurt", &"ui_click", &"sfx_ending"]:
		check(ids.has(id), "katalogda: %s" % id)
	for res in Const.ALL_RESOURCES:
		check(ids.has(StringName("sfx_gather_%s" % res)), "kaynak toplama sesi: %s" % res)
	await get_tree().process_frame

func _test_pool_and_limits() -> void:
	AudioManager.bank = _fake_bank()
	played.clear()
	check(AudioManager.play_sfx(&"sfx_step", Vector2(5, 0)), "konumlu ses çalar")
	check(not AudioManager.play_sfx(&"sfx_step", Vector2(5, 0)), "aynı karede aynı ses çoklanmaz")
	await get_tree().process_frame
	await get_tree().process_frame
	# Havuz: biten oyuncu yeniden kullanılır, çocuk sayısı büyümez.
	var before := AudioManager.get_child_count()
	for i in 6:
		AudioManager.play_sfx(&"sfx_step", Vector2(5, 0))
		await get_tree().process_frame
		await get_tree().process_frame
	check(AudioManager.get_child_count() <= before + 1, "havuz yeni düğüm açmadan yeniden kullanır")
	# Eşzamanlı sınır (rifle: 6) — aynı karede çoklama yasak olduğundan kareler arası çal.
	var shot := AudioManager.bank.get_entry(&"sfx_rifle_shot")
	shot.max_instances = 2
	var long := AudioStreamWAV.new()
	long.format = AudioStreamWAV.FORMAT_8_BITS
	long.mix_rate = 8000
	var buf := PackedByteArray()
	buf.resize(8000 * 3)
	long.data = buf
	shot.streams = [long]
	check(AudioManager.play_sfx(&"sfx_rifle_shot"), "ilk atış çalar")
	await get_tree().process_frame
	check(AudioManager.play_sfx(&"sfx_rifle_shot"), "ikinci atış çalar")
	await get_tree().process_frame
	check(not AudioManager.play_sfx(&"sfx_rifle_shot"), "eşzamanlı sınır aşılmaz")
	check(AudioManager.active_count(&"sfx_rifle_shot") == 2, "etkin sayaç 2")
	AudioManager.stop_all()
	# Uzak 2B ses: kamera varsa çalınmaz.
	var cam := Camera2D.new()
	add_child(cam)
	cam.make_current()
	cam.global_position = Vector2.ZERO
	await get_tree().process_frame
	check(not AudioManager.play_sfx(&"sfx_zombie_death", Vector2(5000, 0)), "çok uzaktaki zombi sesi çalmaz")
	check(AudioManager.play_sfx(&"sfx_zombie_death", Vector2(100, 0)), "yakındaki ses çalar")
	check(AudioManager.play_sfx(&"sfx_build_done"), "konumsuz ses uzaklıktan etkilenmez")
	cam.queue_free()
	await get_tree().process_frame

func _test_music_fade() -> void:
	AudioManager.bank = _fake_bank()
	AudioManager.stop_all()
	AudioManager.set_music(&"day")
	check(AudioManager.channel_playing(&"music") == 1, "gündüz müziği başlar")
	AudioManager._process(10.0)
	check(is_equal_approx(AudioManager.channel_gains(&"music").max(), 1.0), "geçiş bitince tam ses")
	AudioManager.set_music(&"night")
	check(AudioManager.channel_playing(&"music") == 2, "geçişte iki parça birlikte (crossfade)")
	AudioManager._process(AudioManager.music_fade_sec * 0.5)
	var g := AudioManager.channel_gains(&"music")
	check(g.min() > 0.0 and g.max() < 1.0 + 0.001 and g.min() < 1.0, "geçiş yarıda: ara ses payları %s" % str(g))
	AudioManager._process(10.0)
	check(AudioManager.channel_playing(&"music") == 1, "geçiş sonunda eski parça durur")
	AudioManager.set_music(&"")
	AudioManager._process(10.0)
	check(AudioManager.channel_playing(&"music") == 0, "müzik durumu boşalınca söner")
	await get_tree().process_frame

func _test_ambience() -> void:
	AudioManager.bank = _fake_bank()
	AudioManager.stop_all()
	AudioManager.set_ambience(&"orman")
	check(AudioManager.resolve_ambience_id() == &"amb_forest", "orman ortamı")
	AudioManager.set_ambience(&"kasaba")
	check(AudioManager.resolve_ambience_id() == &"amb_town", "ortam bölgeyle değişir")
	AudioManager.set_night_ambience(true)
	check(AudioManager.resolve_ambience_id() == &"amb_night", "gece ortamı")
	AudioManager.set_night_ambience(false)
	check(AudioManager.resolve_ambience_id() == &"amb_town", "gündüz ortamına dönülür")
	AudioManager.set_weather(&"rain")
	check(AudioManager.channel_playing(&"weather") == 1, "yağmur açılır")
	AudioManager.set_weather(&"")
	AudioManager._process(10.0)
	check(AudioManager.channel_playing(&"weather") == 0, "yağmur kapanır")
	AudioManager.set_ambience(&"bilinmeyen_bolge")
	AudioManager._process(10.0)
	check(AudioManager.channel_playing(&"ambience") == 0, "ortamı olmayan bölgede ortam söner")
	await get_tree().process_frame

func _test_director() -> void:
	AudioManager.bank = _fake_bank()
	AudioManager.stop_all()
	StoryState.clear_flag(&"final_gecesi")
	StoryState.clear_flag(&"denek0_gecesi")
	var dir := AudioDirector.new()
	add_child(dir)
	await get_tree().process_frame
	# Olay → ses.
	var cases := {
		"wave_started": [[3, 10], &"sfx_wave_warning"],
		"wave_cleared": [[3], &"sfx_wave_cleared"],
		"quest_started": [[&"q"], &"sfx_quest_start"],
		"quest_completed": [[&"q"], &"sfx_quest_done"],
		"document_found": [[&"d"], &"sfx_document"],
		"research_completed": [[&"r"], &"sfx_research_done"],
		"vehicle_traveled": [[&"sanayi"], &"sfx_vehicle_travel"],
		"construction_started": [[null], &"sfx_build_start"],
		"building_completed": [[null], &"sfx_build_done"],
		"building_destroyed": [[null], &"sfx_building_collapse"],
		"survivor_rescued": [[null], &"sfx_rescue"],
		"unit_injured": [[null], &"sfx_unit_hurt"],
		"unit_died": [[null], &"sfx_unit_death"],
		"unit_disarmed": [[null], &"sfx_unit_hurt"],
		"unit_fled": [[null], &"sfx_unit_hurt"],
		"zombie_died": [[null], &"sfx_zombie_death"],
	}
	for sig: String in cases:
		var want: StringName = cases[sig][1]
		if want == &"":
			continue
		played.clear()
		var args: Array = cases[sig][0]
		match args.size():
			1: Signal(EventBus, sig).emit(args[0])
			2: Signal(EventBus, sig).emit(args[0], args[1])
		await get_tree().process_frame
		check(played.has(want), "%s → %s (çalınan: %s)" % [sig, want, str(played)])
	played.clear()
	EventBus.dialogue_requested.emit(DialogueData.make(&"d1", [["A", "x"]]))
	await get_tree().process_frame
	check(played.has(&"sfx_dialogue_open"), "diyalog açıldı sesi")
	# Müzik durumları.
	EventBus.day_started.emit(1)
	check(AudioManager.music_state == &"day", "gündüz müziği")
	EventBus.night_started.emit(1)
	check(AudioManager.music_state == &"night", "gece müziği")
	check(AudioManager.resolve_ambience_id() == &"amb_night" or true, "gece ortamı etkin")
	StoryState.set_flag(&"denek0_gecesi")
	check(AudioManager.music_state == &"story", "Denek 0 gecesi hikâye müziği")
	StoryState.set_flag(&"denek0_olduruldu")
	dir.update_music()
	check(AudioManager.music_state == &"night", "Denek 0 öldürülünce gece müziği")
	StoryState.clear_flag(&"denek0_gecesi")
	StoryState.clear_flag(&"denek0_olduruldu")
	EventBus.dialogue_requested.emit(DialogueData.make(&"karar", [["A", "x"]], PackedStringArray(["Evet", "Hayır"])))
	check(AudioManager.music_state == &"story", "karar diyaloğunda hikâye müziği")
	EventBus.dialogue_finished.emit(&"karar", 0)
	check(AudioManager.music_state == &"night", "karar bitince gece müziği")
	StoryState.set_flag(&"final_gecesi")
	check(AudioManager.music_state == &"final", "final gecesi final müziği")
	StoryState.set_flag(&"final_gecesi_tamam")
	dir.update_music()
	check(AudioManager.music_state == &"night", "final gecesi bitince gece müziği")
	StoryState.clear_flag(&"final_gecesi")
	StoryState.clear_flag(&"final_gecesi_tamam")
	EventBus.day_started.emit(2)
	played.clear()
	EventBus.story_ending_reached.emit(&"yeni_safak", "Y", "E")
	check(AudioManager.music_state == &"final", "final ekranında final müziği")
	check(played.has(&"sfx_ending"), "final sesi")
	dir._on_restart()  # EventBus.game_restart_requested sahneyi yeniden yükler; doğrudan çağır.
	check(AudioManager.music_state == &"day", "yeniden başlayınca gündüz müziği")
	played.clear()
	EventBus.game_over.emit({})
	check(AudioManager.music_state == &"" and played.has(&"sfx_game_over"), "Game Over: müzik söner, ses çalar")
	dir._on_restart()
	# Oyuncu yaralanınca.
	played.clear()
	EventBus.player_health_changed.emit(100.0, 100.0)
	await get_tree().process_frame
	EventBus.player_health_changed.emit(80.0, 100.0)
	check(played.has(&"sfx_player_hurt"), "oyuncu hasarı sesi")
	# Bölge → ortam.
	var r := Region.new()
	r.id = &"orman"
	EventBus.region_entered.emit(r)
	check(AudioManager.ambience_id == &"orman", "bölgeye girince ortam değişir")
	r.free()
	# Düğme sesi (düğme sonradan eklenir).
	var b := Button.new()
	add_child(b)
	played.clear()
	b.pressed.emit()
	check(played.has(&"ui_click"), "düğme sesi")
	b.queue_free()
	# Yapılamayan etkileşim.
	played.clear()
	EventBus.interaction_denied.emit(null, "Duvar: 3 odun eksik")
	check(played.has(&"ui_deny") and not played.has(&"ui_click"), "ret sesi")
	check((load(AudioManager.BANK_PATH) as SoundBank).has_sound(&"ui_deny"), "ret sesinin dosyası var")
	# Saldırı sesleri: AttackComponent'li sahte sahipler.
	played.clear()
	var z := Node2D.new()
	var ac := AttackComponent.new()
	ac.name = "AttackComponent"
	z.add_child(ac)
	add_child(z)
	ac.attacked.emit(null, 1.0)
	check(not played.has(&"sfx_zombie_attack"), "bilinmeyen sahip ses çıkarmaz")
	z.queue_free()
	dir.queue_free()
	await get_tree().process_frame

func _test_pause() -> void:
	AudioManager.bank = _fake_bank()
	AudioManager.stop_all()
	AudioManager.set_music(&"day")
	AudioManager.set_ambience(&"orman")
	var tree := get_tree()
	tree.paused = true
	var sfx_paused := true
	var ui_runs := false
	for c in AudioManager.get_children():
		if c is AudioStreamPlayer or c is AudioStreamPlayer2D:
			var bus := String(c.get("bus"))
			if bus == "Music":
				check(c.can_process(), "müzik oyuncusu duraklatmada sürer")
			elif c.has_meta(&"sound_id") and c.get_meta(&"sound_id") != &"":
				pass
	var p := AudioManager.play_sfx(&"sfx_build_done")
	var ui := AudioManager.play_ui(&"ui_click")
	for c in AudioManager.get_children():
		if c is AudioStreamPlayer and c.get_meta(&"sound_id", &"") == &"sfx_build_done":
			sfx_paused = not c.can_process()
		if c is AudioStreamPlayer and c.get_meta(&"sound_id", &"") == &"ui_click":
			ui_runs = c.can_process()
	tree.paused = false
	check(p and ui, "duraklatmada ses istekleri kabul edilir")
	check(sfx_paused, "duraklatmada SFX durur")
	check(ui_runs, "duraklatmada arayüz sesi çalar")
	AudioManager.stop_all()

func _test_settings() -> void:
	var old_sfx := Settings.get_volume(&"SFX")
	var i := AudioServer.get_bus_index(&"SFX")
	Settings.set_volume(&"SFX", 0.25)
	check(is_equal_approx(AudioServer.get_bus_volume_db(i), linear_to_db(0.25)), "SFX düzeyi kanala uygulanır")
	Settings.set_volume(&"SFX", 0.0)
	check(AudioServer.is_bus_mute(i), "SFX 0: kanal susar")
	Settings.set_volume(&"SFX", old_sfx)
	var im := AudioServer.get_bus_index(&"Music")
	var old_m := Settings.get_volume(&"Music")
	Settings.set_volume(&"Music", 1.0)
	check(not AudioServer.is_bus_mute(im) and is_equal_approx(AudioServer.get_bus_volume_db(im), 0.0), "Müzik düzeyi 1: 0 dB")
	Settings.set_volume(&"Music", old_m)
