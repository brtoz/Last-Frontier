extends Node
## Kingdom tarzı işe alma ve rol tezgâhları: kamptaki işçi yiyecek bedeliyle işe alınır,
## roller binalardaki tezgâhlardan (RoleStand) verilir, menüdeki rol düğmeleri haritada gizlidir.

const MAP := "res://scenes/world/test_map.tscn"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

## Reddedilen etkileşimin nedeni HUD bildiriminde görünür mü.
func _denied(map: Node, target: Interactable, player: Node) -> bool:
	var hud := map.get_node("UI/Hud") as Hud
	hud.tick_notices(1000.0)
	target.interact(player)
	for i in hud.notice_count():
		if hud.notice_text(i) == target.get_prompt():
			return true
	return false

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	var map: Node = load(MAP).instantiate()
	add_child(map)
	await _frames(4)
	var um := map.get_node("Systems/UnitManager") as UnitManager
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)

	# --- İşe alma ---
	var camp := map.get_node("Regions/Baslangic/Camps/KampDogu") as SurvivorCamp
	check(camp.waiting_count() >= 1, "kampta bekleyen var")
	var s := camp.waiting()[0]
	check(int(s.recruit_cost.get("food", 0)) == 2, "kamp işçisinin bedeli 2 yiyecek")
	var food0 := ResourceManager.get_amount(Const.RES_FOOD)
	ResourceManager.spend({Const.RES_FOOD: food0})
	check(s.get_prompt().contains("eksik"), "yiyecek yokken istem eksiği söyler: %s" % s.get_prompt())
	var n0 := um.get_units().size()
	check(_denied(map, s, player), "yiyecek yokken ret bildirimi çıkar")
	check(um.get_units().size() == n0 and not s.rescued, "yiyecek yokken işe alınamaz")
	ResourceManager.add(Const.RES_FOOD, 5)
	check(s.get_prompt().begins_with("İşe al ("), "bedel yetince istem: %s" % s.get_prompt())
	s.interact(player)
	check(um.get_units().size() == n0 + 1, "işe alınan yerleşime katıldı")
	check(ResourceManager.get_amount(Const.RES_FOOD) == 3, "2 yiyecek harcandı (%d)" % ResourceManager.get_amount(Const.RES_FOOD))

	# --- Rol tezgâhı ---
	var hq := map.get_node("BuildSites/Headquarters") as BuildSite
	hq._spawn_building(-1.0, {}, 1)
	var bar := map.get_node("BuildSites/Barracks") as BuildSite
	bar._spawn_building(-1.0, {}, 1)
	await _frames(2)
	var stand: RoleStand = null
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if b.get("data") != null and String(b.data.id) == "barracks":
			stand = b.get_node_or_null("RoleStand") as RoleStand
	check(stand != null and stand.to_role == Const.ROLE_SOLDIER, "Kışla'da silah askısı var")
	var soldiers0 := int(um.get_counts().get(Const.ROLE_SOLDIER, 0))
	for t in [Const.RES_AMMO, Const.RES_METAL]:
		ResourceManager.spend({t: ResourceManager.get_amount(t)})
	check(stand.get_prompt().contains("eksik"), "kaynak yokken tezgâh eksiği söyler: %s" % stand.get_prompt())
	check(_denied(map, stand, player), "kaynak yokken tezgâh ret bildirimi verir")
	check(int(um.get_counts().get(Const.ROLE_SOLDIER, 0)) == soldiers0, "kaynak yokken rol değişmez")
	ResourceManager.add(Const.RES_AMMO, 10)
	ResourceManager.add(Const.RES_METAL, 5)
	stand.interact(player)
	var walker: Unit = null
	for u: Unit in um.get_units():
		if u.has_pending_role():
			walker = u
	check(walker != null and walker.role == Const.ROLE_WORKER and walker.pending_role == Const.ROLE_SOLDIER,
			"silah verilince bir işçi tezgâha çağrıldı, rolü yolda değişmez")
	check(int(um.get_counts().get(Const.ROLE_SOLDIER, 0)) == soldiers0, "tezgâha varmadan asker sayılmaz")
	if walker != null:
		var start_x := walker.global_position.x
		await _physics(20)
		check(absf(walker.global_position.x - stand.global_position.x) < absf(start_x - stand.global_position.x)
				or not walker.has_pending_role(), "işçi tezgâha doğru yürüyor")
		walker.global_position.x = stand.global_position.x
		await _physics(3)
	check(int(um.get_counts().get(Const.ROLE_SOLDIER, 0)) == soldiers0 + 1, "tezgâha varınca işçi asker oldu")
	check(ResourceManager.get_amount(Const.RES_AMMO) == 5 and ResourceManager.get_amount(Const.RES_METAL) == 3, "bedel ödendi")
	var back: RoleStand = null
	for b in get_tree().get_nodes_in_group(Const.GROUP_BUILDINGS):
		if b.get("data") != null and String(b.data.id) == "headquarters":
			back = b.get_node_or_null("RoleStand") as RoleStand
	check(back != null and back.to_role == Const.ROLE_WORKER, "Karargâh'ta iş önlüğü askısı var")
	check(int(um.get_counts()[Const.ROLE_SOLDIER]) > 0 and not _denied(map, back, player), "yapılabilen değişimde ret yok")
	for u: Unit in um.get_units():
		if u.has_pending_role():
			u.global_position.x = back.global_position.x
	await _physics(3)
	check(int(um.get_counts().get(Const.ROLE_SOLDIER, 0)) == soldiers0, "asker önlük askısına varınca yeniden işçi oldu")

	# Uygun birlik yokken de ret duyulur.
	for u: Unit in um.get_units(Const.ROLE_SOLDIER):
		u.set_role(Const.ROLE_WORKER)
	check(_denied(map, back, player), "asker yokken önlük askısı reddeder")

	# --- Menü ---
	var menu: ManagementMenu = map.get_node("UI/ManagementMenu")
	check(not menu.allow_role_swaps, "haritada menüden rol değiştirme kapalı")

	map.queue_free()
	await _frames(2)
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	return failures

func _physics(n: int) -> void:
	for k in n:
		await get_tree().physics_frame
