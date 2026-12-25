extends Node
## Aşama 3 doğrulamasından kalan kusurların düzeltmeleri (KARARLAR 113): yerdeki silahların tek dokunuşla dağıtılması,
## hikâye karakterinin ölüm bildirimi, Karargâh ve silah askısı istemleri, moral ipucu, hazırlık satırının eşik payı.
## Gecelemek `test_gorev_oku`'da, yıkık yerleşimde bekleme `test_kayip`'tadır.

const MAP := "res://scenes/world/test_map.tscn"
const W := Const.ROLE_WORKER
const S := Const.ROLE_SOLDIER

var failures := 0
var map: Node
var um: UnitManager
var player: Player

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (kusur4): ", msg)

func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func run() -> int:
	var sm := SaveManager
	var old := [sm.require_main_scene, sm.min_autosave_interval_sec, HintStore.path]
	sm.require_main_scene = true
	sm.min_autosave_interval_sec = 1000000.0
	HintStore.path = "user://hints_kusur4.cfg"
	HintStore.reset()
	for t: Callable in [_test_weapon_batch, _test_character_death, _test_prompts, _test_hint_gap, _test_morale_hint, _test_build_margin]:
		await _new_map()
		await t.call()
		await _free_map()
	HintStore.reset()
	HintStore.path = old[2]
	sm.require_main_scene = old[0]
	sm.min_autosave_interval_sec = old[1]
	return failures

func _reset() -> void:
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	RegionManager.reset()
	JobBoard.reset()
	TechManager.reset()
	DayNightManager.reset()
	DayNightManager.running = false

func _new_map() -> void:
	_reset()
	map = (load(MAP) as PackedScene).instantiate()
	um = map.get_node("Systems/UnitManager") as UnitManager
	um.spawn_start_units = false
	add_child(map)
	await _physics(4)
	player = get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	(map.get_node("BuildSites/Headquarters") as BuildSite)._spawn_building(-1.0, {}, 1)
	for nm: String in ["KampBati", "KampDogu"]:
		var c := map.get_node("Regions/Baslangic/Camps/" + nm) as SurvivorCamp
		c.spawn_chance = 0.0
		c.load_save_data({"waiting": 0, "next": 10})
	(map.get_node("Systems/WaveManager") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await _physics(2)

func _free_map() -> void:
	map.queue_free()
	await _physics(3)
	_reset()

func _spawn(role: StringName, n := 1, x := 20.0) -> Array[Unit]:
	var out: Array[Unit] = []
	for i in n:
		out.append(um.spawn_unit(role, Vector2(x + i * 10.0, 0.0)))
	return out

func _pending() -> int:
	return um.get_units().filter(func(u: Unit) -> bool: return u.has_pending_role()).size()

func _stock(type: StringName, n: int) -> void:
	ResourceManager.spend({type: ResourceManager.get_amount(type)})
	ResourceManager.add(type, n)

# --- Tek dokunuş yerdeki silahları dağıtır ---
func _test_weapon_batch() -> void:
	var few := um.setup.weapon_batch_workers
	check(few == SoldierPrep.FEW_WORKERS, "dağıtım sınırı satırın köylü sınırıyla aynı")
	var workers := _spawn(W, few + 3)
	workers[0].health.set_health(workers[0].health.max_health * 0.2)
	workers[0].injured = true
	var weapons: Array[DroppedWeapon] = []
	for i in 4:
		weapons.append(um.drop_weapon(200.0 + i * 40.0))
	await _physics(2)
	# 5 köylü (biri yaralı), sınır 2: dokunulan + 2 silah daha; köylü sayısı sınırın altına inmez.
	check(um.weapon_batch() == 3, "üç silah verilecek: %d" % um.weapon_batch())
	check(weapons[1].get_prompt() == "Silahları geri ver (3): İşçi → Asker", "istem sayıyı yazar: %s" % weapons[1].get_prompt())
	var stock := ResourceManager.get_all().duplicate()
	weapons[1].interact(player)
	check(_pending() == 3 and ResourceManager.get_all() == stock, "tek dokunuş üç köylüyü bedelsiz çağırır: %d" % _pending())
	check(weapons[1].is_taken() and weapons[0].is_taken() and weapons[2].is_taken() and not weapons[3].is_taken(), "dokunulan ve en yakınları verilir")
	check(not workers[0].has_pending_role(), "yaralı köylü silah almaz")
	check(um.weapons().size() == 1 and um._count_expected(W) == few, "kalan silah yerde, köylü sınırda: %d" % um._count_expected(W))
	# Kalan silah yine tek tek verilebilir (KARARLAR 109: yalnız son işçi silahlandırılmaz).
	check(um.weapon_batch() == 1 and weapons[3].get_prompt() == "Silahı geri ver: İşçi → Asker", "kalan tek: %s" % weapons[3].get_prompt())
	weapons[3].interact(player)
	check(_pending() == 4 and um._count_expected(W) == few - 1, "kalan silah da dokununca verilir")
	# Son işçi: verilmez, hiçbir silah dağıtılmaz.
	var last := um.drop_weapon(400.0)
	await _physics(1)
	check(um.weapon_batch() == 0 and um.take_weapons(last) == 0 and not last.is_taken(), "son işçi silahlandırılmaz")
	# Gece dağıtılmaz.
	_spawn(W, 3)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	check(not last.can_interact(player), "gece silah verilmez")
	DayNightManager.phase = DayNightManager.Phase.DAY

# --- Hikâye karakteri ölünce bildirim adını yazar ---
func _test_character_death() -> void:
	var hud := map.get_node("UI/Hud") as Hud
	var sd := StoryDirector.find(get_tree())
	var kemal := _spawn(Const.ROLE_ENGINEER)[0]
	var plain := _spawn(W)[0]
	sd._tracked["kemal"] = kemal
	check(sd.character_name(kemal) == "Usta Kemal" and sd.character_name(plain) == "", "karakterin adı: %s" % sd.character_name(kemal))
	hud.tick_notices(1000.0)
	EventBus.unit_died.emit(kemal)
	var texts: Array = []
	for i in hud.notice_count():
		texts.append(hud.notice_text(i))
	check(texts.has("Usta Kemal öldü") and not texts.has("Mühendis öldü"), "bildirim adı yazar: %s" % [texts])
	check(StoryState.has_flag(&"kemal_oldu") and sd.character_name(kemal) == "Usta Kemal", "bayrak konur, ad ölümden sonra da bilinir")
	hud.tick_notices(1000.0)
	EventBus.unit_died.emit(plain)
	check(hud.notice_count() == 1 and hud.notice_text(0) == "İşçi öldü", "sıradan birlik rolüyle anılır: %s" % hud.notice_text(0))

# --- İstemler: Karargâh'ın yükseltmesi nüfusu, silah askısı eldeki mermiyi yazar ---
func _test_prompts() -> void:
	var hq := map.get_node("BuildSites/Headquarters") as BuildSite
	var cap := Settlement.cap_at(2)
	check(cap > Settlement.cap_at(1) and Settlement.population_cap() == Settlement.cap_at(Settlement.hq_level), "ikinci seviye nüfusu artırır: %d" % cap)
	check(hq.get_title().begins_with("Karargâh Sv.2: nüfus %d" % cap), "Karargâh istemi nüfus sınırını yazar: %s" % hq.get_title())
	var wall := map.get_node("BuildSites/WallNearLeft") as BuildSite
	wall._spawn_building(-1.0, {}, 1)
	check(not wall.get_title().contains("nüfus"), "öteki binalarda nüfus yazmaz: %s" % wall.get_title())
	var stand: RoleStand = null
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		var s := n as RoleStand
		if s != null and s.to_role == S and s.typed_cost(s.cost).has(Const.RES_AMMO):
			stand = s
	check(stand != null, "mermi isteyen silah askısı var")
	if stand != null:
		_stock(Const.RES_AMMO, 7)
		check(stand.get_title().ends_with("(elde 7 mermi)"), "askı eldeki mermiyi yazar: %s" % stand.get_title())
		_stock(Const.RES_AMMO, 0)
		check(stand.get_title().ends_with("(elde 0 mermi)"), "mermi bitince de: %s" % stand.get_title())

# --- İpucu kutusu istem şeridine değmez ---
func _test_hint_gap() -> void:
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	var button := (map.get_node("UI/TouchControls") as TouchControls).interact_button
	check(button != null, "istem düğmesi bulundu")
	if button == null:
		return
	(map.get_node("UI/Hud") as Hud).tick_notices(1000.0)
	hints.show_hint(&"secret")
	await _physics(2)
	var box := hints.panel_rect()
	var hq := map.get_node("BuildSites/Headquarters") as BuildSite
	# Lideri, istem şeridi ipucunun tam altına denk gelecek yere koy: şerit ipucuna en çok yaklaştığı yerde ölçülür.
	player.global_position.x = hq.global_position.x
	button.set_target(hq)
	await _physics(3)
	# Karargâh'a varınca bildirim çıkar, ipucu ona yer verir: bildirim bitip ipucu dönünce ölçülür.
	(map.get_node("UI/Hud") as Hud).tick_notices(1000.0)
	hints.show_hint(&"secret")
	hints.layout()
	button.set_target(null)
	button.set_target(hq)
	button._process(0.01)
	box = hints.panel_rect()
	var strip := button.block_rect()
	check(box.has_area() and strip.has_area(), "ipucu ve istem görünür")
	check(not strip.grow(ContextButton.HINT_GAP - 0.5).intersects(box), "istem ipucu kutusundan en az %d px uzakta: ipucu %s, istem %s" % [int(ContextButton.HINT_GAP), box, strip])
	var busy := button._busy_rects()
	check(busy.any(func(r: Rect2) -> bool: return r.encloses(box) and r.size.y >= box.size.y + 2.0 * ContextButton.HINT_GAP - 0.1), "ipucunun çevresinde boşluk ayrılır: %s %s" % [box, busy])

# --- Moral ipucu ilk düşüşte ---
func _test_morale_hint() -> void:
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	hints.set_process(false)
	hints._queue.clear()
	DayNightManager.day = hints.morale_from_day - 1
	Settlement.add_morale(-1.0, "Yiyecek yetmedi")
	check(not hints.queued_hints().has(&"morale"), "ilk günlerde küçük düşüş ipucu istemez")
	DayNightManager.day = hints.morale_from_day
	Settlement.add_morale(2.0, "Kayıpsız gece")
	check(not hints.queued_hints().has(&"morale"), "yükseliş ipucu istemez")
	Settlement.add_morale(-1.0, "Yiyecek yetmedi")
	check(Settlement.morale_tier() == Settlement.TIER_NORMAL and hints.queued_hints().has(&"morale"), "ilk düşüşte, kademe değişmeden ipucu: %s" % [hints.queued_hints()])

# --- Hazırlık satırı: boş bina noktası eşik payıyla önerilir ---
func _test_build_margin() -> void:
	DayNightManager.day = 4
	for nm: String in ["WallNearLeft", "WallNearRight"]:
		(map.get_node("BuildSites/" + nm) as BuildSite)._spawn_building(-1.0, {}, 1)
	await _physics(2)
	for type: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
		_stock(type, 0)
	ResourceManager.set_capacity(Const.RES_WOOD, 500)
	ResourceManager.set_capacity(Const.RES_METAL, 500)
	_stock(Const.RES_WOOD, 500)
	_stock(Const.RES_METAL, 500)
	var plots := NightPrep._open_plots(get_tree())
	if plots.is_empty():
		# Bu haritada duvarlar kaynak beklerken bina önerilmez; payın kendisi aşağıda ölçülemez.
		check(NightPrep.LEADER.prep_build_margin > 0, "eşik payı tanımlı")
		return
	# En ucuz noktanın bedeli: tam bedelde önerilmez, payla önerilir, önerildikten sonra tam bedelde kalır.
	var site := plots[0] as BuildSite
	for p: BuildSite in plots:
		if int(p.pay_cost(null).get(Const.RES_WOOD, 0)) < int(site.pay_cost(null).get(Const.RES_WOOD, 0)):
			site = p
	var cost := site.pay_cost(null)
	var margin := NightPrep.LEADER.prep_build_margin
	var give := func(extra: int) -> void:
		for type: StringName in [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]:
			_stock(type, int(cost.get(type, 0)) + extra if cost.has(type) else 0)
	give.call(0)
	NightPrep._offered_plots.clear()
	check(not NightPrep._open_plots(get_tree()).has(site), "tam bedelde henüz önerilmez")
	give.call(margin - 1)
	check(not NightPrep._open_plots(get_tree()).has(site), "paydan az fazlayla önerilmez")
	give.call(margin)
	check(NightPrep._open_plots(get_tree()).has(site), "payla önerilir")
	give.call(0)
	check(NightPrep._open_plots(get_tree()).has(site), "önerildikten sonra bedeli ödenebildikçe kalır")
	give.call(-1)
	check(not NightPrep._open_plots(get_tree()).has(site), "bedel yetmeyince düşer")
	give.call(0)
	check(not NightPrep._open_plots(get_tree()).has(site), "geri gelmesi için yine pay gerekir (satır gidip gelmez)")
