extends Node
## KARARLAR 110: araştırma balonu (gerçek dokunuşlarla: basılı tutunca öder, dokununca seçer, "Tümü" menüyü açar,
## oyun durmaz), büyük duvar onarımının duvarın üstünde bedelle onayı (köylü kendiliğinden başlamaz, küçük hasarı
## onarır, gece sunulmaz, kayda girer) ve dört sekmeli yönetim ekranında sekmesi kalkan bilgilerin yeri.

const MAP := "res://scenes/world/test_map.tscn"
## Boş ekran noktası (kontrollerin, HUD'un ve balonun dışında).
const FREE := Vector2(320, 220)

var failures := 0
var map: Node
var player: Player
var touch: TouchControls
var ctx: ContextButton
var balloon: ResearchBalloon
var rm: ResearchManager
var repair: RepairManager
var menu: ManagementMenu

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (menü/saha): ", msg)

func _physics(n := 3) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame

func _sec(sec: float) -> void:
	await get_tree().create_timer(sec, true, true).timeout
	await get_tree().process_frame

func _touch(pressed: bool, p := FREE) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = get_tree().root.get_final_transform() * p
	ev.pressed = pressed
	Input.parse_input_event(ev)

func _hold(sec: float, p := FREE) -> void:
	_touch(true, p)
	await _sec(sec)
	_touch(false, p)
	await _physics()

func _stock(n: int) -> void:
	for type in Const.ALL_RESOURCES:
		ResourceManager.spend({type: ResourceManager.get_amount(type)})
		ResourceManager.add(type, n)

func _site(nm: String) -> BuildSite:
	return map.get_node("BuildSites/" + nm) as BuildSite

func _stand_at(node: Node2D) -> void:
	player.global_position.x = node.global_position.x
	player.camera.reset_smoothing()
	await _physics(4)
	var box := map.get_node("UI/DialogueBox") as DialogueBox
	for i in 100:
		if not box.is_showing():
			break
		box.advance()
		await get_tree().process_frame
	await _physics()

func run() -> int:
	JobBoard.reset()
	for m: Node in [ResourceManager, GameState, StoryState, Settlement, RegionManager, Equipment, DayNightManager]:
		m.call("reset")
	map = load(MAP).instantiate()
	add_child(map)
	await _physics(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	touch = map.get_node("UI/TouchControls") as TouchControls
	ctx = touch.interact_button
	balloon = ctx.balloon
	menu = map.get_node("UI/ManagementMenu") as ManagementMenu
	rm = ResearchManager.find(get_tree())
	repair = RepairManager.find(get_tree())
	await _sec(0.6)
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		(u as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for nm in ["Headquarters", "WallNearRight", "WallNearLeft"]:
		_site(nm).set_revealed(true)
		_site(nm)._spawn_building(-1.0)
	map.refresh_reveals()
	await _physics()
	await _test_balloon()
	await _test_repair()
	await _test_repair_save()
	_test_night_prep()
	await _test_menu()
	get_tree().paused = false
	map.queue_free()
	await _physics()
	JobBoard.reset()
	for m: Node in [ResourceManager, GameState, StoryState, Settlement, RegionManager, Equipment, DayNightManager]:
		m.call("reset")
	TechManager.clear()
	return failures

# --- Araştırma balonu ---
func _test_balloon() -> void:
	StoryState.set_flag(&"bolum3_tamam")
	var desk := _site("ResearchDesk")
	desk.set_revealed(true)
	check(rm.choices().is_empty() and rm.desk_choice() == null, "masa yokken öneri yok")
	desk._spawn_building(-1.0)
	_stock(60)
	await _stand_at(desk)
	check(player.current_target == desk, "masa seçilir (%s)" % str(player.current_target))
	check(balloon.visible and not ctx.slots.visible, "yuvaların yerine balon")
	check(not get_tree().paused, "balon oyunu durdurmaz")
	var ids := balloon.shown_ids()
	check(ids.size() == 3 and ids[0] == rm.tree.guide_order[0] and ids[1] == rm.tree.guide_order[1], "üç öneri, yönlendirme sırasıyla: %s" % str(ids))
	check(DayNightManager.day < rm.tree.guide_from_day and rm.suggested() == null, "görev satırı istemeden de sunulur")
	check(desk.pay_cost(null) == Interactable.typed_cost(rm.get_research(ids[0]).cost), "seçili kart ilk öneri")
	# Yer ve boyut
	var area := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var rects: Array[Rect2] = [balloon.all_rect()]
	for i in ids.size():
		rects.append(balloon.card_rect(i))
	for r in rects:
		check(area.encloses(r) and r.size.x >= 40.0 and r.size.y >= 32.0, "balon parçası ekranda ve dokunulur boyda: %s" % str(r))
		for c: Control in [touch.joystick, touch.menu_button, touch.order_button, touch.gauges]:
			check(not c.is_visible_in_tree() or not r.intersects(c.get_global_rect()), "balon %s üstüne binmez" % c.name)
	# Kısa dokunuş seçer, ödemez.
	var food := ResourceManager.get_amount(Const.RES_FOOD)
	_touch(true, rects[2].get_center())
	await _physics(2)
	_touch(false, rects[2].get_center())
	await _sec(0.5)
	check(rm.active() == &"" and desk.desk_research().id == ids[1], "dokunuş ikinci kartı seçer")
	check(ResourceManager.get_amount(Const.RES_FOOD) == food, "seçmek bedel almaz")
	# Seçim balon açıkken kaymaz, lider ayrılınca ilk öneriye döner.
	ResourceManager.spend({Const.RES_FOOD: food})
	await _physics()
	check(desk.desk_research().id == ids[1] and desk.get_prompt().contains("eksik"), "kaynak azalınca seçim kaymaz: %s" % desk.get_prompt())
	player.global_position.x += 400.0
	await _physics(6)
	check(not balloon.visible and desk.desk_research().id == ids[0], "ayrılınca seçim sıfırlanır")
	ResourceManager.add(Const.RES_FOOD, 60)
	# "Tümü" menüyü Araştırma sekmesinde açar.
	await _stand_at(desk)
	_touch(true, balloon.all_rect().get_center())
	await _physics(2)
	check(not menu.is_open(), "parmak kalkmadan açılmaz")
	_touch(false, balloon.all_rect().get_center())
	await _sec(0.1)
	check(menu.is_open() and menu.current_tab() == ManagementMenu.TAB_RESEARCH, "Tümü: menü Araştırma sekmesinde")
	check(menu.research_page().row_ids().size() == rm.all_research().size(), "menüde bütün araştırmalar")
	menu.close()
	await _physics()
	check(rm.active() == &"", "Tümü bir şey ödemez")
	# Üçüncü kartı tek dokunuşla (basılı tutarak) öder; masanın dışına değil karta basılır.
	var pay := rm.get_research(balloon.shown_ids()[2])
	var before: Dictionary = {}
	for type in pay.cost:
		before[type] = ResourceManager.get_amount(StringName(type))
	await _hold(player.payment.duration(99) + 0.4, balloon.card_rect(2).get_center())
	check(rm.active() == pay.id, "karta basılı tutunca o araştırma başlar (%s)" % rm.active())
	for type in pay.cost:
		check(ResourceManager.get_amount(StringName(type)) == before[type] - int(pay.cost[type]), "bedel bir kez ödendi: %s" % type)
	check(not balloon.visible and desk.pay_cost(null).is_empty(), "araştırma sürerken balon yok")
	rm.cancel()
	# Kart dışında basılı tutmak seçiliyi öder.
	await _stand_at(desk)
	await _hold(player.payment.duration(99) + 0.4)
	check(rm.active() == ids[0], "boş yere basılı tutmak ilk öneriyi öder (%s)" % rm.active())
	rm.current_job().add_work(INF)
	check(rm.is_done(ids[0]) and rm.choices().size() == 3 and not rm.choices().any(func(r: ResearchData) -> bool: return r.id == ids[0]), "biten araştırma önerilerden düşer")
	# Kaynak yokken kartlar kalır, ödeme reddedilir.
	_stock(0)
	await _physics()
	check(balloon.visible and not desk.pay_cost(null).is_empty(), "kaynak yokken de bedel görünür")
	await _hold(0.4, balloon.card_rect(0).get_center())
	check(rm.active() == &"", "kaynaksız başlamaz")
	# Her araştırmanın adı ve kısa etkisi iki dilde de karta sığar.
	var font := balloon.get_theme_default_font()
	for lang in ["tr", "en"]:
		TranslationServer.set_locale(lang)
		for r in rm.all_research():
			for text in [r.title, r.short_effect]:
				var width := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE).x
				check(text != "" and width <= ResearchBalloon.CARD.x - ResearchBalloon.PAD * 2, "karta sığar: %s '%s' (%d)" % [r.id, tr(text), width])
	TranslationServer.set_locale("tr")

# --- Büyük duvar onarımı ---
func _wound(w: Wall, ratio: float) -> void:
	w.health.set_health(w.health.max_health * ratio)

func _test_repair() -> void:
	var site := _site("WallNearRight")
	var w := site.building as Wall
	_stock(0)
	ResourceManager.add(Const.RES_WOOD, 30)
	DayNightManager.day = repair.free_days
	_wound(w, 0.3)
	repair.scan()
	check(repair.job_for(w) != null and site.repair_wall() == null, "bedelsiz günlerde büyük onarım da kendiliğinden")
	DayNightManager.day = repair.free_days + 1
	repair.scan()
	check(repair.job_for(w) == null and site.repair_wall() == w, "sonra köylü başlamaz, duvar onay bekler")
	var cost := repair.big_repair_cost(w)
	check(cost == {Const.RES_WOOD: repair.wood_cap(w)} and site.pay_cost(null) == cost, "bedel eski onarımın tavanı: %s" % str(cost))
	await _stand_at(site)
	check(player.current_target == site and ctx.slots.visible and ctx.get_prompt_text() == "Duvarı onar (canı %30)", "duvarın üstünde bedel: %s" % ctx.get_prompt_text())
	var mark := site.get_node("SiteVisual") as BuildSiteVisual
	mark.refresh_badge()
	check(mark.badge() == &"", "yanındayken simge yerine bedel")
	player.global_position.x -= 300.0
	await _physics(6)
	mark.refresh_badge()
	check(mark.badge() == BuildSiteVisual.REPAIR, "uzaktan çekiç simgesi: onay bekliyor")
	await _stand_at(site)
	# Küçük hasar onaysız.
	var other := _site("WallNearLeft").building as Wall
	_wound(other, 0.6)
	repair.scan()
	check(repair.job_for(other) != null and _site("WallNearLeft").repair_wall() == null, "yarıdan az hasar kendiliğinden onarılır")
	_wound(other, 1.0)
	repair.scan()
	# Odun yetmiyorsa: kazık ödenebiliyorsa o sunulur; gece hiçbiri.
	ResourceManager.spend({Const.RES_WOOD: 30})
	check(site.repair_wall() == w and site.get_prompt().contains("eksik"), "odun yok: eksik yazılır: %s" % site.get_prompt())
	ResourceManager.add(Const.RES_FOOD, 5)
	DayNightManager.phase_time = 20.0
	check(site.repair_wall() == null and site.stake_wall() == w, "odun yokken yiyecekle kazık çakılabilir")
	check(site.get_title().begins_with("Onarım için") and site.get_title().contains("odun eksik. Kazık çak (1/"), "eksik odun kazık isteminde de yazar: %s" % site.get_title())
	# Duvarın dibindeki sandık, ödenebilen işin istemini örtmez; iş bitince seçilir.
	var cache := (load("res://scenes/world/caches/supply_cache.tscn") as PackedScene).instantiate() as SupplyCache
	map.add_child(cache)
	cache.global_position = site.global_position + Vector2(4, 0)
	player.global_position.x = site.global_position.x + 6.0
	check(player.pick_target([cache, site]) == site, "önce duvarın işi")
	ResourceManager.spend({Const.RES_FOOD: ResourceManager.get_amount(Const.RES_FOOD)})
	check(player.pick_target([cache, site]) == cache, "ödenecek iş yokken sandık alınabilir")
	ResourceManager.add(Const.RES_FOOD, 5)
	cache.free()
	ResourceManager.add(Const.RES_WOOD, 30)
	check(site.repair_wall() == w, "odun gelince onarım öne geçer")
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(site.repair_wall() == null, "gece sunulmaz")
	DayNightManager.phase = DayNightManager.Phase.DAY
	# Basılı tutarak öde.
	await _physics()
	await _hold(player.payment.duration(99) + 0.4)
	check(w.repair_paid and ResourceManager.get_amount(Const.RES_WOOD) == 30 - int(cost[Const.RES_WOOD]), "bedel bir kez ödendi")
	var j := repair.job_for(w)
	mark.refresh_badge()
	check(j != null and site.repair_wall() == null and mark.badge() == &"", "onarım işi açıldı")
	check(site.stake_wall() == null or site.get_title().begins_with("Onarılıyor (canı %30). Kazık çak"), "süren onarım yazar: %s" % site.get_title())
	# Gece yeni hasar: ödenmiş onarım yeniden bedel istemez, sabah sürer.
	_wound(w, 0.1)
	repair.scan()
	check(site.repair_wall() == null, "ödenmiş onarım yeniden onay istemez")
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	for i in 5:
		if repair.job_for(w) != null:
			repair.job_for(w).add_work(INF)
		await _physics(1)
		repair.scan()
	check(is_equal_approx(w.health.health, w.health.max_health) and not w.repair_paid, "tam cana döner, onay sıfırlanır (%s)" % w.health.health)
	check(ResourceManager.get_amount(Const.RES_WOOD) == wood, "ödenen onarım başka odun istemez")
	_wound(w, 0.4)
	check(site.repair_wall() == w, "sonraki büyük hasar yeniden onay ister")

func _test_repair_save() -> void:
	var site := _site("WallNearRight")
	site.interact(null)
	check((site.building as Wall).repair_paid, "ödendi")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(site.get_save_data()))
	site.load_save_data(saved)
	await _physics()
	var w := site.building as Wall
	repair.scan()
	check(w.repair_paid and site.repair_wall() == null and repair.job_for(w) != null, "yüklenince ödenmiş onarım sürer")
	(saved["building"] as Dictionary).erase("repair_paid")
	site.load_save_data(saved)
	await _physics()
	w = site.building as Wall
	check(not w.repair_paid and site.repair_wall() == w, "alan yoksa (eski kayıt) onay ister")

func _test_night_prep() -> void:
	_stock(40)
	for nm in ["WallLeft", "WallRight"]:
		_site(nm).set_revealed(true)
		_site(nm)._spawn_building(-1.0)
	var site := _site("WallNearRight")
	var step := NightPrep.step(get_tree())
	check(step[0] == &"repair" and step[1] == [site], "hazırlık satırı önce büyük onarımı gösterir: %s" % str(step))
	check(NightPrep.step_text(get_tree()) == "Geceye hazırlan: hasarlı duvarı onart", "satır: %s" % NightPrep.step_text(get_tree()))

# --- Yönetim ekranı ---
func _test_menu() -> void:
	check(ManagementMenu.TABS.map(func(t: Array) -> String: return t[1]) == ["Birlikler", "Görevler", "Araştırma", "Ayarlar ve Kayıt"], "dört sekme")
	Equipment.grant(&"fener")
	var shop := _site("WoodWorkshop")
	shop.set_revealed(true)
	shop._spawn_building(-1.0)
	menu.open()
	await _physics()
	for t in ManagementMenu.TABS:
		check(menu.tab_button(t[0]).size.y >= 32.0 and menu.tab_button(t[0]).size.x >= 60.0, "sekme dokunma boyu: %s" % t[1])
	check(menu.close_button().is_visible_in_tree() and menu.close_button().size.y >= 32.0, "Kapat her sekmede")
	# Kaynaklar, Binalar, Ekipman → Birlikler
	check(menu.resource_line(Const.RES_WOOD).contains(" / ") and menu.resource_shown(Const.RES_WOOD), "kaynak ve kapasite: %s" % menu.resource_line(Const.RES_WOOD))
	var hud := map.get_node("UI/Hud") as Hud
	for type in Const.ALL_RESOURCES:
		check(menu.resource_shown(type) == (not HudUnlocks.KEYS.has(type) or hud.unlocks.is_shown(type)), "HUD'da olmayan kaynak menüde de yok: %s" % type)
	check(menu.production_lines().size() == 1 and menu.production_lines()[0].begins_with("Odun Atölyesi ("), "atölye durumu: %s" % str(menu.production_lines()))
	check(menu.equipment_header_text() == "Bulunan ekipman: 1/8" and menu.equipment_rows().size() == 1, "ekipman bölümü")
	# Bölgeler → Görevler
	menu.select_tab(ManagementMenu.TAB_QUESTS)
	check(menu.quest_page().region_lines().size() == RegionManager.regions().size() and menu.quest_page().region_lines().size() > 3, "bölgeler Görevler'de")
	# Kaydet, Yükle, ayarlar
	menu.select_tab(ManagementMenu.TAB_SETTINGS)
	await _physics()
	for b: Button in [menu.save_button(), menu.load_button(), menu.main_menu_button(), menu.settings_form().hint_reset_button()]:
		check(b.is_visible_in_tree() and b.size.y >= 32.0, "ayar düğmesi: %s" % b.text)
	menu.close()
	await _physics()
