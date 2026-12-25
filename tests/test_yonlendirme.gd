extends Node
## Aşama 1b, açılış ve yönlendirme: tek pano ve tek cümleden sonra en çok iki dokunuşla kontrol, oyunu
## durdurmayan diyalog kutusu, nesneye yaklaşınca çıkan ve iş yapılınca düşen ipuçları, ipucunun yeri, gece
## çadıra giren kamp. Dokunuşlar gerçek ekran olaylarıdır.

const MAP := "res://scenes/world/test_map.tscn"
const ZOMBIE := preload("res://scenes/enemies/zombie.tscn")
const HINT_FILE := "user://hints_test_yonlendirme.cfg"
## Boş ekran noktası (kontrollerin, HUD'un ve diyalog kutusunun dışında).
const FREE := Vector2(470, 200)

var failures := 0
var map: Node
var player: Player
var touch: TouchControls
var box: DialogueBox
var hints: HintOverlay
var hud: Hud

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (yönlendirme): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _sec(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout
	await get_tree().process_frame

func _touch(pressed: bool, p := FREE, finger := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = get_tree().root.get_final_transform() * p
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _tap(p: Vector2, finger := 0) -> void:
	_touch(true, p, finger)
	await get_tree().process_frame
	await get_tree().process_frame
	_touch(false, p, finger)
	await get_tree().process_frame
	await get_tree().process_frame

func _reset() -> void:
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	Equipment.reset()
	Weather.reset()
	DayNightManager.reset()

func _open_map() -> void:
	_reset()
	map = load(MAP).instantiate()
	add_child(map)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	touch = map.get_node("UI/TouchControls") as TouchControls
	box = map.get_node("UI/DialogueBox") as DialogueBox
	hints = map.get_node("UI/HintOverlay") as HintOverlay
	hud = map.get_node("UI/Hud") as Hud

func _close_map() -> void:
	get_tree().paused = false
	map.queue_free()
	await _physics()

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _go(x: float) -> void:
	player.global_position.x = x
	player.camera.reset_smoothing()
	await _physics(5)

func run() -> int:
	var old_hints := HintStore.path
	var old_settings: String = Settings.path
	var old_lang: String = Settings.language
	HintStore.path = HINT_FILE
	HintStore.reset()
	Settings.path = "user://test_yonlendirme_settings.cfg"
	await _test_opening()
	await _test_dialogue_box()
	await _test_near_hints()
	_test_quest_line_after_load()
	await _close_map()
	await _test_done_skips()
	await _test_fire_and_order()
	await _test_hint_place()
	await _test_subtitle_over_hint()
	await _close_map()
	await _test_camp_night()
	_test_texts()
	_reset()
	HintStore.reset()
	HintStore.path = old_hints
	DirAccess.remove_absolute(Settings.path)
	Settings.path = old_settings
	Settings.language = old_lang
	Settings._apply_language()
	return failures

# --- Açılış ---
func _test_opening() -> void:
	CutsceneDirector.autoplay_headless = true
	_open_map()
	var cut := (map.get_node("Systems/CutsceneDirector") as CutsceneDirector).player
	for i in 30:
		if cut.is_playing():
			break
		await get_tree().process_frame
	check(cut.is_playing() and cut.data.panels.size() == 1 and get_tree().paused, "açılış tek pano")
	await _tap(Vector2(320, 150))
	check(cut.is_playing() and cut.text_complete(), "bir dokunuş bir kez sayılır: önce metin tamamlanır")
	await _tap(Vector2(320, 150))
	check(not cut.is_playing() and not get_tree().paused, "ikinci dokunuşla oyun başlar")
	check(box.is_showing() and box.current_id() == &"bolum1_baslangic" and box.queue_size() == 0, "ardından yalnız Ece'nin cümlesi")
	check(box._current.lines.size() == 1 and box.speaker_text() == "Ece", "tek cümle: %s" % box.body_text())
	check(touch.is_visible_in_tree(), "cümle ekrandayken kontroller açık")
	CutsceneDirector.autoplay_headless = false

# --- Oyunu durdurmayan diyalog ---
func _test_dialogue_box() -> void:
	# Cümle ekrandayken Karargâh'ın bedeli ödenir.
	var hq := _site("Headquarters")
	await _go(hq.global_position.x)
	check(box.is_showing() and player.current_target == hq, "Ece konuşurken Karargâh'a varılır")
	_touch(true)
	await _sec(1.6)
	_touch(false)
	check(hq.state == BuildSite.State.BUILDING, "diyalog açıkken basılı tutarak ödenir")
	box.abort()
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		(u as Node).process_mode = Node.PROCESS_MODE_DISABLED
	EventBus.dialogue_requested.emit(DialogueData.make(&"y1", [["Ece", "Bir."], ["Ece", "İki."], ["", "Üç."]]))
	await _physics()
	var r := box.panel_rect()
	var screen := touch.get_viewport_rect()
	check(screen.encloses(r), "kutu ekranın içinde: %s" % r)
	for c: Control in [touch.joystick, touch.gauges, touch.order_button, touch.menu_button]:
		check(not r.intersects(c.get_global_rect()), "kutu %s üstüne binmez: %s" % [c.name, r])
	var feet := (player.get_viewport().get_canvas_transform() * player.global_position).y
	check(r.position.y >= feet, "kutu yerleşimi kapatmaz: %s, zemin %d" % [r, int(feet)])
	# Joystick çalışır, boş yere dokunuş diyaloğu ilerletmez.
	_touch(true, touch.joystick.get_global_rect().get_center() + Vector2(30, 0), 1)
	await _physics(4)
	check(player.velocity.x > 0.0, "diyalog açıkken yürünür")
	await _tap(FREE)
	check(box.body_text() == "Bir.", "kutunun dışına dokunmak ilerletmez")
	await _tap(r.get_center())
	check(box.body_text() == "İki.", "kutuya dokunmak bir satır ilerletir: %s" % box.body_text())
	_touch(false, Vector2.ZERO, 1)
	await _physics()
	# Süre dolunca geçer; oyun duraklıyken beklenir.
	var menu := map.get_node("UI/ManagementMenu") as ManagementMenu
	menu.open()
	box._process(60.0)
	check(menu.is_open() and box.body_text() == "İki." and not box._panel.visible, "menü açıkken kutu gizlenir, süre işlemez")
	menu.close()
	box._process(box.auto_min_sec * 0.5)
	check(box.body_text() == "İki.", "süre dolmadan geçmez")
	box._process(box.auto_min_sec)
	check(box.body_text() == "Üç.", "okuma süresi dolunca kendiliğinden geçer")
	check(App.handle_back() == &"opened_pause", "geri tuşu diyalog açıkken de duraklatma menüsünü açar")
	App.handle_back()
	box.abort()
	# En uzun gerçek cümle de zemin bandına sığar.
	for lang in Settings.LANGUAGES:
		TranslationServer.set_locale(lang)
		for f in DirAccess.get_files_at("res://data/dialogues"):
			var d := load("res://data/dialogues/" + f) as DialogueData
			if d == null or d.pauses_game:
				continue
			EventBus.dialogue_requested.emit(d)
			for i in d.lines.size():
				await get_tree().process_frame
				await get_tree().process_frame
				check(box.panel_rect().position.y >= feet - 4.0, "%s/%s satır %d yerleşimi kapatmaz: %s" % [lang, d.id, i, box.panel_rect()])
				if i < d.lines.size() - 1:
					box.advance()
			box.abort()
	TranslationServer.set_locale("tr")

# --- İpuçları ---
func _test_near_hints() -> void:
	HintStore.reset()
	await _physics()
	hints._panel.visible = false
	hints._queue.clear()
	var hq := _site("Headquarters")
	hq.job.add_work(100000.0)
	await _physics(6)
	var site := _site("WallNearLeft")
	ResourceManager.add(Const.RES_WOOD, 50)
	check(site.revealed, "duvar noktası açık")
	await _go(-300.0)
	hints._panel.visible = false
	hints._queue.clear()
	HintStore.reset()
	check(hints.near_hint() != HintOverlay.PAY, "uzaktayken ödeme ipucu yok")
	await _go(site.global_position.x)
	await _sec(hints.near_delay + 0.2)
	check(hints.current_id() == HintOverlay.PAY, "kaba inşaata yaklaşınca ödeme ipucu: %s" % hints.current_id())
	check(hints.current_text().contains("basılı tut"), "ipucu basılı tutmayı anlatır")
	_touch(true)
	await _sec(1.6)
	_touch(false)
	check(site.state == BuildSite.State.BUILDING, "duvarın bedeli ödendi")
	hints._process(hints.min_read)
	check(not hints.is_showing(), "iş yapılınca ipucu kapanır")

	# Başka bir nesneye varınca onun ipucu gelir; yanından yürüyüp geçilen nesneninki harcanmaz.
	var hq2 := _site("Headquarters")
	var rack := hq2.building.get_node("WeaponStand") as RoleStand
	hints._panel.visible = false
	hints._queue.clear()
	player.set_physics_process(false)
	player._set_target(null)
	hints.show_hint(&"morale")
	hints._process(hints.min_read)
	player._set_target(rack)
	player.velocity.x = player.speed
	hints._process(0.0)
	hints._process(0.5)
	check(hints.current_id() == &"morale", "yürüyüp geçerken ipucu çıkmaz")
	player.velocity.x = 0.0
	hints._process(hints.near_delay)
	check(hints.current_id() == HintOverlay.STAND and hints.queued_hints().has(&"morale"), "durunca askının ipucu çıkar, yarıda kalan sıraya döner: %s" % hints.current_id())
	_test_leave_closes(rack)
	player.set_physics_process(true)

## Nesnenin ipucusu, lider nesneden ayrılınca kısa sürede kapanır.
func _test_leave_closes(rack: RoleStand) -> void:
	hints.set_process(false)
	hints._queue.clear()
	player.velocity.x = 0.0
	player._set_target(rack)
	hints.show_hint(HintOverlay.STAND)
	for i in 12:
		hints._process(0.25)
	check(hints.current_id() == HintOverlay.STAND, "nesnenin yanındayken ipucu durur")
	player._set_target(null)
	hints._process(hints.leave_delay * 0.5)
	player._set_target(rack)
	hints._process(0.1)
	player._set_target(null)
	hints._process(hints.leave_delay * 0.5)
	check(hints.is_showing(), "bir anlık seçim değişimi kapatmaz")
	hints._process(hints.leave_delay)
	check(not hints.is_showing(), "ayrılınca kapanır")
	# Yeni çıkmış ipucu okunacak kadar kalır, sonra kapanır.
	hints.show_hint(HintOverlay.STAND)
	hints._process(hints.min_read * 0.5)
	check(hints.is_showing(), "ayrılsa da en az %.0f sn görünür" % hints.min_read)
	hints._process(hints.min_read * 0.6)
	check(not hints.is_showing(), "en az süre dolunca kapanır")
	# Nesneye bağlı olmayan ipucu etkilenmez.
	hints.show_hint(HintOverlay.RUN)
	hints._process(hints.min_read + 1.0)
	check(hints.current_id() == HintOverlay.RUN, "nesnesiz ipucu süresince durur")
	# Yeni bildirim ve uzayan görev satırı ipucunu aynı anda iter (kare beklenmez).
	hud.tick_notices(100.0)
	hud._place_below()
	hints.layout()
	for text: String in ["Canın azaldı: Karargâh'ın yanında dolar", "Birinci uzun deneme bildirimi: ipucuna binmesin diye", "İkinci uzun deneme bildirimi: ipucuna binmesin diye"]:
		hud.notify(text)
		check(not hints.panel_rect().intersects(hud.notice_rect()), "yeni bildirim ipucuna binmez: %s %s" % [hints.panel_rect(), hud.notice_rect()])
	hud._quest_label.text = "Görev: Kasaba girişindeki kişiyi kurtar (zombilere dikkat) ve yerleşime dön"
	hud.layout()
	check(not hints.panel_rect().intersects(hud.quest_rect()) and not hints.panel_rect().intersects(hud.notice_rect()), "uzayan görev satırı ipucuna binmez: %s %s" % [hints.panel_rect(), hud.quest_rect()])
	hud.refresh_quest()
	hud.tick_notices(100.0)
	hints._panel.visible = false
	hints.set_process(true)

## Kayıt yüklenince görev satırı ilk ilerlemeyi beklemeden görünür.
func _test_quest_line_after_load() -> void:
	var qm := QuestManager.find(get_tree())
	var data := qm.get_save_data()
	qm._active.clear()
	hud.refresh_quest()
	check(hud.quest_text() == "", "görev yokken satır boş")
	qm.load_save_data(data)
	EventBus.load_completed.emit(true)
	check(hud.quest_text().contains("duvar"), "yüklemeden sonra görev satırı: '%s'" % hud.quest_text())

## Yapılmış işin ipucu, ilk kez yaklaşınca da çıkmaz.
func _test_done_skips() -> void:
	HintStore.reset()
	_open_map()
	await _physics(5)
	# Yürümeyen oyuncuya hareket ipucu çıkar.
	player.set_physics_process(false)
	player._set_target(null)
	hints._process(hints.first_delay + 0.1)
	hints._process(hints.context_delay + 0.1)
	check(hints.current_id() == HintOverlay.MOVE, "yürümeyen oyuncuya hareket ipucu: %s" % hints.current_id())
	hints._panel.visible = false
	HintStore.reset()
	player.velocity.x = player.speed
	hints._process(0.5)
	check(HintStore.is_seen(HintOverlay.MOVE), "yürüyen oyuncuya hareket ipucu çıkmaz")
	hints._process(hints.run_after / player.speed)
	hints._process(hints.context_delay)
	check(hints.current_id() == HintOverlay.RUN, "uzun süre yürüyene koşu ipucu: %s" % hints.current_id())
	hints._panel.visible = false
	HintStore.reset()
	player.is_running = true
	hints._process(0.1)
	check(HintStore.is_seen(HintOverlay.RUN) and not hints.queued_hints().has(HintOverlay.RUN) and not hints.is_showing(), "koşana çıkmaz")
	player.is_running = false
	player.velocity.x = 0.0
	# Kaynak yetmeyince reddedilen dokunuş iş sayılmaz; ödenen inşaat sayılır.
	var hq := _site("Headquarters")
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	ResourceManager.spend({Const.RES_WOOD: wood})
	player._set_target(hq)
	hq.interact(player)
	check(not HintStore.is_seen(HintOverlay.PAY), "reddedilen etkileşim ipucunu düşürmez")
	hints._process(0.0)
	ResourceManager.add(Const.RES_WOOD, wood)
	hq.interact(player)
	check(HintStore.is_seen(HintOverlay.PAY), "ödenmiş inşaat ipucunu düşürür")
	player._set_target(_site("WallNearLeft"))
	check(hints.near_hint() == &"", "sonraki noktada ödeme ipucu çıkmaz")
	# Kamp ve askı kendi ipucunu verir, kilitli nesne vermez.
	var camp := map.get_node("Regions/Baslangic/Camps/KampDogu") as SurvivorCamp
	check(HintOverlay.hint_for(camp.waiting()[0], player) == HintOverlay.CAMP, "kampta işe alma ipucu")
	hq.job.add_work(100000.0)
	await _physics(5)
	var rack := hq.building.get_node("WeaponStand") as RoleStand
	check(HintOverlay.hint_for(rack, player) == HintOverlay.STAND, "silah askısında asker ipucu")
	check(HintOverlay.hint_for(_site("ResearchDesk"), player) == &"", "kilitli noktada ipucu yok")
	player._set_target(null)

func _test_fire_and_order() -> void:
	hints._panel.visible = false
	hints._queue.clear()
	HintStore.reset()
	HintStore.mark_seen(HintOverlay.MOVE)
	HintStore.mark_seen(HintOverlay.RUN)
	var z := ZOMBIE.instantiate() as Node2D
	map.add_child(z)
	z.global_position = player.global_position + Vector2(hints.fire_range + 200.0, 0)
	z.process_mode = Node.PROCESS_MODE_DISABLED
	TargetIndex.invalidate()
	check(hints.near_hint() == &"", "uzaktaki zombi ipucu vermez")
	z.global_position.x = player.global_position.x + hints.fire_range - 20.0
	TargetIndex.invalidate()
	check(hints.near_hint() == HintOverlay.FIRE, "zombi yaklaşınca ateş ipucu")
	hud.tick_notices(1000.0)
	hints.show_hint(&"weather")
	hints._process(0.01)
	hints._process(hints.near_delay + 0.1)
	check(hints.current_id() == HintOverlay.FIRE, "ateş ipucu ekrandaki ipucunun yerine geçer: %s" % hints.current_id())
	z.free()
	TargetIndex.invalidate()
	HintStore.reset()
	player.gun.set_ammo(5, 12)
	check(HintStore.is_seen(HintOverlay.FIRE), "ateş etmiş oyuncuya ateş ipucu çıkmaz")
	# İlk askerle emir ipucu; emir verilmişse çıkmaz.
	hints._panel.visible = false
	hints._queue.clear()
	var um := map.get_node("Systems/UnitManager") as UnitManager
	check(not hints.queued_hints().has(HintOverlay.ORDER), "asker yokken emir ipucu yok")
	um.spawn_unit(Const.ROLE_SOLDIER, player.global_position)
	await _physics()
	check(touch.order_button.visible and hints.queued_hints().has(HintOverlay.ORDER), "ilk askerle emir ipucu istenir: %s" % str(hints.queued_hints()))
	um.toggle_order(player.global_position.x)
	check(HintStore.is_seen(HintOverlay.ORDER) and not hints.queued_hints().has(HintOverlay.ORDER), "Topla'ya basılınca emir ipucu düşer")

func _test_hint_place() -> void:
	hud.tick_notices(100.0)
	hud.reveal(1000.0)  # gizlenenler de açıkken yer kalmalı
	player.set_physics_process(true)
	for lang in Settings.LANGUAGES:
		TranslationServer.set_locale(lang)
		hud.refresh_quest()
		for size in [Vector2i(640, 360), Vector2i(780, 360), Vector2i(640, 480), Vector2i(480, 360)]:
			get_tree().root.content_scale_size = size
			await get_tree().process_frame
			for h: Array in HintOverlay.HINTS + HintOverlay.CONTEXT_HINTS:
				hints.show_hint(h[0])
				await get_tree().process_frame
				await get_tree().process_frame
				hints.layout()
				var r := hints.panel_rect()
				var tag := "%s %s %s" % [h[0], lang, size]
				check(hud.quest_rect().has_area() and not r.intersects(hud.quest_rect()), "ipucu görev satırına binmez (%s): %s / %s" % [tag, r, hud.quest_rect()])
				check(not r.intersects(hud.panel_rect()) and not r.intersects(hud.notice_rect()) and not r.intersects(touch.menu_button.get_global_rect()), "ipucu HUD'a binmez (%s): %s" % [tag, r])
				check(touch.get_viewport_rect().encloses(r), "ipucu ekranda (%s): %s" % [tag, r])
	get_tree().root.content_scale_size = Vector2i(640, 360)
	TranslationServer.set_locale("tr")

## Telsiz açıldığı an ekrandaki ipucu söner (oyun duraklıyken de), bitince geri gelir. Uzayan görev satırı altyazıyı
## aynı anda kaydırır.
func _test_subtitle_over_hint() -> void:
	player.set_physics_process(false)
	var rp := RecordingPlayer.ensure(get_tree(), map)
	var rec: RecordingData = load("res://data/story/recordings/son_nobetci.tres")
	hints.show_hint(HintOverlay.CALL)
	get_tree().paused = true
	check(rp.play(rec) and rp.is_playing(), "telsiz çalar")
	check(not hints.is_showing(), "telsiz açılınca ipucu aynı anda söner")
	get_tree().paused = false
	rp._layout()
	var label := hud.get("_quest_label") as Label
	var text := label.text
	label.text = "Görev: Sanayi barikatını aç (tehlikeli yol: askerlerini topla)"
	hud.layout()
	check(rp.panel_rect().has_area() and not rp.panel_rect().intersects(hud.quest_rect()), "uzayan görev satırı altyazıya binmez: %s / %s" % [rp.panel_rect(), hud.quest_rect()])
	label.text = text
	hud.layout()
	rp.stop()
	await get_tree().process_frame
	await get_tree().process_frame
	check(hints.is_showing() and hints.current_id() == HintOverlay.CALL, "telsiz bitince ipucu geri gelir: %s" % hints.current_id())
	player.set_physics_process(true)

# --- Kamp ---
func _test_camp_night() -> void:
	_open_map()
	await _physics(5)
	var camp := map.get_node("Regions/Baslangic/Camps/KampDogu") as SurvivorCamp
	for i in 20:
		camp.load_save_data({"waiting": 2, "next": 0})
		var people := camp.waiting()
		if people.size() != 2 or absf(people[0].position.x - people[1].position.x) < camp.min_gap:
			check(false, "bekleyenler üst üste durmaz: %s" % [people.map(func(p: Survivor) -> float: return p.position.x)])
			break
	var s := camp.waiting()[0]
	var home := s.position.x
	check(s.visible and s.can_interact(player), "gündüz kişi kampın önünde")
	ResourceManager.add(Const.RES_FOOD, 10)
	await _go(s.global_position.x)
	check(player.current_target != null and player.current_target is Survivor, "kişi seçilebilir")
	DayNightManager.skip_phase()
	await _physics()
	check(DayNightManager.is_night(), "gece başladı")
	check(not s.can_interact(player), "gece işe alınamaz")
	await _sec(camp.spread / camp.walk_speed + 0.2)
	check(not s.visible and is_zero_approx(s.position.x), "gece kişi çadıra girip gizlenir")
	check(not player.current_target is Survivor, "gizlenen kişi seçili kalmaz")
	check(camp.waiting_count() >= 1, "gizlenen kişi kampta sayılır")
	# Gece alınmış kayıt: kişiler çadırda kurulur, sabah çıkar.
	camp.load_save_data(camp.get_save_data())
	s = camp.waiting()[0]
	check(not s.visible and s.sheltered, "gece kaydı yüklenince de çadırda")
	home = camp._homes[s]
	DayNightManager.skip_phase()
	await _sec(camp.spread / camp.walk_speed + 0.2)
	check(not DayNightManager.is_night() and s.visible and is_equal_approx(s.position.x, home) and s.can_interact(player), "gün doğunca yerine döner")
	await _close_map()

# --- Metinler ---
func _test_texts() -> void:
	var q := load("res://data/quests/bolum1_ilk_siginak.tres") as QuestData
	var order: Array = q.objectives.map(func(o: QuestObjective) -> String: return "%s:%s" % [o.type, o.target])
	check(order == ["build:headquarters", "build:wall", "survive_nights:total", "role:soldier", "build:watchtower"], "Bölüm 1 sırası: %s" % str(order))
	check(String(q.start_dialogue.lines[0].text).contains("Karargâh"), "ilk cümle ilk hedefi söyler")
	check(String(q.complete_dialogue.lines[0].text).contains("asker"), "bitiş konuşması ilk askeri anar")
	var director := StoryDirector.new()
	check(director.broadcast(1) == null, "açılışta ayrıca telsiz diyaloğu yok")
	director.free()
	# Kaldırılan "Kullan" düğmesini ya da eski savaş kuralını anlatan ipucu kalmadı.
	for h: Array in HintOverlay.HINTS + HintOverlay.CONTEXT_HINTS:
		check(not String(h[1]).contains("Kullan"), "ipucu olmayan düğmeyi anlatmaz: %s" % h[1])
