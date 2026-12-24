extends Node
## W. Menü ve Android testi: ana menü, ayarlar, duraklatma, geri tuşu, arka plana alma, güvenli alan, ipuçları.
## Gerçek kayıt/ayar/ipucu dosyalarına dokunmaz (user://save_test_w, user://hints_test_w.cfg; ayarlar geri yüklenir).

const MAIN_MENU := "res://scenes/ui/menu/main_menu.tscn"
const PAUSE_MENU := "res://scenes/ui/menu/pause_menu.tscn"
const SETTINGS := "res://scenes/ui/menu/settings_screen.tscn"
const HINTS := "res://scenes/ui/menu/hint_overlay.tscn"
const MGMT := "res://scenes/ui/management_menu.tscn"

var failures := 0
var _old_save: Array = []
var _old_settings: Dictionary = {}

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	var sm := SaveManager
	_old_save = [sm.save_dir, sm.require_main_scene, sm.reload_scene_on_load, sm.min_autosave_interval_sec]
	_old_settings = {"volumes": Settings.volumes.duplicate(), "quality": Settings.quality, "fps": Settings.fps_limit}
	sm.save_dir = "user://save_test_w"
	sm.require_main_scene = false
	sm.reload_scene_on_load = false
	sm.min_autosave_interval_sec = 0.0
	sm.delete_save()
	HintStore.path = "user://hints_test_w.cfg"
	HintStore.reset()
	App.scene_change_enabled = false
	get_tree().paused = false

	_test_layout_math()
	await _test_main_menu()
	await _test_settings()
	await _test_pause_and_back()
	await _test_background_save()
	await _test_layouts_by_aspect()
	await _test_hints()

	# Temizlik
	get_tree().paused = false
	sm.delete_save()
	DirAccess.remove_absolute(sm.save_dir)
	sm.save_dir = _old_save[0]
	sm.require_main_scene = _old_save[1]
	sm.reload_scene_on_load = _old_save[2]
	sm.min_autosave_interval_sec = _old_save[3]
	HintStore.reset()
	HintStore.path = HintStore.PATH
	App.scene_change_enabled = true
	for bus: StringName in _old_settings.volumes:
		Settings.set_volume(bus, _old_settings.volumes[bus])
	Settings.set_quality(_old_settings.quality)
	Settings.set_fps_limit(_old_settings.fps)
	return failures

func _spawn(path: String, parent: Node = null) -> Node:
	var n := (load(path) as PackedScene).instantiate()
	(parent if parent != null else self).add_child(n)
	return n

# --- Güvenli alan / yerleşim ---
func _test_layout_math() -> void:
	var vp := Vector2(640, 360)
	var r := MenuLayout.content_rect(vp, Vector4.ZERO, 12.0)
	check(r == Rect2(12, 12, 616, 336), "çentiksiz içerik alanı: %s" % r)
	var notch := MenuLayout.content_rect(vp, Vector4(30, 0, 20, 8), 12.0)
	check(is_equal_approx(notch.position.x, 42.0) and is_equal_approx(notch.end.x, 608.0), "çentik kenar boşluğu: %s" % notch)
	check(is_equal_approx(notch.end.y, 340.0), "alt boşluk")
	var tiny := MenuLayout.content_rect(Vector2(40, 40), Vector4(30, 30, 30, 30), 12.0)
	check(tiny.size.x >= 1.0 and tiny.size.y >= 1.0, "aşırı boşlukta bile alan en az 1x1")
	var c := MenuLayout.centered(Rect2(0, 0, 100, 100), Vector2(300, 40))
	check(c.size == Vector2(100, 40) and c.position == Vector2(0, 30), "ortalama ve sığdırma: %s" % c)
	# Gerçek güvenli alandan (A'nın hesabı) boşluk: sağda 40 px çentik, pencere 2x ölçek.
	var ins := TouchControls.compute_insets(Rect2i(0, 0, 1240, 720), Vector2i.ZERO, Vector2i(1280, 720), vp, Vector2i(1280, 720))
	check(is_equal_approx(ins.z, 20.0) and ins.x == 0.0, "güvenli alan boşluğu sağ 20 sanal px: %s" % ins)

# --- Ana menü ---
func _test_main_menu() -> void:
	SaveManager.delete_save()
	var mm := _spawn(MAIN_MENU) as MainMenu
	await get_tree().process_frame
	check(not mm.continue_button().visible, "kayıt yokken Devam gizli")
	check(mm.new_game_button().visible and mm.settings_button().visible and mm.quit_button().visible, "diğer düğmeler görünür")
	for b: Button in [mm.continue_button(), mm.new_game_button(), mm.settings_button(), mm.quit_button()]:
		check(b.custom_minimum_size.y >= 32.0, "düğme en az 32 px yüksek: %s" % b.text)
	check((await App.continue_game()) == false, "kayıt yokken continue_game false")
	# Kayıtsızken Yeni Oyun onaysız başlar
	mm.new_game_button().pressed.emit()
	check(App.last_request == &"new_game" and not mm.confirm_visible(), "kayıtsız yeni oyun onaysız")
	App.last_request = &""
	# Kayıt oluştur
	check(SaveManager.save_game() and SaveManager.has_save(), "test kaydı yazıldı")
	mm.refresh()
	check(mm.continue_button().visible, "kayıt varken Devam görünür")
	mm.continue_button().pressed.emit()
	check(App.last_request == &"continue", "Devam isteği")
	App.last_request = &""
	# Yeni Oyun: onay sorar, vazgeçince kayıt durur
	mm.new_game_button().pressed.emit()
	check(mm.confirm_visible() and SaveManager.has_save() and App.last_request == &"", "Yeni Oyun onay sorar, kayıt silinmez")
	mm.confirm_no_button().pressed.emit()
	check(not mm.confirm_visible() and SaveManager.has_save(), "vazgeç: kayıt durur")
	# Onaylayınca kayıt silinir
	mm.new_game_button().pressed.emit()
	mm.confirm_yes_button().pressed.emit()
	check(not SaveManager.has_save() and App.last_request == &"new_game", "onay: kayıt silindi, yeni oyun")
	App.last_request = &""
	# Ayarlar ve geri tuşu
	mm.settings_button().pressed.emit()
	check(mm.settings_screen().is_open(), "Ayarlar açıldı")
	check(mm.handle_back() == &"closed_settings" and not mm.settings_screen().is_open(), "geri: ayarları kapatır")
	check(App.handle_back() == &"quit_prompt" and mm.confirm_visible(), "ana menüde geri: çıkış onayı")
	check(App.last_request == &"", "onay sorulurken çıkılmadı")
	check(mm.handle_back() == &"closed_confirm" and not mm.confirm_visible(), "ikinci geri onayı kapatır")
	mm.quit_button().pressed.emit()
	mm.confirm_yes_button().pressed.emit()
	check(App.last_request == &"quit", "çıkış onayı")
	App.last_request = &""
	mm.free()
	await get_tree().process_frame

# --- Ayarlar ---
func _test_settings() -> void:
	var s := _spawn(SETTINGS) as SettingsScreen
	await get_tree().process_frame
	s.open()
	check(s.is_open() and s.visible, "ayarlar açık")
	for row: Array in SettingsForm.VOLUME_ROWS:
		var bus: StringName = row[0]
		check(s.form().slider(bus) != null, "kaydırıcı: %s" % bus)
		s.form().slider(bus).value = 0.35
		check(is_equal_approx(Settings.get_volume(bus), 0.35), "kaydırıcı Settings'i değiştirir: %s" % bus)
		check(s.form().slider(bus).custom_minimum_size.y >= 32.0, "kaydırıcı en az 32 px: %s" % bus)
	var idx := AudioServer.get_bus_index(&"Music")
	check(idx < 0 or absf(db_to_linear(AudioServer.get_bus_volume_db(idx)) - 0.35) < 0.02, "ses kanalına anında uygulandı")
	Settings.set_volume(&"SFX", 0.8)
	check(is_equal_approx(s.form().slider(&"SFX").value, 0.8), "Settings değişince kaydırıcı eşitlenir")
	for q in 3:
		s.form().quality_button(q).pressed.emit()
		check(int(Settings.quality) == q, "kalite düğmesi %d" % q)
	s.form().fps_button(30).pressed.emit()
	check(Settings.fps_limit == 30 and Engine.max_fps == 30, "FPS 30")
	s.form().fps_button(60).pressed.emit()
	check(Settings.fps_limit == 60 and Engine.max_fps == 60, "FPS 60")
	HintStore.mark_seen(&"move")
	s.form().hint_reset_button().pressed.emit()
	check(not HintStore.is_seen(&"move"), "ipuçları sıfırlanır")
	s.back_button().pressed.emit()
	check(not s.is_open(), "Geri ayarları kapatır")
	s.free()
	await get_tree().process_frame

# --- Duraklatma ve geri tuşu ---
func _test_pause_and_back() -> void:
	var ui := Node.new()
	ui.name = "UI"
	get_tree().current_scene.add_child(ui)
	var mgmt := _spawn(MGMT, ui) as ManagementMenu
	var pm := _spawn(PAUSE_MENU, ui) as PauseMenu
	await get_tree().process_frame
	check(App.pause_menu() == pm, "App duraklatma menüsünü bulur")

	check(not get_tree().paused, "başta duraklı değil")
	pm.open()
	check(pm.is_open() and get_tree().paused, "açılınca oyun duraklar")
	pm.resume_button().pressed.emit()
	check(not pm.is_open() and not get_tree().paused, "Devam oyunu sürdürür")
	# Başka pencere zaten duraklatmışsa kapanınca duraklatma bozulmaz
	get_tree().paused = true
	pm.open()
	pm.close()
	check(get_tree().paused, "başkasının duraklatması korunur")
	get_tree().paused = false
	# Ayarlar duraklatmadan açılır
	pm.open()
	pm.settings_button().pressed.emit()
	check(pm.settings_screen().is_open(), "duraklatmadan Ayarlar açılır")
	check(App.handle_back() == &"closed_settings" and pm.is_open(), "geri: yalnız ayarları kapatır")
	check(App.handle_back() == &"closed_pause" and not get_tree().paused, "geri: duraklatmayı kapatır")
	# Açık pencere yoksa geri duraklatma menüsünü açar
	check(App.handle_back() == &"opened_pause" and pm.is_open() and get_tree().paused, "geri: pencere yoksa duraklat")
	pm.close()
	# Yönetim menüsü açıkken geri onu kapatır (duraklatmayı değil)
	mgmt.open()
	check(mgmt.is_open() and get_tree().paused, "yönetim ekranı açık")
	check(App.handle_back() == &"closed_management" and not mgmt.is_open() and not get_tree().paused, "geri: açık pencereyi kapatır")
	check(not pm.is_open(), "pencere kapanınca duraklatma açılmadı")
	# Yönetim ekranı duraklatma menüsünün işlerini de yapar: ayarlar, kaydet ve ana menü.
	mgmt.open()
	mgmt.select_tab(ManagementMenu.TAB_SETTINGS)
	Settings.set_volume(&"SFX", 0.6)
	check(is_equal_approx(mgmt.settings_form().slider(&"SFX").value, 0.6), "ayarlar yönetim ekranında")
	SaveManager.delete_save()
	mgmt.main_menu_button().pressed.emit()
	check(SaveManager.has_save() and App.last_request == &"main_menu" and not mgmt.is_open() and not get_tree().paused, "yönetimden Kaydet ve Ana Menü")
	App.last_request = &""
	get_tree().paused = false
	SaveManager.delete_save()
	mgmt.free()
	# Oyun bitince duraklatma açılmaz
	pm.close()
	GameState.is_game_over = true
	pm.open()
	check(not pm.is_open(), "Game Over'da duraklatma menüsü açılmaz")
	check(App.handle_back() == &"none", "Game Over'da geri tuşu işlemsiz")
	GameState.is_game_over = false
	# Kaydet ve Ana Menü
	SaveManager.delete_save()
	pm.open()
	pm.main_menu_button().pressed.emit()
	check(SaveManager.has_save() and App.last_request == &"main_menu" and not get_tree().paused, "Kaydet ve Ana Menü: kayıt yazıldı, menüye dönüş istendi")
	check(SaveManager.require_main_scene, "menüye dönünce oyun dışı otomatik kayıt kapalı")
	App.last_request = &""
	get_tree().paused = false
	ui.free()
	await get_tree().process_frame

# --- Arka plana alma ---
func _test_background_save() -> void:
	var ui := Node.new()
	ui.name = "UI"
	get_tree().current_scene.add_child(ui)
	var pm := _spawn(PAUSE_MENU, ui) as PauseMenu
	await get_tree().process_frame
	SaveManager.delete_save()
	SaveManager.require_main_scene = false  # go_main_menu() önceki testte menüye dönüş bayrağını kurdu
	App.on_app_backgrounded()
	check(pm.is_open() and get_tree().paused, "arka plana alınca oyun duraklar, menü açılır")
	await get_tree().process_frame
	await get_tree().process_frame
	check(SaveManager.has_save(), "arka plana alınca otomatik kayıt istendi")
	# Geri gelince (odak dönünce) menü açık kalır
	App._notification(NOTIFICATION_APPLICATION_RESUMED)
	check(pm.is_open(), "geri gelince duraklatma menüsü açık kalır")
	pm.close()
	get_tree().paused = false
	ui.free()
	await get_tree().process_frame

# --- En-boy oranları ---
func _test_layouts_by_aspect() -> void:
	for vp_size: Vector2i in [Vector2i(640, 360), Vector2i(780, 360), Vector2i(640, 480), Vector2i(480, 360)]:
		var sv := SubViewport.new()
		sv.size = vp_size
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var mm := (load(MAIN_MENU) as PackedScene).instantiate() as MainMenu
		var pm := (load(PAUSE_MENU) as PackedScene).instantiate() as PauseMenu
		sv.add_child(mm)
		sv.add_child(pm)
		await get_tree().process_frame
		await get_tree().process_frame
		var full := Rect2(Vector2.ZERO, Vector2(vp_size))
		check(full.encloses(mm.panel_rect()), "ana menü %s içinde: %s" % [vp_size, mm.panel_rect()])
		check(full.encloses(pm.panel_rect()), "duraklatma %s içinde: %s" % [vp_size, pm.panel_rect()])
		mm.settings_screen().open()
		await get_tree().process_frame
		await get_tree().process_frame
		check(full.encloses(mm.settings_screen().panel_rect()), "ayarlar %s içinde: %s" % [vp_size, mm.settings_screen().panel_rect()])
		sv.free()
	await get_tree().process_frame

# --- İpuçları: sıra, süre, görüldü kaydı (tetikleri: test_yonlendirme.gd) ---
func _spawn_hints() -> HintOverlay:
	var h := (load(HINTS) as PackedScene).instantiate() as HintOverlay
	h.show_time = 2.0
	add_child(h)
	return h

func _test_hints() -> void:
	HintStore.reset()
	StoryState.reset()
	var h := _spawn_hints()
	await get_tree().process_frame
	h._process(5.0)
	check(not h.is_showing() and h.queued_hints().is_empty(), "liderin olmadığı yerde ipucu kendiliğinden çıkmaz")
	check(h.request_hint(&"weather") and h.request_hint(HintOverlay.MOVE), "ipuçları istenir")
	check(h.queued_hints() == ([&"move", &"weather"] as Array[StringName]), "kontrol ipucu olay ipucunun önüne geçer: %s" % str(h.queued_hints()))
	h._process(h.context_delay + 0.1)
	check(h.current_id() == &"move" and HintStore.is_seen(&"move"), "ilk ipucu gösterilir ve kaydedilir")
	# Telsiz altyazısı sürerken ipucu gizlenir, bitince okunacak kadar geri gelir.
	var rp := (load("res://scenes/story/recording_player.tscn") as PackedScene).instantiate() as RecordingPlayer
	add_child(rp)
	var rec := RecordingData.new()
	rec.lines.append({"speaker": "Telsiz", "text": "Deneme"})
	rp.play(rec)
	h._process(5.0)
	check(rp.is_playing() and not h.is_showing(), "altyazı varken ipucu gizli")
	rp.stop()
	h._process(0.1)
	check(h.is_showing(), "altyazı bitince ipucu geri gelir")
	rp.free()
	h._process(h.min_after_hold + 0.1)
	check(not h.is_showing(), "ipucu süresi dolunca kapanır")
	h._process(h.context_delay + 0.1)
	check(h.current_id() == &"weather", "sıradaki ipucu")
	h.free()
	# Aynı ipucu ikinci kez istenmez; yapılmış işin ipucu da görülmüş sayılır.
	var h2 := _spawn_hints()
	await get_tree().process_frame
	check(not h2.request_hint(&"move"), "görülmüş ipucu yeniden istenmez")
	h2.request_hint(HintOverlay.RUN)
	h2.mark_done(HintOverlay.RUN)
	check(h2.queued_hints().is_empty() and HintStore.is_seen(HintOverlay.RUN), "yapılan işin ipucu sıradan düşer")
	# Ayarlar'dan sıfırlanınca yeniden gösterilir
	HintStore.reset()
	check(h2.request_hint(&"move"), "sıfırlanınca ipuçları geri gelir")
	StoryState.reset()
	h2.free()
	await get_tree().process_frame
