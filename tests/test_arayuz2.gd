extends Node
## K. Arayüz Genişlemesi testleri: HUD'da 6 kaynak + kapasite + mühimmat uyarısı, bölge adı, bildirim satırı;
## yönetim ekranında 4 rol, dönüşüm düğmeleri, yaralı/aç sayısı, kaynak kapasitesi, bina/üretim durumu,
## ön şart nedeni, bölge listesi, sekmeler ve null durumları.

const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")
const FARM := preload("res://data/buildings/farm.tres")
const AMMO := preload("res://data/buildings/ammo_workshop.tres")

var failures := 0

## UnitManager sözleşmesini taklit eder (get_units dahil).
class FakeUM extends Node:
	var counts := {Const.ROLE_WORKER: 3, Const.ROLE_SOLDIER: 1, Const.ROLE_DOCTOR: 0, Const.ROLE_ENGINEER: 0}
	var units: Array = []
	var allow := {Const.ROLE_WORKER: true, Const.ROLE_SOLDIER: true}
	var calls: Array = []
	func get_counts() -> Dictionary:
		return counts.duplicate()
	func get_units(_role: StringName = &"") -> Array:
		return units
	func can_change_role(from_role: StringName, to_role: StringName) -> bool:
		return (UnitManager.ROLE_CHANGES.get(from_role, []) as Array).has(to_role) and allow.get(from_role, false)
	func change_role(from_role: StringName, to_role: StringName) -> bool:
		calls.append([from_role, to_role])
		return true

class FakeUnit extends Node:
	var injured := false
	var hungry := false
	var role: StringName = Const.ROLE_WORKER

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	# Önceki testlerin queue_free ettiği düğümler gitsin.
	await get_tree().process_frame
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	JobBoard.reset()
	get_tree().paused = false
	_test_hud_resources()
	_test_hud_region_and_notices()
	_test_menu_tabs_and_units()
	_test_menu_resources()
	await _test_menu_buildings()
	_test_menu_regions()
	_test_menu_nulls()
	_test_layout()
	get_tree().paused = false
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	JobBoard.reset()
	return failures

func _region(id: StringName, name_text: String, x: float, open: bool) -> Region:
	var r := Region.new()
	r.id = id
	r.display_name = name_text
	r.position = Vector2(x, 0)
	r.unlocked_by_default = open
	add_child(r)
	return r

# --- HUD: kaynaklar ---
func _test_hud_resources() -> void:
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	for type in Const.ALL_RESOURCES:
		check(hud.resource_text(type).begins_with(UiStyle.resource_name(type) + " "), "HUD 6 kaynaktan biri görünür: %s" % type)
	check(hud.resource_text(Const.RES_FOOD) == "Yiyecek %d" % ResourceManager.get_amount(Const.RES_FOOD), "kapasitesiz kaynakta '/' yok")
	check(hud.resource_text(Const.RES_FUEL) == "Yakıt 0", "yakıt başlangıçta 0")
	# Kapasite
	ResourceManager.set_capacity(Const.RES_WOOD, 50)
	check(hud.resource_text(Const.RES_WOOD) == "Odun %d/50" % ResourceManager.get_amount(Const.RES_WOOD), "kapasite yayını HUD'u günceller: '%s'" % hud.resource_text(Const.RES_WOOD))
	check(hud.resource_color_now(Const.RES_WOOD) == UiStyle.PAPER, "dolu değilken normal renk")
	ResourceManager.add(Const.RES_WOOD, 500)
	check(hud.resource_text(Const.RES_WOOD) == "Odun 50/50", "kapasiteye kadar dolar")
	check(hud.resource_color_now(Const.RES_WOOD) == UiStyle.LAMP, "dolu kaynak farklı renkte")
	ResourceManager.set_capacity(Const.RES_WOOD, -1)
	check(hud.resource_text(Const.RES_WOOD) == "Odun 50", "kapasite kalkınca '/' kalkar")
	check(hud.resource_color_now(Const.RES_WOOD) == UiStyle.PAPER, "kapasite kalkınca renk normale döner")
	# Mühimmat uyarısı
	check(ResourceManager.get_amount(Const.RES_AMMO) >= hud.ammo_low_threshold, "başlangıç mühimmatı eşiğin üstünde")
	check(hud.resource_color_now(Const.RES_AMMO) == UiStyle.PAPER, "mühimmat yeterliyken normal renk")
	ResourceManager.spend({Const.RES_AMMO: ResourceManager.get_amount(Const.RES_AMMO) - 3})
	check(hud.resource_text(Const.RES_AMMO) == "Mühimmat 3" and hud.resource_color_now(Const.RES_AMMO) == UiStyle.BAD, "mühimmat düşükken uyarı rengi")
	check(hud.notice_count() == 0 or not hud.notice_text(hud.notice_count() - 1).begins_with("Askerlerin"), "asker yokken stok bildirimi yok")
	ResourceManager.add(Const.RES_AMMO, 20)
	check(hud.resource_color_now(Const.RES_AMMO) == UiStyle.PAPER, "mühimmat artınca uyarı kalkar")
	ResourceManager.reset()
	# Kaynak listesi yapılandırılabilir
	var hud2: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	hud2.shown_resources = [Const.RES_WOOD]
	add_child(hud2)
	check(hud2.resource_text(Const.RES_AMMO) == "", "listede olmayan kaynak gösterilmez")
	hud.queue_free()
	hud2.queue_free()

# --- HUD: bölge ve bildirimler ---
func _test_hud_region_and_notices() -> void:
	var r1 := _region(&"baslangic", "Başlangıç", 0.0, true)
	var r2 := _region(&"orman", "Orman", -2000.0, false)
	RegionManager.current_region = r1
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	# Bölge adı HUD'da değil, yönetim ekranında yazar.
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.refresh()
	check(menu.time_line().ends_with("Bölge: Başlangıç"), "yönetim ekranında bulunulan bölge: '%s'" % menu.time_line())
	RegionManager.current_region = r2
	menu.refresh()
	check(menu.time_line().ends_with("Bölge: Orman"), "bölge değişince yönetim ekranı: '%s'" % menu.time_line())
	EventBus.region_entered.emit(r2)
	# Bildirimler
	check(hud.notice_count() == 0, "başta bildirim yok")
	EventBus.region_unlocked.emit(r2)
	check(hud.notice_count() == 1 and hud.notice_text(0) == "Bölge açıldı: Orman", "bölge açılınca bildirim: '%s'" % (hud.notice_text(0) if hud.notice_count() > 0 else ""))
	EventBus.food_distributed.emit(4, 0)
	check(hud.notice_count() == 1, "herkes doyunca bildirim yok")
	EventBus.food_distributed.emit(2, 3)
	check(hud.notice_count() == 2 and hud.notice_text(1) == "Yiyecek yetmedi: 3 kişi aç kaldı", "aç kalanlar bildirimi")
	EventBus.cache_opened.emit(null, {Const.RES_WOOD: 5, Const.RES_AMMO: 12})
	check(hud.notice_count() == 2, "açılan depo bildirim çıkarmaz")
	EventBus.interaction_denied.emit(null, "2 metal eksik")
	EventBus.interaction_denied.emit(null, "3 metal eksik")
	check(hud.notice_count() == hud.max_notices, "en çok max_notices satır tutulur")
	check(hud.notice_text(hud.notice_count() - 1) == "3 metal eksik", "en yeni bildirim en altta: '%s'" % hud.notice_text(hud.notice_count() - 1))
	# Kendiliğinden kaybolma
	hud.tick_notices(hud.notice_duration * 0.5)
	check(hud.notice_count() == 3, "süre dolmadan kalır")
	hud.tick_notices(hud.notice_duration)
	check(hud.notice_count() == 0, "süre dolunca kaybolur")
	# Engel, yaralı, ölü
	var obs := Node.new()
	obs.set_meta("x", 1)
	EventBus.obstacle_cleared.emit(obs)
	check(hud.notice_count() == 0, "engel temizlenince bildirim yok (açılan bölge ayrıca bildirilir)")
	var u := FakeUnit.new()
	u.role = Const.ROLE_SOLDIER
	EventBus.unit_injured.emit(u)
	EventBus.unit_died.emit(u)
	check(hud.notice_text(0) == "Asker yaralandı" and hud.notice_text(1) == "Asker öldü", "birlik yaralandı/öldü bildirimi")
	# Aynı metin yenilenir, çoğalmaz
	hud.tick_notices(3.0)
	EventBus.unit_injured.emit(u)
	check(hud.notice_count() == 2, "aynı bildirim çoğalmaz")
	hud.tick_notices(2.0)
	check(hud.notice_count() == 1 and hud.notice_text(0) == "Asker yaralandı", "yenilenen bildirim daha geç kaybolur")
	# Kaynak tüm başlangıç yerleşim bölgeleri yokken
	RegionManager.current_region = null
	var hud2: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud2)
	menu.refresh()
	check(hud2.is_node_ready() and menu.time_line() == "Gün 1 · 06:00 · Gündüz", "bölge yoksa yalnız gün ve saat, hata yok: '%s'" % menu.time_line())
	menu.free()
	hud2.queue_free()
	hud.queue_free()
	u.free()
	obs.free()
	r1.free()
	r2.free()
	RegionManager.reset()

# --- Yönetim ekranı: sekmeler, roller, dönüşüm ---
func _test_menu_tabs_and_units() -> void:
	get_tree().paused = false
	var um := FakeUM.new()
	um.add_to_group(Const.GROUP_UNIT_MANAGER)
	var a := FakeUnit.new()
	a.injured = true
	var b := FakeUnit.new()
	b.hungry = true
	var c := FakeUnit.new()
	c.injured = true
	c.hungry = true
	um.units = [a, b, c]
	add_child(um)
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	for id in [ManagementMenu.TAB_UNITS, ManagementMenu.TAB_RESOURCES, ManagementMenu.TAB_BUILDINGS]:
		check(menu.tab_button(id).visible and menu.tab_button(id).custom_minimum_size.y >= 32.0, "sekme düğmesi dokunmatik boyutta: %s" % id)
	check(menu.current_tab() == ManagementMenu.TAB_UNITS, "ilk sekme Birlikler")
	check(menu.role_line_count() == 4, "4 rol satırı (sayısı 0 olanlar dahil)")
	check(menu.status_text() == "Yaralı: 2    Aç: 2", "yaralı ve aç sayıları: '%s'" % menu.status_text())
	check(menu.swap_button_count() == 3, "ROLE_CHANGES kadar dönüşüm düğmesi")
	check(not menu.swap_button(0).disabled and not menu.swap_button(1).disabled, "dönüşüm düğmeleri aktif")
	check(menu.swap_button(0).text == "İşçi → Asker" and menu.swap_button(1).text == "İşçi → Mühendis" and menu.swap_button(2).text == "Asker → İşçi", "düğme metinleri: '%s'" % menu.swap_button(0).text)
	menu.swap_button(0).pressed.emit()
	check(um.calls.size() == 1 and um.calls[0] == [Const.ROLE_WORKER, Const.ROLE_SOLDIER], "işçi → asker çağrılır")
	um.allow[Const.ROLE_SOLDIER] = false
	menu.refresh()
	check(not menu.swap_button(0).disabled and menu.swap_button(2).disabled, "can_change_role false olan yön pasif")
	menu.swap_button(2).pressed.emit()
	check(um.calls.size() == 1, "pasif düğme dönüştürmez")
	# Sinyalle yenileme: yaralı iyileşince sayı düşer
	a.injured = false
	EventBus.unit_healed.emit(a)
	check(menu.status_text() == "Yaralı: 1    Aç: 2", "unit_healed sayıyı yeniler")
	# Sekme geçişi
	menu.tab_button(ManagementMenu.TAB_RESOURCES).pressed.emit()
	check(menu.current_tab() == ManagementMenu.TAB_RESOURCES and menu.page_visible(ManagementMenu.TAB_RESOURCES) and not menu.page_visible(ManagementMenu.TAB_UNITS), "sekme değişince sayfa değişir")
	check(menu.tab_button(ManagementMenu.TAB_RESOURCES).button_pressed and not menu.tab_button(ManagementMenu.TAB_UNITS).button_pressed, "yalnız seçili sekme basılı görünür")
	# get_units olmayan yönetici: yaralı/aç satırı gizlenir, hata yok
	um.counts = {Const.ROLE_WORKER: 1}
	menu.close()
	menu.queue_free()
	um.free()
	a.free()
	b.free()
	c.free()

# --- Yönetim ekranı: kaynaklar ---
func _test_menu_resources() -> void:
	ResourceManager.reset()
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	for type in Const.ALL_RESOURCES:
		check(menu.resource_line(type).begins_with(UiStyle.resource_name(type) + ": "), "yönetimde 6 kaynak: %s" % type)
	check(menu.resource_line(Const.RES_WOOD).ends_with("/ sınırsız"), "kapasitesiz: sınırsız: '%s'" % menu.resource_line(Const.RES_WOOD))
	ResourceManager.set_capacity(Const.RES_WOOD, 40)
	check(menu.resource_line(Const.RES_WOOD) == "Odun: %d / 40" % ResourceManager.get_amount(Const.RES_WOOD), "miktar / kapasite: '%s'" % menu.resource_line(Const.RES_WOOD))
	menu.close()
	menu.queue_free()
	ResourceManager.reset()

# --- Yönetim ekranı: binalar ---
func _site(data: BuildingData, x: float) -> BuildSite:
	var s: BuildSite = SITE_SCENE.instantiate()
	s.building_data = data
	s.position = Vector2(x, 0)
	add_child(s)
	return s

func _test_menu_buildings() -> void:
	JobBoard.reset()
	ResourceManager.reset()
	ResourceManager.add(Const.RES_WOOD, 100)
	ResourceManager.add(Const.RES_METAL, 100)
	# Ön şart: Mühendislik Atölyesi yokken Mühimmat Atölyesi
	var ammo_site := _site(AMMO, 300.0)
	var row := ManagementMenu.site_row_text(ammo_site)
	check(String(row[0]) == "Mühimmat Atölyesi (sağ): Mühendislik Atölyesi gerekli", "ön şart nedeni: '%s'" % row[0])
	# Ön şart tamam ama mühendis yok
	var eng_site := _site(load("res://data/buildings/engineering_workshop.tres"), -300.0)
	eng_site.interact(null)
	if eng_site.job:
		eng_site.job.add_work(eng_site.job.work_required)
	check(eng_site.state == BuildSite.State.BUILT, "mühendislik atölyesi kuruldu")
	var um := FakeUM.new()
	um.add_to_group(Const.GROUP_UNIT_MANAGER)
	add_child(um)
	var hosp_site := _site(load("res://data/buildings/hospital.tres"), 350.0)
	row = ManagementMenu.site_row_text(hosp_site)
	check(String(row[0]) == "Hastane (sağ): Mühendis gerekli", "mühendis eksikliği nedeni: '%s'" % row[0])
	um.counts[Const.ROLE_ENGINEER] = 1
	row = ManagementMenu.site_row_text(ammo_site)
	check(String(row[0]).ends_with("boş"), "engel yoksa 'boş': '%s'" % row[0])
	um.free()
	# Üretim durumu
	var farm_site := _site(FARM, -150.0)
	farm_site.interact(null)
	farm_site.job.add_work(farm_site.job.work_required)
	var farm := farm_site.building as ProductionBuilding
	check(farm != null, "çiftlik kuruldu")
	var st := ManagementMenu.production_status_text(farm)
	check(String(st[0]) == "işçi bekliyor, işçi 0/%d, parti %%0" % FARM.worker_slots, "işçisiz üretim: '%s'" % st[0])
	var worker := Node2D.new()
	add_child(worker)
	var j := JobBoard.claim_nearest(worker, Vector2(-150, 0), [Job.Type.PRODUCE])
	check(j != null, "üretim işi alındı")
	j.add_work(FARM.work_per_batch * 0.4)
	st = ManagementMenu.production_status_text(farm)
	check(String(st[0]) == "çalışıyor, işçi 1/%d, parti %%40" % FARM.worker_slots, "çalışan üretim: '%s'" % st[0])
	check(st[1] == UiStyle.GOOD, "çalışan üretim yeşil")
	row = ManagementMenu.site_row_text(farm_site)
	check(String(row[0]).begins_with("Gıda Üretim Alanı (sol): tamam, çalışıyor"), "bina satırı üretim durumunu içerir: '%s'" % row[0])
	ResourceManager.add(Const.RES_FOOD, 9999)
	ResourceManager.set_capacity(Const.RES_FOOD, 12)
	ResourceManager.add(Const.RES_FOOD, 9999)
	st = ManagementMenu.production_status_text(farm)
	check(String(st[0]).begins_with("depo dolu"), "depo dolu durumu: '%s'" % st[0])
	ResourceManager.set_capacity(Const.RES_FOOD, -1)
	# Menüde listeleme
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	check(menu.site_row_count() == 4, "dört inşa noktası listelenir (%d)" % menu.site_row_count())
	check(menu.site_row_label(0).begins_with("Mühendislik Atölyesi (sol): tamam"), "soldan sağa sıra")
	menu.close()
	menu.queue_free()
	worker.free()
	for s in [farm_site, eng_site, ammo_site]:
		if is_instance_valid(s.building):
			s.building.queue_free()
		s.queue_free()
	await get_tree().process_frame
	JobBoard.reset()
	ResourceManager.reset()

# --- Yönetim ekranı: bölgeler ---
func _test_menu_regions() -> void:
	var r1 := _region(&"baslangic", "Başlangıç", 0.0, true)
	var r2 := _region(&"orman", "Orman", 2000.0, false)
	RegionManager.current_region = r1
	check(String(ManagementMenu.region_row_text(r1)[0]) == "Başlangıç: açık (buradasın)", "açık bölge: '%s'" % ManagementMenu.region_row_text(r1)[0])
	var locked := ManagementMenu.region_row_text(r2)
	check(String(locked[0]) == "Orman: kilitli — Yoldaki enkazı temizle", "kilitli bölge ve ipucu: '%s'" % locked[0])
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.open()
	check(menu.region_row_count() == 2, "bölge satırları")
	check(menu.tab_button(ManagementMenu.TAB_REGIONS).visible, "bölge varken sekme görünür")
	RegionManager.unlock(&"orman")
	check(menu.region_row_label(1) == "Orman: açık", "bölge açılınca satır güncellenir: '%s'" % menu.region_row_label(1))
	menu.close()
	menu.queue_free()
	r1.free()
	r2.free()
	RegionManager.reset()

# --- Eksik sistemler ---
func _test_menu_nulls() -> void:
	check(get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) == null, "UnitManager yok")
	check(RegionManager.regions().is_empty(), "bölge yok")
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	add_child(menu)
	menu.select_tab(ManagementMenu.TAB_UNITS)
	menu.open()
	check(not menu.pop_section_visible() and not menu.tab_button(ManagementMenu.TAB_UNITS).visible, "UnitManager yokken Birlikler sekmesi gizli")
	check(not menu.tab_button(ManagementMenu.TAB_REGIONS).visible, "bölge yokken Bölgeler sekmesi gizli")
	check(menu.current_tab() != ManagementMenu.TAB_UNITS and menu.tab_button(menu.current_tab()).visible, "görünür bir sekmeye geçilir")
	check(menu.site_row_count() == 1, "inşa noktası yokken tek bilgi satırı")
	menu.close()
	menu.queue_free()

# --- Yerleşim ---
func _test_layout() -> void:
	var host := Control.new()
	add_child(host)
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	var touch: TouchControls = load("res://scenes/ui/touch_controls/touch_controls.tscn").instantiate()
	host.add_child(hud)
	host.add_child(touch)
	for i in 4:
		hud.notify("Bildirim %d" % i)
	hud.layout()
	touch.layout()
	hud._process(0.0)
	var vp := get_viewport().get_visible_rect().size
	var panel := hud.panel_rect()
	var notices := hud.notice_rect()
	var joy := Rect2(touch.joystick.position, touch.joystick.size)
	var act := Rect2(touch.interact_button.position, touch.interact_button.size)
	var menu_btn := Rect2(touch.menu_button.position, touch.menu_button.size)
	for rect in [panel, notices]:
		check(not rect.intersects(joy) and not rect.intersects(act) and not rect.intersects(menu_btn), "HUD ve bildirimler kontrollerle çakışmıyor")
		check(rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.end.x <= vp.x and rect.end.y <= vp.y, "HUD ekran içinde")
	check(panel.end.x < vp.x - 80.0, "HUD sağ üst köşeyi boş bırakır (panel %s)" % panel)
	check(not panel.intersects(notices), "bildirimler panelin altında")
	# Yönetim ekranı 640x360'a sığar.
	var menu: ManagementMenu = load("res://scenes/ui/management_menu.tscn").instantiate()
	host.add_child(menu)
	menu.layout()
	var mp := menu.panel_rect()
	check(mp.position.x >= 0.0 and mp.position.y >= 0.0 and mp.end.x <= vp.x and mp.end.y <= vp.y, "yönetim paneli ekran içinde")
	host.queue_free()
