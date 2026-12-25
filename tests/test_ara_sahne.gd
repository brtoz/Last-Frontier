extends Node
## B2: ara sahneler ve ses kayıtları. Veri bütünlüğü, tetikler (bir kez), "Geç", final sırası,
## sessiz kipte altyazı, bulunan kayıtların kayda girmesi, tekrar izleme ve arşiv.

const TEST_SETTINGS := "user://b2_test_settings.cfg"
const DIRECTOR_SCENE := preload("res://scenes/story/cutscene_director.tscn")
const ENDING_SCENE := preload("res://scenes/ui/ending_screen.tscn")
const GALLERY_SCENE := preload("res://scenes/story/cutscene_gallery.tscn")
const PICKUP_SCENE := preload("res://scenes/story/recording_pickup.tscn")
const CUTSCENE_IDS: Array[StringName] = [&"acilis", &"buyuk_saldiri", &"yeralti", &"yeni_safak", &"kapali_kapilar"]

var failures := 0
var _old_path := ""
var _events: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_old_path = Settings.path
	Settings.path = TEST_SETTINGS
	DirAccess.remove_absolute(TEST_SETTINGS)
	StoryState.reset()
	CutsceneDirector.autoplay_headless = true
	var on_start := func(id: StringName) -> void: _events.append(["start", id])
	var on_end := func(id: StringName) -> void: _events.append(["end", id])
	EventBus.cutscene_started.connect(on_start)
	EventBus.cutscene_finished.connect(on_end)

	_test_data()
	_test_recording_data()
	await _test_triggers()
	await _test_ending_order()
	await _test_recordings()
	await _test_gallery_and_menu()
	_test_save()

	EventBus.cutscene_started.disconnect(on_start)
	EventBus.cutscene_finished.disconnect(on_end)
	CutsceneDirector.autoplay_headless = false
	StoryState.reset()
	get_tree().paused = false
	for g in [CutscenePlayer.GROUP, RecordingPlayer.GROUP]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	DirAccess.remove_absolute(TEST_SETTINGS)
	Settings.path = _old_path
	await get_tree().process_frame
	return failures

# --- Veri ---
func _test_data() -> void:
	var lib := CutsceneLibrary.get_default()
	check(lib != null, "kütüphane yükleniyor")
	if lib == null:
		return
	check(lib.title != "" and lib.description != "", "kütüphane başlığı ve boş liste metni")
	check(lib.cutscenes.size() == 5, "beş ara sahne (%d)" % lib.cutscenes.size())
	for id in CUTSCENE_IDS:
		var d := lib.get_cutscene(id)
		check(d != null, "%s sahnesi var" % id)
		if d == null:
			continue
		check(ResourceLoader.exists("res://data/story/cutscenes/%s.tres" % id), "%s.tres yerinde" % id)
		check(d.title != "", "%s başlığı" % id)
		# Açılış tek panodur (Aşama 1b: kontrole en çok iki dokunuş).
		check(d.panels.size() == 1 if id == &"acilis" else (d.panels.size() >= 3 and d.panels.size() <= 5), "%s pano sayısı (%d)" % [id, d.panels.size()])
		for i in d.panels.size():
			var p := d.panels[i]
			check(p.texture != null, "%s pano %d görseli" % [id, i + 1])
			if p.texture != null:
				var s := p.texture.get_size()
				check(s.x >= 640 and s.y >= 360, "%s pano %d en az 640x360 (%s)" % [id, i + 1, s])
				check(p.texture.resource_path == "res://assets/story/cutscenes/%s_%d.png" % [id, 3 if id == &"acilis" else i + 1], "%s pano %d dosya adı" % [id, i + 1])
			check(p.text.strip_edges() != "" and p.text.length() <= 140, "%s pano %d metni kısa ve dolu" % [id, i + 1])
			check(p.duration > 0.0, "%s pano %d süresi" % [id, i + 1])
			check(absf(p.pan_from.x) <= 1.0 and absf(p.pan_to.y) <= 1.0, "%s pano %d kaydırma -1..1" % [id, i + 1])
			check(FileAccess.get_file_as_string("res://tools/art/ortam/panolar.py").contains("def %s_%d()" % [id, 3 if id == &"acilis" else i + 1]), "%s pano %d üreticisi" % [id, i + 1])
	# Tetikler.
	check(lib.get_cutscene(&"acilis").trigger_chapter == 1, "açılış: yeni oyunda bölüm 1")
	check(lib.get_cutscene(&"buyuk_saldiri").trigger_flag == &"bolum3_tamam", "ilk büyük saldırı: bolum3_tamam")
	check(lib.get_cutscene(&"yeralti").trigger_flag == &"lab_kayitlari_alindi", "yer altı: laboratuvar kayıtları")
	check(lib.get_cutscene(&"yeni_safak").trigger_ending == StoryDirector.ENDING_NEW_DAWN, "Yeni Şafak finali")
	check(lib.get_cutscene(&"kapali_kapilar").trigger_ending == StoryDirector.ENDING_CLOSED_DOORS, "Kapalı Kapılar finali")
	check(lib.get_cutscene(&"yeni_safak").music == &"final", "final müziği")
	# Bayrakları gerçekten bir yer koyuyor (görev ödülü / StoryPoint).
	check(_any_data_contains("res://data/quests", "bolum3_tamam"), "bolum3_tamam görev verisinde")
	check(_any_scene_contains("res://scenes/world/regions/yeralti.tscn", "lab_kayitlari_alindi"), "lab_kayitlari_alindi Yer Altı'nda")

func _test_recording_data() -> void:
	var lib := CutsceneLibrary.get_default()
	if lib == null:
		return
	check(lib.recordings.size() >= 8 and lib.recordings.size() <= 10, "8-10 ses kaydı (%d)" % lib.recordings.size())
	var ids := {}
	var on_map := {}
	for r in lib.recordings:
		check(r != null and r.id != &"", "kayıt kimliği")
		if r == null:
			continue
		check(not ids.has(r.id), "%s bir kez" % r.id)
		ids[r.id] = true
		check(ResourceLoader.exists("res://data/story/recordings/%s.tres" % r.id), "%s.tres yerinde" % r.id)
		check(r.title != "" and r.speaker != "" and r.voice.length() > 20, "%s başlık, konuşan, ses tarifi" % r.id)
		check(r.kind in [&"tape", &"radio"], "%s türü" % r.id)
		check(not r.lines.is_empty(), "%s satırları" % r.id)
		for l in r.lines:
			check(String(l.get("speaker", "")) != "" and String(l.get("text", "")) != "", "%s satırı dolu" % r.id)
		check(r.audio_path("tr") == "res://assets/story/recordings/%s_tr.ogg" % r.id, "%s TR dosya adı" % r.id)
		check(r.audio_path("en") == "res://assets/story/recordings/%s_en.ogg" % r.id, "%s EN dosya adı" % r.id)
		check(r.target_seconds >= 10.0 and r.target_seconds <= 40.0, "%s hedef süre" % r.id)
		check((r.region != &"") != (r.found_on_flag != &""), "%s ya haritada ya bir anda bulunur" % r.id)
		if r.region != &"":
			on_map[r.id] = String(r.region)
	# Haritadaki teypler: bölge sahnesinde StoryMarkers altında, bir işaretin üzerinde.
	for id in on_map:
		var path := "res://scenes/world/regions/%s.tscn" % on_map[id]
		var root := (load(path) as PackedScene).instantiate()
		var found := false
		for n in _all(root):
			if n is RecordingPickup and (n as RecordingPickup).recording != null and (n as RecordingPickup).recording.id == id:
				found = true
				var markers := root.get_node_or_null("StoryMarkers")
				check(markers != null and markers.is_ancestor_of(n), "%s teybi StoryMarkers altında" % id)
				check(n.get_parent() is Marker2D, "%s teybi bir işaretin üzerinde" % id)
		check(found, "%s teybi %s bölgesinde" % [id, on_map[id]])
		root.free()
	# Telsiz/belge anlarının bayrakları.
	for r in lib.recordings:
		if r.found_on_flag != &"":
			check(r.found_on_flag in [&"bolum1_tamam", &"askeri_kayitlari", &"selim_tanisildi"], "%s bilinen bayrak: %s" % [r.id, r.found_on_flag])
	# İngilizce çeviri var.
	var t := load("res://locale/en_content.po") as Translation
	for r in lib.recordings:
		check(t.get_message(r.title) != "", "%s başlığı çevrili" % r.id)
		for l in r.lines:
			check(t.get_message(String(l.text)) != "", "%s satırı çevrili" % r.id)
	for d in lib.cutscenes:
		for p in d.panels:
			check(t.get_message(p.text) != "", "%s pano metni çevrili" % d.id)

# --- Tetikler ---
func _test_triggers() -> void:
	StoryState.reset()
	_events.clear()
	var dir: CutsceneDirector = DIRECTOR_SCENE.instantiate()
	add_child(dir)
	var player := dir.player
	player.fade_time = 0.0
	check(player != null and dir.recordings != null, "yönetmen oynatıcıları kurar")
	check(CutsceneDirector.find(get_tree()) == dir, "grup cutscene_director")
	# Açılış: yeni oyunda bölüm 0 → 1.
	StoryState.set_chapter(1)
	check(player.is_playing() and player.data.id == &"acilis", "yeni oyunda açılış oynar")
	check(get_tree().paused, "ara sahnede oyun duraklar")
	check(_events.has(["start", &"acilis"]), "cutscene_started(acilis)")
	check(StoryState.has_flag(&"ara_sahne_acilis"), "gösterildi bayrağı kayda girer")
	check(CutsceneLibrary.is_unlocked(&"acilis"), "tekrar izlemeye açıldı (Settings)")
	check(player.current_texture() != null and player.panel_index() == 0, "ilk pano görseli")
	check(player.current_text() == tr(dir.library.get_cutscene(&"acilis").panels[0].text), "alt bant metni")
	# Dokunuş: önce metni tamamlar, sonra sonraki pano.
	check(not player.text_complete(), "metin harf harf yazılıyor")
	player.advance()
	check(player.text_complete() and player.panel_index() == 0, "ilk dokunuş metni tamamlar")
	player.advance()
	check(not player.is_playing(), "tek pano: ikinci dokunuş açılışı bitirir")
	check(not get_tree().paused, "bitince oyun devam eder")
	check(_events.has(["end", &"acilis"]), "cutscene_finished(acilis)")
	# Çok panolu sahne.
	player.play(dir.library.get_cutscene(&"yeralti"), true)
	player.advance()
	player.advance()
	check(player.panel_index() == 1, "ikinci dokunuş sonraki pano")
	# Ken Burns: zamanla görsel kayar.
	var p0 := player.image_position()
	player._process(4.0)
	check(player.image_position() != p0, "pano yavaşça kayar (%s → %s)" % [p0, player.image_position()])
	check(player.image_position() == player.image_position().round(), "kaydırma tam piksel")
	# Süre dolunca kendiliğinden geçer.
	player._process(60.0)
	check(player.panel_index() == 2, "süre dolunca sonraki pano")
	# Geç.
	player.skip_button().pressed.emit()
	check(not player.is_playing(), "Geç sahneyi bitirir")
	check(not get_tree().paused, "bitince oyun devam eder")
	# Bir kez: bölüm değişse de, tetik yeniden gelse de tekrar oynamaz.
	StoryState.chapter = 0
	StoryState.set_chapter(1)
	check(not player.is_playing(), "açılış ikinci kez oynamaz")
	check(not dir.trigger(dir.library.get_cutscene(&"acilis")), "trigger gösterilmişe false")
	# Bayrak tetiği: Bölüm 3 bitince (beşinci gece sonrası).
	StoryState.set_flag(&"besinci_gece")
	check(not player.is_playing(), "başka bayrak oynatmaz")
	StoryState.set_flag(&"bolum3_tamam")
	check(player.is_playing() and player.data.id == &"buyuk_saldiri", "bolum3_tamam → ilk büyük saldırı")
	# Oynarken gelen tetik sıraya girer.
	StoryState.set_flag(&"lab_kayitlari_alindi")
	check(player.data.id == &"buyuk_saldiri", "oynayan sahne kesilmez")
	player.skip()
	check(player.is_playing() and player.data.id == &"yeralti", "sıradaki sahne (yer altı) arkasından oynar")
	# Android geri tuşu açık ara sahneyi geçer (App.handle_back).
	if App.pause_menu() != null:
		check(App.handle_back() == &"skipped_cutscene", "geri tuşu ara sahneyi geçer")
	else:
		player.skip()
	check(not player.is_playing() and not get_tree().paused, "sıra bitti")
	# Son panoda dokunuş sahneyi bitirir.
	StoryState.clear_flag(&"ara_sahne_yeralti")
	dir.trigger(dir.library.get_cutscene(&"yeralti"))
	for i in 20:
		player.advance()
	check(not player.is_playing(), "son panodan sonra dokunuş bitirir")
	# Ekransızda kendiliğinden oynamaz (testler/simülasyon durmasın).
	CutsceneDirector.autoplay_headless = false
	StoryState.clear_flag(&"ara_sahne_yeralti")
	check(not dir.trigger(dir.library.get_cutscene(&"yeralti")), "ekransızda kendiliğinden oynamaz")
	CutsceneDirector.autoplay_headless = true
	# Kayıt yüklenirken bölüm değişimi açılışı oynatmaz.
	StoryState.clear_flag(&"ara_sahne_acilis")
	SaveManager._loading = true
	StoryState.chapter = 0
	StoryState.set_chapter(1)
	check(not player.is_playing(), "yüklemede açılış oynamaz")
	SaveManager._loading = false
	dir.queue_free()
	get_tree().paused = false
	await get_tree().process_frame

# --- Final: sonsöz ekranından önce ---
func _test_ending_order() -> void:
	StoryState.reset()
	for ending in [StoryDirector.ENDING_NEW_DAWN, StoryDirector.ENDING_CLOSED_DOORS]:
		var holder := Node.new()
		var ending_screen: EndingScreen = ENDING_SCENE.instantiate()
		ending_screen.fade_time = 0.0
		holder.add_child(ending_screen)  # final ekranı önce eklense de yönetmen önce bağlanır
		var dir: CutsceneDirector = DIRECTOR_SCENE.instantiate()
		holder.add_child(dir)
		add_child(holder)
		dir.player.fade_time = 0.0
		EventBus.story_ending_reached.emit(ending, "Başlık", "Sonsöz")
		check(dir.player.is_playing() and dir.player.data.id == ending, "%s ara sahnesi oynar" % ending)
		check(not ending_screen.is_shown(), "%s: sonsöz ekranı ara sahneyi bekler" % ending)
		check(AudioManager.music_state == &"final", "%s: final müziği" % ending)
		dir.player.skip()
		check(ending_screen.is_shown() and ending_screen.ending_id() == ending, "%s: ara sahneden sonra sonsöz" % ending)
		check(get_tree().paused, "%s: sonsöz ekranı oyunu duraklatır" % ending)
		ending_screen.continue_playing()
		holder.queue_free()
		get_tree().paused = false
		await get_tree().process_frame
	# Ekransız kipte (sahne yok) sonsöz beklemeden gelir.
	CutsceneDirector.autoplay_headless = false
	StoryState.reset()
	var h2 := Node.new()
	var es: EndingScreen = ENDING_SCENE.instantiate()
	es.fade_time = 0.0
	h2.add_child(es)
	h2.add_child(DIRECTOR_SCENE.instantiate())
	add_child(h2)
	EventBus.story_ending_reached.emit(StoryDirector.ENDING_NEW_DAWN, "Başlık", "Sonsöz")
	check(es.is_shown(), "ara sahne yoksa sonsöz hemen")
	es.continue_playing()
	h2.queue_free()
	CutsceneDirector.autoplay_headless = true
	get_tree().paused = false
	AudioManager.set_music(&"day")
	await get_tree().process_frame

# --- Ses kayıtları ---
func _test_recordings() -> void:
	StoryState.reset()
	var lib := CutsceneLibrary.get_default()
	var rec := lib.get_recording(&"muhtar_teybi")
	check(rec != null, "muhtar teybi")
	var rp := RecordingPlayer.ensure(get_tree(), self)
	check(rp != null and RecordingPlayer.ensure(get_tree()) == rp, "tek oynatıcı")
	# Seslendirme dosyası var (1.1.0): ses çalar, süre ses dosyasından gelir.
	check(rec.audio_stream("tr") != null and rec.audio_stream("en") != null, "seslendirme dosyaları var (TR ve EN)")
	check(rp.play(rec), "kayıt çalar")
	check(rp.is_playing() and not rp.is_silent(), "seslendirmeyle oynar")
	check(rp.subtitle_text() == tr(String(rec.lines[0].text)), "ilk altyazı")
	check(rp.speaker_text() == tr(String(rec.lines[0].speaker)), "konuşan adı")
	check(absf(rp.total_time() - rec.target_seconds) <= rec.target_seconds * 0.4, "süre hedefe yakın (%.1f)" % rp.total_time())
	rp._process(rp.total_time() * 0.6)
	check(rp.line_index() > 0, "altyazı ilerler")
	rp.stop()
	check(not rp.is_playing(), "durdurulunca kapanır")
	# Sessiz kip: ses dosyası olmayan kayıt yalnız altyazıyla, okuma süresince oynar.
	var mute := rec.duplicate() as RecordingData
	mute.id = &"test_sessiz_kayit"
	check(mute.audio_stream("tr") == null, "ses dosyası olmayan kayıt (sessiz kip)")
	check(rp.play(mute), "sessiz kayıt çalar")
	check(rp.is_playing() and rp.is_silent(), "sessiz kipte altyazıyla oynar")
	check(rp.total_time() >= mute.target_seconds, "en az hedef süre kadar (%.1f)" % rp.total_time())
	rp._process(rp.total_time() * 0.6)
	check(rp.line_index() > 0, "sessiz kipte altyazı ilerler")
	rp._process(rp.total_time())
	check(not rp.is_playing(), "okuma süresi bitince kapanır")
	# Dokununca kapanır.
	rp.play(rec)
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	rp._on_gui_input(tap)
	check(not rp.is_playing(), "dokununca kapanır")
	# Ara sahne oynarken bekler, bitince çalar.
	var dir: CutsceneDirector = DIRECTOR_SCENE.instantiate()
	add_child(dir)
	dir.player.play(lib.get_cutscene(&"acilis"), true)
	check(not rp.play(rec) and rp.queued() == rec, "ara sahne sırasında sıraya girer")
	dir.player.skip()
	check(rp.is_playing() and rp.recording == rec, "ara sahne bitince çalar")
	rp.stop()
	# Haritadaki teyp: alınca bulunur, kayda girer, gizlenir.
	var pickup: RecordingPickup = PICKUP_SCENE.instantiate()
	pickup.recording = rec
	add_child(pickup)
	await get_tree().process_frame
	check(pickup.can_interact(null) and pickup.visible, "teyp alınabilir")
	check(pickup.get_prompt().contains(tr(rec.title)), "istem kayıt adını gösterir")
	pickup.interact(null)
	check(StoryState.has_flag(rec.found_flag()), "bulunan kayıt kayda girer (kayit_ bayrağı)")
	check(not pickup.visible and not pickup.can_interact(null), "teyp gizlenir")
	check(rp.is_playing() and rp.recording == rec, "teyp alınınca çalar")
	rp.stop()
	check(not CutsceneDirector.find_recording(self, rec), "ikinci kez bulunmaz")
	# Bir anla gelen kayıt: komutanlık kayıtları → geri çekilme telsizi.
	StoryState.set_flag(&"askeri_kayitlari")
	check(StoryState.has_flag(&"kayit_geri_cekilme_emri"), "askeri_kayitlari → geri çekilme telsizi bulunur")
	check(rp.is_playing() and rp.recording.id == &"geri_cekilme_emri", "telsiz kaydı çalar")
	rp.stop()
	var found := lib.found_recordings()
	check(found.size() == 2 and found[0].id == &"muhtar_teybi", "bulunanlar listesi (%d)" % found.size())
	# Belge arşivinde dinleme.
	var page := QuestPage.new()
	add_child(page)
	page.select_sub(QuestPage.SUB_DOCS)
	page.refresh()
	var rec_buttons := 0
	for c in page._doc_list.get_children():
		if c is Button and (c as Button).text.begins_with("▶"):
			rec_buttons += 1
	check(rec_buttons == 2, "arşivde 2 kayıt düğmesi (%d)" % rec_buttons)
	page.listen_recording(&"muhtar_teybi")
	check(page.reader_title() == tr(rec.title), "okuyucuda kayıt başlığı")
	check(page.reader_text().contains(tr(String(rec.lines[1].text))), "okuyucuda döküm")
	check(rp.is_playing() and rp.recording == rec, "arşivden dinlenir")
	rp.stop()
	page.queue_free()
	pickup.queue_free()
	dir.queue_free()
	get_tree().paused = false
	await get_tree().process_frame

# --- Tekrar izleme ---
func _test_gallery_and_menu() -> void:
	StoryState.reset()
	DirAccess.remove_absolute(TEST_SETTINGS)
	check(not CutsceneGallery.has_items(), "hiç görülmemişse liste boş")
	var gal: CutsceneGallery = GALLERY_SCENE.instantiate()
	add_child(gal)
	gal.player.fade_time = 0.0
	gal.open()
	check(gal.item_count() == 0, "boş liste")
	CutsceneLibrary.unlock(&"acilis")
	CutsceneLibrary.unlock(&"yeralti")
	# Settings kaydı kilitleri silmez.
	Settings.save_settings()
	check(CutsceneLibrary.is_unlocked(&"acilis"), "Settings kaydı ara sahne bölümünü korur")
	gal.refresh()
	check(gal.item_count() == 2 and gal.item_button(0).text == tr(CutsceneLibrary.get_default().get_cutscene(&"acilis").title), "liste sırası")
	gal.item_button(1).pressed.emit()
	check(gal.player.is_playing() and gal.player.data.id == &"yeralti" and gal.player.replay, "tekrar izleme oynar")
	check(not StoryState.has_flag(&"ara_sahne_yeralti"), "tekrar izleme kayda bayrak yazmaz")
	gal.handle_back()
	check(not gal.player.is_playing() and gal.is_open(), "geri: önce sahneyi geçer")
	gal.handle_back()
	check(not gal.is_open(), "geri: sonra listeyi kapatır")
	gal.queue_free()
	get_tree().paused = false
	# Ana menü düğmesi.
	var mm: MainMenu = (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	mm.refresh()
	check(mm.cutscenes_button().visible, "ana menüde Ara Sahneler düğmesi")
	check(mm.cutscenes_button().text == tr(CutsceneLibrary.get_default().title), "düğme metni")
	mm.cutscenes_button().pressed.emit()
	check(mm.cutscene_gallery().is_open(), "düğme listeyi açar")
	check(mm.handle_back() == &"closed_cutscenes" and not mm.cutscene_gallery().is_open(), "geri tuşu listeyi kapatır")
	mm.queue_free()
	DirAccess.remove_absolute(TEST_SETTINGS)
	mm = (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	mm.refresh()
	check(not mm.cutscenes_button().visible, "hiç izlenmediyse düğme gizli")
	mm.queue_free()
	get_tree().paused = false
	await get_tree().process_frame

# --- Kayıt ---
func _test_save() -> void:
	StoryState.reset()
	var lib := CutsceneLibrary.get_default()
	StoryState.set_flag(lib.get_cutscene(&"acilis").seen_flag())
	StoryState.set_flag(lib.get_recording(&"leyla_ses_notu").found_flag())
	var data: Dictionary = JSON.parse_string(JSON.stringify(StoryState.get_save_data()))
	StoryState.reset()
	check(not CutsceneDirector.was_shown(lib.get_cutscene(&"acilis")), "sıfırlanınca gösterilmemiş")
	StoryState.load_save_data(data)
	check(CutsceneDirector.was_shown(lib.get_cutscene(&"acilis")), "yüklenince açılış gösterilmiş")
	check(lib.found_recordings().size() == 1 and lib.found_recordings()[0].id == &"leyla_ses_notu", "yüklenince bulunan kayıt")
	StoryState.reset()

# --- Yardımcılar ---
func _all(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out

func _any_data_contains(dir_path: String, needle: String) -> bool:
	var d := DirAccess.open(dir_path)
	if d == null:
		return false
	for f in d.get_files():
		if f.ends_with(".tres") and FileAccess.get_file_as_string(dir_path.path_join(f)).contains(needle):
			return true
	for sub in d.get_directories():
		if _any_data_contains(dir_path.path_join(sub), needle):
			return true
	return false

func _any_scene_contains(path: String, needle: String) -> bool:
	return FileAccess.get_file_as_string(path).contains(needle)
