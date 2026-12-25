extends Node
## Kayıt sistemi testi (F). Gerçek user://save dizinine dokunmaz: user://save_test kullanır.

const MAP := "res://scenes/world/test_map.tscn"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	var sm := SaveManager
	var old := [sm.save_dir, sm.require_main_scene, sm.reload_scene_on_load, sm.min_autosave_interval_sec]
	sm.save_dir = "user://save_test"
	sm.require_main_scene = false
	sm.reload_scene_on_load = false
	sm.min_autosave_interval_sec = 1000000.0
	sm.delete_save()
	_reset_autoloads()

	_test_game_version()
	await _test_roundtrip()
	await _test_corruption()
	await _test_autosave()
	await _test_menu_buttons()

	sm.delete_save()
	for f in ["save_log.txt"]:
		DirAccess.remove_absolute(sm.save_dir.path_join(f))
	DirAccess.remove_absolute(sm.save_dir)
	sm.save_dir = old[0]
	sm.require_main_scene = old[1]
	sm.reload_scene_on_load = old[2]
	sm.min_autosave_interval_sec = old[3]
	_reset_autoloads()
	return failures

func _reset_autoloads() -> void:
	GameState.reset()
	ResourceManager.reset()
	DayNightManager.reset()
	JobBoard.reset()

func _make_map() -> Node:
	var m: Node = load(MAP).instantiate()
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	return m

func _free_map(m: Node) -> void:
	m.free()
	await get_tree().process_frame

func _um(m: Node) -> UnitManager:
	return m.get_node("Systems/UnitManager") as UnitManager

## Kayda yazılan sürüm, Android paketinin sürümüyle aynıdır.
func _test_game_version() -> void:
	var cf := ConfigFile.new()
	check(cf.load("res://export_presets.cfg") == OK, "export_presets.cfg okunur")
	check(String(cf.get_value("preset.0.options", "version/name", "")) == SaveManager.GAME_VERSION, "paket sürümü ile GAME_VERSION aynı")

func _test_roundtrip() -> void:
	var sm := SaveManager
	var a := await _make_map()
	var um := _um(a)
	check(um.get_units().size() > 0, "başlangıç birlikleri doğdu")
	# Durumu değiştir
	ResourceManager.add(Const.RES_WOOD, 7)
	ResourceManager.add(Const.RES_METAL, 3)
	DayNightManager.day = 3
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 42.0
	GameState.stats.zombies_killed = 4
	(a.get_node("Regions/Baslangic/Pickups/WoodL1") as ResourcePickup).load_save_data({"remaining": 1})
	(a.get_node("BuildSites/WallLeft") as BuildSite).load_save_data({"state": BuildSite.State.BUILDING, "work_done": 2.0})
	(a.get_node("BuildSites/Tower") as BuildSite).load_save_data({"state": BuildSite.State.BUILT, "health": 33.0})
	# A2: işçi→asker için Kışla gerekir.
	(a.get_node("BuildSites/Barracks") as BuildSite).load_save_data({"state": BuildSite.State.BUILT})
	check(um.change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER), "rol değişimi")
	var some_unit: Unit = um.get_units()[0]
	some_unit.global_position.x = 123.0
	some_unit.health.set_health(20.0)
	# Sıradan işçiler artık kamp çadırında bekler: Başlangıç'ın batı kampından biri kurtarılır.
	var camp := a.get_node("Regions/Baslangic/Camps/KampBati") as SurvivorCamp
	check(camp.waiting_count() >= 1 and camp.waiting_count() <= camp.max_waiting, "kampta 1-2 kişi bekliyor (%d)" % camp.waiting_count())
	var surv := camp.waiting()[0]
	var surv_id := surv.get_survivor_id()
	var waiting_before := camp.waiting_count()
	check(um.rescue(surv) != null, "hayatta kalan kurtarıldı")
	check(camp.waiting_count() == waiting_before - 1, "kurtarılan kamptan ayrıldı")
	var player := a.get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	player.global_position.x = -310.0
	player.health.set_health(55.0)
	var counts_before: Dictionary = um.get_counts()
	var unit_total := um.get_units().size()
	var xs_before: Array = um.get_units().map(func(u: Unit) -> float: return snappedf(u.global_position.x, 0.01))
	xs_before.sort()
	var wood_before := ResourceManager.get_amount(Const.RES_WOOD)
	var metal_before := ResourceManager.get_amount(Const.RES_METAL)

	check(sm.save_game(), "save_game başarılı")
	check(sm.has_save(), "has_save")
	await _free_map(a)

	# Yeni oyun: her şey varsayılana dönsün, sonra yükle.
	_reset_autoloads()
	var b := await _make_map()
	var um2 := _um(b)
	check(DayNightManager.day == 1, "yeni oyun gün 1")
	var loaded: bool = await sm.load_game()
	check(loaded, "load_game başarılı")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood_before, "odun geri geldi")
	check(ResourceManager.get_amount(Const.RES_METAL) == metal_before, "metal geri geldi")
	check(DayNightManager.day == 3 and not DayNightManager.is_night(), "gün geri geldi")
	check(is_equal_approx(DayNightManager.phase_time, 42.0), "saat geri geldi")
	check(GameState.stats.zombies_killed == 4, "istatistik geri geldi")
	check((b.get_node("Regions/Baslangic/Pickups/WoodL1") as ResourcePickup).remaining == 1, "toplanmış kaynak noktası")
	var wall := b.get_node("BuildSites/WallLeft") as BuildSite
	check(wall.state == BuildSite.State.BUILDING, "inşaat durumu")
	check(wall.job != null and is_equal_approx(wall.job.work_done, 2.0), "inşaat ilerlemesi")
	var tower := b.get_node("BuildSites/Tower") as BuildSite
	check(tower.state == BuildSite.State.BUILT and is_instance_valid(tower.building), "bina yeniden kuruldu")
	check(is_instance_valid(tower.building) and is_equal_approx(tower.building.health.health, 33.0), "bina canı")
	check(um2.get_units().size() == unit_total, "birlik sayısı (%d / %d)" % [um2.get_units().size(), unit_total])
	check(um2.get_counts() == counts_before, "birlik rolleri")
	var xs_after: Array = um2.get_units().map(func(u: Unit) -> float: return snappedf(u.global_position.x, 0.01))
	xs_after.sort()
	check(xs_after == xs_before, "birlik konumları")
	check(um2.rescued_ids.has(surv_id), "kurtarılan kimliği")
	check((b.get_node("Regions/Baslangic/Camps/KampBati") as SurvivorCamp).waiting_count() == waiting_before - 1, "kampta bekleyen sayısı kayıttan geldi")
	check(not (b.get_node("Regions/Orman/Survivors/SurvivorL2") as Survivor).rescued, "diğer hayatta kalan kurtarılmamış")
	var p2 := b.get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	check(is_equal_approx(p2.global_position.x, -310.0), "oyuncu konumu")
	check(is_equal_approx(p2.health.health, 55.0), "oyuncu canı")

	# Sahnede olmayan kimlik atlanır, çökmez.
	sm.apply({"yok_boyle_bir_sey": {"a": 1}, "resources": "bozuk"})
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood_before, "geçersiz veri durumu bozmadı")
	await _free_map(b)
	_reset_autoloads()

func _write_raw(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _test_corruption() -> void:
	var sm := SaveManager
	sm.delete_save()
	ResourceManager.add(Const.RES_WOOD, 100)
	var w1 := ResourceManager.get_amount(Const.RES_WOOD)
	check(sm.save_game(), "ilk kayıt")
	ResourceManager.add(Const.RES_WOOD, 5)
	check(sm.save_game(), "ikinci kayıt")
	check(FileAccess.file_exists(sm.backup_path()), "önceki kayıt .bak olarak durur")
	check(not FileAccess.file_exists(sm.main_path() + ".tmp"), "geçici dosya kalmadı")
	check(int(sm.read_save().saveables.resources.get(String(Const.RES_WOOD), -1)) == w1 + 5, "ana dosya okunur")

	# Ana dosya çöp: yedeğe dön (ilk kayıt)
	_write_raw(sm.main_path(), "{ bozuk json")
	var d := sm.read_save()
	check(not d.is_empty() and int(d.saveables.resources.get(String(Const.RES_WOOD), -1)) == w1, "bozuk ana dosyada yedeğe dönüş")

	# Sağlama toplamı tutmuyor
	sm.save_game()
	sm.save_game()
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sm.main_path()))
	env["payload"] = String(env.payload).replace("%d" % (w1 + 5), "9999")
	_write_raw(sm.main_path(), JSON.stringify(env))
	check(sm._parse_file(sm.main_path()).is_empty(), "sağlama toplamı uyuşmazlığı reddedilir")
	check(not sm.read_save().is_empty(), "sağlama hatasında yedek kullanılır")

	# Eksik alan
	_write_raw(sm.main_path(), JSON.stringify({"version": 1, "payload": "{}"}))
	check(sm._parse_file(sm.main_path()).is_empty(), "eksik alan reddedilir")
	# Gelecek sürüm
	_write_raw(sm.main_path(), JSON.stringify({"version": 99, "checksum": "{}".sha256_text(), "payload": "{}"}))
	check(sm._parse_file(sm.main_path()).is_empty(), "bilinmeyen sürüm reddedilir")

	# İkisi de bozuk: çökmeden yeni oyun
	_write_raw(sm.main_path(), "çöp")
	_write_raw(sm.backup_path(), "çöp")
	check(sm.read_save().is_empty(), "ikisi de bozukken boş döner")
	var wood_now := ResourceManager.get_amount(Const.RES_WOOD)
	var ok: bool = await sm.load_game()
	check(not ok, "ikisi de bozukken load_game false")
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood_now, "başarısız yükleme durumu bozmaz")
	check(not sm.is_loading(), "yükleme bayrağı temizlendi")
	check(FileAccess.file_exists(sm.log_path()), "hata günlüğe yazıldı")
	sm.delete_save()
	check(not sm.has_save(), "delete_save")
	check(not await sm.load_game(), "kayıt yokken load_game false")

func _test_autosave() -> void:
	var sm := SaveManager
	sm.delete_save()
	_reset_autoloads()
	var results: Array = []
	var on_saved := func(ok: bool) -> void: results.append(ok)
	EventBus.save_completed.connect(on_saved)
	sm.min_autosave_interval_sec = 5.0
	sm._last_save_msec = -1000000
	# Gün 1 doğuşu kaydetmez
	EventBus.day_started.emit(1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not sm.has_save(), "gün 1'de otomatik kayıt yok")
	# Gün 2 doğuşu kaydeder
	EventBus.day_started.emit(2)
	await get_tree().process_frame
	await get_tree().process_frame
	check(sm.has_save(sm.SLOT_MORNING) and not sm.has_save(sm.SLOT_AUTO) and results == [true], "gün doğunca sabah kaydı")
	# Hemen ardından olay: aralık içinde, yazılmaz
	EventBus.building_completed.emit(null)
	await get_tree().process_frame
	await get_tree().process_frame
	check(results.size() == 1, "art arda otomatik kayıt engellenir")
	# Aralık geçince olay kaydeder
	sm._last_save_msec = Time.get_ticks_msec() - 6000
	EventBus.survivor_rescued.emit(null)
	await get_tree().process_frame
	await get_tree().process_frame
	check(results.size() == 2, "önemli olayda otomatik kayıt")
	# Arka plana alma aralığa bakmaz
	sm._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(results.size() == 3, "uygulama arka plana alınınca kayıt")
	sm._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(results.size() == 4, "odak kaybında kayıt")
	# Yükleme sırasında kayıt yok
	sm._loading = true
	sm._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	check(results.size() == 4, "yükleme sırasında kayıt yok")
	sm._loading = false
	# Game over kaydı siler ve sonrasında kaydetmez
	GameState.is_game_over = true
	sm._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(results.size() == 4, "game over sonrası kayıt yok")
	GameState.is_game_over = false
	EventBus.game_over.emit({})
	check(not sm.has_save(sm.SLOT_AUTO) and sm.has_save(sm.SLOT_MORNING), "game over gün içi kaydı siler, sabah kaydı durur")
	EventBus.save_completed.disconnect(on_saved)
	sm.min_autosave_interval_sec = 1000000.0

func _test_menu_buttons() -> void:
	var sm := SaveManager
	sm.delete_save()
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	menu.open()
	menu.load_button().pressed.emit()
	check(menu.save_label_text() == "Kayıt bulunamadı", "kayıt yokken yükle mesajı")
	menu.save_button().pressed.emit()
	check(menu.save_label_text() == "Kaydedildi" and sm.has_save(sm.SLOT_MANUAL) and not sm.has_save(sm.SLOT_AUTO), "kaydet mesajı, elle kayıt yuvası")
	# Yükle ikinci basışta yükler; sekme değişince baştan sorar.
	for i in 2:
		menu.load_button().pressed.emit()
		check(menu.is_open() and menu.save_label_text().begins_with("Kaydedilmeyen ilerleme silinir"), "yükle önce sorar: %s" % menu.save_label_text())
		menu.select_tab(ManagementMenu.TAB_SETTINGS)
	menu.close()
	menu.free()
	sm.delete_save()
