extends Node
## Sade HUD (Aşama 2, KARARLAR 94): ilk üç gün en çok 7 kalıcı gösterge; mermi, ilaç, yakıt ve hava
## ilk kez anlam kazanınca açılır ve kayıtla kaybolmaz; gün numarası sabah birkaç saniye; bildirim yalnız kayıp,
## görev ve yapılabilecek bir iş için; gizlenen bilgi yönetim ekranında; görev satırı tek satır.

const MAP := "res://scenes/world/test_map.tscn"
const BASE: Array[StringName] = [&"health", &"leader_ammo", &"population", &"quest", Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]

var failures := 0
var _views: Array[SubViewport] = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ (sade HUD): ", msg)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _reset() -> void:
	get_tree().paused = false
	JobBoard.reset()
	ResourceManager.reset()
	GameState.reset()
	StoryState.reset()
	Settlement.reset()
	Weather.reset()
	RegionManager.reset()
	Equipment.reset()
	DayNightManager.reset()
	DayNightManager.running = false

func _new_map() -> Node:
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 360)
	add_child(sv)
	_views.append(sv)
	var map: Node = load(MAP).instantiate()
	sv.add_child(map)
	await _frames(12)  # görev yöneticisi birkaç kare sonra başlar
	return map

func _hud(map: Node) -> Hud:
	return map.get_node("UI/Hud") as Hud

func _free_maps() -> void:
	for sv in _views:
		sv.free()
	_views.clear()
	await _frames()

func _day(day: int) -> void:
	DayNightManager.day = day
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = 0.0
	EventBus.day_started.emit(day)

## Silahlara yetecek mermi azalınca bir kez bildirilir; stok toparlanıp yeniden azalınca yine.
func _check_ammo_notice(hud: Hud) -> void:
	var said := func() -> int:
		var n := 0
		for i in hud.notice_count():
			n += int(hud.notice_text(i) == "Silahlar için mermi azaldı: Mühimmat Atölyesi kur")
		return n
	var set_ammo := func(n: int) -> void:
		ResourceManager.add(Const.RES_AMMO, 1000)
		ResourceManager.spend({Const.RES_AMMO: ResourceManager.get_amount(Const.RES_AMMO) - n})
	hud.tick_notices(100.0)
	set_ammo.call(hud.ammo_low_threshold)
	check(said.call() == 0, "eşikte bildirim yok")
	ResourceManager.spend({Const.RES_AMMO: 1})
	check(said.call() == 1, "eşiğin altında azalan mermi bildirilir")
	hud.tick_notices(100.0)
	ResourceManager.spend({Const.RES_AMMO: 1})
	ResourceManager.add(Const.RES_AMMO, 5)
	ResourceManager.spend({Const.RES_AMMO: 5})
	check(said.call() == 0, "aynı azalmada yinelenmez")
	set_ammo.call(hud.ammo_low_threshold - 1)
	check(said.call() == 1, "toparlanıp yeniden azalınca yine bildirilir")
	set_ammo.call(80)
	hud.tick_notices(100.0)

## Liderin canı azalınca bir kez bildirilir; can yarıyı epey aşmadan yinelenmez, toparlanınca ya da düşüp kalkınca yine.
func _check_health_notice(hud: Hud) -> void:
	var said := func() -> int:
		var n := 0
		for i in hud.notice_count():
			n += int(hud.notice_text(i) == "Canın azaldı: Karargâh'ın yanında dolar")
		return n
	var health := HealthComponent.of(get_tree().get_first_node_in_group(Const.GROUP_PLAYER))
	var low := health.max_health * hud.health_low_ratio
	hud.tick_notices(100.0)
	health.set_health(low)
	check(said.call() == 0, "can eşikteyken bildirim yok")
	health.set_health(low - 1.0)
	check(said.call() == 1, "eşiğin altında canın azaldığı ve nerede dolduğu bildirilir")
	hud.tick_notices(100.0)
	health.set_health(low - 5.0)
	health.set_health(health.max_health * (hud.health_rearm_ratio - 0.05))
	health.set_health(low - 1.0)
	check(said.call() == 0, "biraz iyileşip azalınca yinelenmez")
	health.set_health(health.max_health * 0.8)
	health.set_health(low - 1.0)
	check(said.call() == 1, "toparlanıp yeniden azalınca yine bildirilir (tam dolması gerekmez)")
	hud.tick_notices(100.0)
	health.set_health(health.max_health * 0.5)  # düşen lider yarı canla kalkar
	EventBus.player_revived.emit(false)
	health.set_health(low - 1.0)
	check(said.call() == 1, "düşüp kalkınca yine bildirilir")
	# Yaralı yüklenen oyun: bildirim bastırılmış, henüz verilmemiştir.
	hud.tick_notices(100.0)
	hud._health_warned = false
	health.heal(2.0)
	check(said.call() == 0, "can artarken bildirim çıkmaz")
	health.set_health(low - 3.0)
	check(said.call() == 1, "yaralı yüklenen oyunda can azalınca bildirilir")
	health.set_health(health.max_health)
	hud.tick_notices(100.0)

func _build(map: Node, id: StringName) -> void:
	for s in map.get_node("BuildSites").get_children():
		if (s as BuildSite).building_data.id == id:
			(s as BuildSite)._spawn_building(-1.0, {}, 1)
			EventBus.building_completed.emit((s as BuildSite).building)
			return
	check(false, "inşa noktası yok: %s" % id)

func _same(a: Array[StringName], b: Array[StringName]) -> bool:
	return a.size() == b.size() and a.all(func(k: StringName) -> bool: return b.has(k))

# --- Göstergeler ---
## KARARLAR 118: sürekli duran yalnız üç kaynak; gerisi olayla ya da dokununca gelir, sonra kaybolur.
func _check_presence(hud: Hud) -> void:
	var player := hud._leader()
	player.global_position.x = -650.0
	hud.set_process(false)
	hud.quest_remind_sec = INF  # hatırlatma `_test_goal_line`dedir; burada zaman 100 sn adımlarla akar
	hud.tick_notices(100.0)
	hud._process(100.0)
	var three: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]
	check(_same(hud.indicators(), three), "sakinken yalnız üç kaynak: %s" % [hud.indicators()])
	check(hud.quest_text() != "" and not hud.quest_rect().has_area() and hud.panel_rect().size.y <= 20.0, "görev satırı solar, tek ince satır kalır: %s" % hud.panel_rect())
	EventBus.player_health_changed.emit(50.0, 100.0)
	hud._process(0.1)
	check(hud.indicators().has(&"health"), "eksik can görünür")
	EventBus.player_health_changed.emit(100.0, 100.0)
	EventBus.player_ammo_changed.emit(PlayerGun.CONFIG.magazine_size + 2, 18)
	hud._process(0.1)
	check(hud.indicators().has(&"leader_ammo") and not hud.indicators().has(&"health"), "silah kullanılınca mermi görünür, dolu can gizlenir")
	hud._process(hud.change_show_sec)
	check(_same(hud.indicators(), three), "kısa süre sonra yeniden üç kaynak: %s" % [hud.indicators()])
	EventBus.player_ammo_changed.emit(2, 18)
	hud.tick_notices(100.0)
	hud._process(100.0)
	check(hud.indicators().has(&"leader_ammo"), "azalan mermi görünür kalır")
	EventBus.player_ammo_changed.emit(18, 18)
	hud._process(100.0)
	# Sol üste dokunmak hepsini getirir; alan en az 44 px.
	check(hud.reveal_rect().size.x >= 44.0 and hud.reveal_rect().size.y >= 44.0, "dokunma alanı: %s" % hud.reveal_rect())
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = hud.reveal_rect().get_center()
	hud._input(ev)
	check(_same(hud.indicators(), BASE) and hud.is_day_shown(), "dokununca hepsi: %s" % [hud.indicators()])
	hud._process(hud.reveal_sec + 0.1)
	check(_same(hud.indicators(), three), "sonra yine gizlenir")
	hud.set_process(true)
	await _frames()

func _test_first_days() -> void:
	_reset()
	var map := await _new_map()
	var hud := _hud(map)
	await _check_presence(hud)
	hud.reveal(1e6)
	check(_same(hud.indicators(), BASE), "dokununca 7 gösterge: %s" % [hud.indicators()])
	check(not (map.get_node("UI/TouchControls") as TouchControls).gauges.is_shown(), "boş çanta göstergesi durmaz")
	# Hiçbiri anlam kazanmadan 4. gün: yine 7.
	Weather.config = Weather.config.duplicate()
	Weather.config.start_day = 100
	_day(4)
	var day4: Array[StringName] = BASE.duplicate()
	day4.append(&"horde")
	check(_same(hud.indicators(), day4), "4. gün yalnız büyük dalga duyurusu eklenir: %s" % [hud.indicators()])
	_day(6)
	check(_same(hud.indicators(), BASE), "anlam kazanmayan gösterge sonra da çıkmaz: %s" % [hud.indicators()])
	# Hepsi ilk üç günde anlam kazanır: gösterge sayısı 7'yi geçmez.
	_day(1)
	var um := map.get_node("Systems/UnitManager") as UnitManager
	um.spawn_unit(Const.ROLE_SOLDIER, Vector2(100, 0), 1.0)
	check(HudUnlocks.KEYS.all(func(k: StringName) -> bool: return not hud.unlocks.is_open(k)), "asker gösterge açmaz")
	_build(map, &"ammo_workshop")
	check(hud.unlocks.is_open(Const.RES_AMMO), "Mühimmat Atölyesi mermiyi açar")
	_check_health_notice(hud)
	check(not hud.unlocks.is_open(Const.RES_MEDICINE) and not hud.unlocks.is_open(Const.RES_FUEL), "ilaç ve yakıt henüz kapalı")
	_build(map, &"hospital")
	check(hud.unlocks.is_open(Const.RES_MEDICINE), "Hastane ilacı açar")
	_build(map, &"generator")
	check(hud.unlocks.is_open(Const.RES_FUEL), "Jeneratör yakıtı açar")
	Settlement.set_morale(Settlement.config.low_threshold - 1.0)
	Weather.set_forecast(Weather.RAIN)
	check(hud.indicators().all(func(k: StringName) -> bool: return not String(k).contains("morale")), "moral HUD'da yok")
	for d in [1, 2, 3]:
		_day(d)
		Weather.set_forecast(Weather.RAIN)
		check(hud.indicators().size() <= 7, "%d. gün en çok 7 gösterge: %s" % [d, hud.indicators()])
	for d in [4, 5, 6]:
		_day(d)
		for key in HudUnlocks.KEYS:
			var want: bool = d >= 4 + int(HudUnlocks.LATER_DAYS.get(key, 0))
			check(hud.indicators().has(key) == want, "%d. gün %s: %s" % [d, key, "görünür" if want else "sırasını bekler"])
	# Durum normale dönse de kalır.
	Settlement.reset()
	Settlement.set_morale(60.0)
	Weather.set_current(Weather.CLEAR)
	Weather.set_forecast(Weather.CLEAR)
	check(hud.indicators().has(Const.RES_AMMO) and hud.indicators().has(HudUnlocks.WEATHER), "açılan gösterge kapanmaz")
	check(hud.is_day_shown() and not hud.phase_icon().is_visible_in_tree(), "hava göstergesi varken gün numarasının yanında ikinci güneş durmaz")
	check(Rect2(0, 0, 400, 60).encloses(Rect2(Vector2.ZERO, hud.panel_rect().size)), "bütün göstergelerle panel dar kalır: %s" % hud.panel_rect())
	await _free_maps()

func _test_other_triggers() -> void:
	_reset()
	var map := await _new_map()
	var hud := _hud(map)
	# Bina yokken kaynağı isteyen iş çıkınca: görünmeyen kaynağa bağlı kilit kalmaz.
	StoryState.set_flag(&"leyla_katildi")
	check(hud.unlocks.is_open(Const.RES_MEDICINE) and not hud.unlocks.is_open(Const.RES_FUEL), "Leyla'dan sonra ilaç görünür (araştırması ve Selim'in kampı ister)")
	StoryState.set_flag(&"askeri_kayitlari")
	check(hud.unlocks.is_open(Const.RES_FUEL), "askerî kayıtlardan sonra yakıt görünür (araç ve Jeneratör araştırması ister)")
	(map.get_node("Systems/UnitManager") as UnitManager).spawn_unit(Const.ROLE_SOLDIER, Vector2(100, 0), 1.0)
	check(not hud.unlocks.is_open(Const.RES_AMMO), "mermi boldan kapalı kalır")
	_check_ammo_notice(hud)
	check(hud.unlocks.is_open(Const.RES_AMMO), "silaha yetmeyecek kadar azalan mermi görünür")
	await _free_maps()

func _survivor(map: Node, role: StringName) -> Survivor:
	var s: Survivor = preload("res://scenes/units/survivor.tscn").instantiate()
	s.role = role
	map.add_child(s)
	s.global_position = Vector2(150, 0)
	return s

## Göstergenin kendiliğinden (dokunmadan) göründüğü süre (sn).
func _seen_for(hud: Hud, key: StringName, sec: float) -> float:
	var seen := 0.0
	for i in roundi(sec / 0.25):
		hud._process(0.25)
		seen += 0.25 if hud.indicators().has(key) else 0.0
	return seen

## KARARLAR 121: yerleşime katılan her doktor ilaç göstergesini açar.
func _test_doctor() -> void:
	const MED := Const.RES_MEDICINE
	for way: String in ["kurtarma", "rol değişimi"]:
		_reset()
		var map := await _new_map()
		var hud := _hud(map)
		hud.set_process(false)
		var um := map.get_node("Systems/UnitManager") as UnitManager
		_day(5)
		var s := _survivor(map, Const.ROLE_DOCTOR)
		await _frames()
		EventBus.population_changed.emit(um.get_counts())
		hud.unlocks.scan()
		check(not hud.unlocks.is_open(MED), "kurtarılmayı bekleyen doktor saymaz")
		um.spawn_unit(Const.ROLE_WORKER, Vector2(100, 0))
		check(not hud.unlocks.is_open(MED), "köylü ilacı açmaz")
		hud._process(100.0)
		if way == "kurtarma":
			um.rescue(s)
		else:
			(um.get_units(Const.ROLE_WORKER)[0] as Unit).set_role(Const.ROLE_DOCTOR)
		check(hud.unlocks.is_shown(MED), "%s: doktor ilacı açar" % way)
		check(not hud.unlocks.is_open(Const.RES_FUEL) and not hud.unlocks.is_open(Const.RES_AMMO), "%s: yalnız ilaç açılır" % way)
		var seen := _seen_for(hud, MED, hud.change_show_sec * 3.0)
		check(absf(seen - hud.change_show_sec) <= 0.5, "%s: gösterge bir süre görünür, sonra gizlenir: %.2f sn" % [way, seen])
		for u: Unit in um.get_units(Const.ROLE_DOCTOR):
			u.remove_silently()
		EventBus.population_changed.emit(um.get_counts())
		check(hud.unlocks.is_shown(MED), "%s: doktor gitse de açık kalır" % way)
		um.spawn_unit(Const.ROLE_DOCTOR, Vector2(100, 0))
		check(_seen_for(hud, MED, 3.0) == 0.0, "%s: ikinci doktor yeniden göstermez" % way)
		await _free_maps()
	# Yerleşimde yer yokken kampa yollanan doktor daha katılmadı; kamptan işe alınınca açılır.
	_reset()
	var map := await _new_map()
	var hud := _hud(map)
	hud.set_process(false)
	var um := map.get_node("Systems/UnitManager") as UnitManager
	_day(5)
	var camp := SurvivorCamp.refuge_for(get_tree(), 0.0)
	camp.load_save_data({"waiting": 0, "next": 10})  # başta kampta rastgele bir iki kişi vardır
	camp.take_found(Const.ROLE_DOCTOR)
	hud.unlocks.scan()
	var seats := camp.waiting().filter(func(x: Survivor) -> bool: return x.role == Const.ROLE_DOCTOR)
	check(seats.size() == 1 and not hud.unlocks.is_open(MED), "kampta bekleyen doktor saymaz")
	if not seats.is_empty():
		um.rescue(seats[0])
	check(hud.unlocks.is_shown(MED), "kamptan işe alınan doktor ilacı açar")
	await _free_maps()
	# 4. günden önce katılırsa o sabah, gün ve hava yazısından sonra görünür.
	_reset()
	map = await _new_map()
	hud = _hud(map)
	hud.set_process(false)
	um = map.get_node("Systems/UnitManager") as UnitManager
	_day(2)
	um.spawn_unit(Const.ROLE_DOCTOR, Vector2(100, 0))
	check(hud.unlocks.is_open(MED) and not hud.unlocks.is_shown(MED), "2. gün katılan doktor: gösterge sırasını bekler")
	check(_seen_for(hud, MED, 12.0) == 0.0, "4. günden önce görünmez")
	_day(4)
	check(hud.unlocks.is_shown(MED), "4. gün çıkabilir")
	hud._process(0.25)
	check(hud.is_day_shown() and not hud.indicators().has(MED), "sabah önce gün yazılır")
	check(_seen_for(hud, MED, hud.day_show_sec + hud.change_show_sec * 2.0) >= hud.change_show_sec - 0.5, "4. sabah gösterge bir süre görünür")
	await _free_maps()

## Doktorlu eski kayıt (ilaç göstergesi kapalı kaydedilmiş) yüklenince açılır; açık kaydedilmişse yeniden gösterilmez.
func _test_doctor_load() -> void:
	const MED := Const.RES_MEDICINE
	_reset()
	var map := await _new_map()
	_day(6)
	(map.get_node("Systems/UnitManager") as UnitManager).spawn_unit(Const.ROLE_DOCTOR, Vector2(100, 0))
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveManager.collect()))
	check((data["hud"]["open"] as Array).has("medicine"), "açılan ilaç kayda girer")
	await _free_maps()
	for was_open: bool in [false, true]:
		if not was_open:
			(data["hud"]["open"] as Array).erase("medicine")
		else:
			(data["hud"]["open"] as Array).append("medicine")
		_reset()
		map = await _new_map()
		var hud := _hud(map)
		hud.set_process(false)
		SaveManager._loading = true
		SaveManager.apply(data)
		check(hud.unlocks.is_open(MED) == was_open, "yükleme sürerken karar verilmez")
		SaveManager._loading = false
		EventBus.load_completed.emit(true)
		check(hud.unlocks.is_shown(MED), "doktorlu kayıtta ilaç açık")
		var seen := _seen_for(hud, MED, hud.day_show_sec + hud.change_show_sec * 2.0)
		check((seen > 0.0) != was_open, "yalnız yeni açılan gösterge gösterilir (önceden açık: %s): %.2f sn" % [was_open, seen])
		await _free_maps()

# --- Kayıt ---
func _test_save() -> void:
	_reset()
	var map := await _new_map()
	_day(6)
	_build(map, &"ammo_workshop")
	_hud(map).reveal(1e6)
	check(_hud(map).indicators().has(Const.RES_AMMO), "mermi açıldı")
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveManager.collect()))
	check(data.has("hud"), "HUD kayda girer")
	await _free_maps()
	_reset()
	map = await _new_map()
	_hud(map).reveal(1e6)
	check(not _hud(map).indicators().has(Const.RES_AMMO), "yeni oyunda mermi yok")
	data["hud"]["open"].append("morale")  # 1.3.x kaydı: moral göstergesi vardı
	SaveManager.apply(data)
	var ind := _hud(map).indicators()
	check(ind.has(Const.RES_AMMO) and not ind.has(Const.RES_FUEL), "yüklenince açılan gösterge durur, açılmayan çıkmaz: %s" % [ind])
	# 1.2.0 kaydı: alan yok, o oyunda hepsi görünüyordu.
	data.erase("hud")
	await _free_maps()
	_reset()
	map = await _new_map()
	SaveManager.apply(data)
	_hud(map).reveal(1e6)
	check(HudUnlocks.KEYS.all(func(k: StringName) -> bool: return _hud(map).indicators().has(k)), "eski kayıtta hepsi açık")
	await _free_maps()

# --- Gün numarası ---
func _test_day_label() -> void:
	_reset()
	var map := await _new_map()
	var hud := _hud(map)
	hud.set_process(false)
	_day(2)
	check(hud.is_day_shown() and hud.day_text() == "Gün 2", "sabah gün numarası belirir")
	hud._process(hud.day_show_sec * 0.5)
	check(hud.is_day_shown(), "birkaç saniye durur")
	var wide := hud.panel_rect().size.x
	hud._process(hud.day_show_sec)
	check(not hud.is_day_shown(), "sonra kaybolur")
	check(hud._panel.size.x < wide and hud._panel.size == hud.panel_rect().size, "panel daralır: %s" % hud._panel.size)
	_day(3)
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	hud._process(0.1)
	check(not hud.is_day_shown(), "gece gün numarası yok")
	await _free_maps()

# --- Bildirimler ---
func _test_notices() -> void:
	_reset()
	var map := await _new_map()
	var hud := _hud(map)
	hud.max_notices = 30
	hud.tick_notices(1000.0)
	var u: Node = (map.get_node("Systems/UnitManager") as UnitManager).get_units()[0]
	EventBus.food_distributed.emit(3, 0)
	EventBus.cache_opened.emit(null, {Const.RES_WOOD: 5})
	EventBus.obstacle_cleared.emit(null)
	EventBus.unit_cured.emit(u)
	EventBus.equipment_found.emit(&"fener")
	EventBus.secret_found.emit(&"orman", &"x")
	EventBus.bag_deposited.emit({Const.RES_WOOD: 6})
	EventBus.wave_cleared.emit(1)
	Weather.set_forecast(Weather.RAIN)
	Weather.set_forecast(Weather.FOG)
	Settlement.set_morale(95.0)
	Settlement.set_morale(60.0)
	check(hud.notice_count() == 0, "bilgi veren olaylar yazı çıkarmaz: %s" % [_notices(hud)])
	# Kayıp, görev, yapılabilecek iş
	for e: Array in [
			["Yiyecek yetmedi: 2 kişi aç kaldı", func() -> void: EventBus.food_distributed.emit(1, 2)],
			["%s öldü" % UiStyle.role_name(u.get("role")), func() -> void: EventBus.unit_died.emit(u)],
			["Moral düştü: iş ve savaş yavaşladı", func() -> void: Settlement.set_morale(10.0)],
			["Çantandakiler kayboldu", func() -> void: EventBus.player_revived.emit(true)],
			["2 metal eksik", func() -> void: EventBus.interaction_denied.emit(null, "2 metal eksik")],
			["Depo doldu: Odun", func() -> void: ResourceManager.set_capacity(Const.RES_WOOD, 10); ResourceManager.add(Const.RES_WOOD, 10)]]:
		hud.tick_notices(1000.0)
		(e[1] as Callable).call()
		check(_notices(hud).has(e[0]), "bildirim çıkar: %s (%s)" % [e[0], _notices(hud)])
	await _free_maps()

func _notices(hud: Hud) -> PackedStringArray:
	var out: PackedStringArray = []
	for i in hud.notice_count():
		out.append(hud.notice_text(i))
	return out

# --- Gizlenen bilgi yönetim ekranında ---
func _test_management() -> void:
	_reset()
	var map := await _new_map()
	var menu := map.get_node("UI/ManagementMenu") as ManagementMenu
	DayNightManager.day = 2
	DayNightManager.phase_time = DayNightManager.day_length * 0.5
	Weather.current = Weather.RAIN
	Weather.forecast = Weather.FOG
	ResourceManager.add(Const.RES_MEDICINE, 3)
	menu.open()
	check(menu.time_line().begins_with("Gün 2 · 13:00 · Gündüz · Bölge: "), "gün, saat ve bölge: %s" % menu.time_line())
	check(menu.weather_line() == "Bugün: Yağmurlu · Yarın: Sisli", "hava: %s" % menu.weather_line())
	check(menu.morale_line().begins_with("Moral: "), "moral")
	for type: StringName in [Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL]:
		check(menu.resource_line(type).begins_with("%s: %d" % [UiStyle.resource_name(type), ResourceManager.get_amount(type)]), "stok: %s" % menu.resource_line(type))
	menu.close()
	await _free_maps()

# --- Görev satırı ---
func _test_quest_one_line() -> void:
	_reset()
	var map := await _new_map()
	var hud := _hud(map)
	hud.tick_notices(100.0)
	hud.reveal(1e6)
	var label: Label = hud._quest_label
	var qm := QuestManager.find(get_tree())
	var n := 0
	for lang in ["tr", "en"]:
		Settings.language = lang
		TranslationServer.set_locale(lang)
		var one := label.get_line_height() * 1.5
		for q: QuestData in qm.all_quests():
			for o: QuestObjective in q.objectives:
				for text: String in [o.description, o.day_description]:
					if text == "":
						continue
					n += 1
					label.text = tr("Görev: %s") % QuestPage.objective_progress_text(tr(text), 0, 10)
					label.visible = true
					hud.layout()
					check(hud.quest_rect().size.y <= one and hud.quest_rect().end.x <= 640.0, "%s görev tek satır: '%s' %s" % [lang, label.text, hud.quest_rect()])
					# Bir güne sığmayan hedef (bölge dışına yol): dönüş uyarısı da sığmalı.
					if not QuestManager.HOME_TYPES.has(StringName(o.type)) and String(q.id).trim_prefix("bolum").to_int() >= 5:
						label.text = tr("Görev: %s") % (tr(QuestManager.TEXT_LATE) % tr(text))
						hud.layout()
						check(hud.quest_rect().size.y <= one and hud.quest_rect().end.x <= 640.0, "%s dönüş uyarısı tek satır: '%s'" % [lang, label.text])
		var texts := [QuestTarget.TEXT_CLEARING, QuestManager.TEXT_GO_HOME, QuestManager.TEXT_NIGHT_OUT, QuestManager.TEXT_HEAL, QuestManager.TEXT_HEAL_NEAR, NightPrep.TEXT_WAIT, NightPrep.TEXT_WAIT_DAY]
		for pair: Array in NightPrep.STEP_TEXTS.values():
			texts.append_array(pair)
		for text: String in texts:
			label.text = tr("Görev: %s") % tr(text)
			hud.layout()
			check(hud.quest_rect().size.y <= one and hud.quest_rect().end.x <= 640.0, "%s yönlendirme tek satır: '%s'" % [lang, label.text])
		var need := BuildingData.format_cost({&"food": 15, &"medicine": 6})
		texts = [tr(QuestTarget.TEXT_GATHER) % need, tr(QuestTarget.TEXT_MAKING) % need, tr(QuestTarget.TEXT_PRODUCE) % need]
		for r: Region in RegionManager.regions():
			texts.append(tr(QuestTarget.TEXT_FIND) % [need, tr(r.display_name)])
		for text: String in texts:
			label.text = tr("Görev: %s") % text
			hud.layout()
			check(hud.quest_rect().size.y <= one and hud.quest_rect().end.x <= 640.0, "%s eksik malzeme tek satır: '%s'" % [lang, label.text])
	Settings.language = "tr"
	TranslationServer.set_locale("tr")
	# Sığmayan metin ekran dışına taşmaz, alta sarar.
	label.text = "çok uzun görev metni ".repeat(12)
	hud.layout()
	await _frames()
	check(hud.quest_rect().end.x <= 640.0 and hud.quest_rect().size.y > label.get_line_height() * 1.5 and hud.quest_rect().size.y < 60.0, "uzun görev alta sarar: %s" % hud.quest_rect())
	check(n > 60, "bütün hedefler denendi: %d" % n)
	await _free_maps()

# --- Gizli göstergenin ipucu ve büyük sürü ipucu ---
func _test_hints() -> void:
	_reset()
	HintStore.reset()
	var map := await _new_map()
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	hints.set_process(false)
	hints._queue.clear()
	Weather.set_forecast(Weather.RAIN)
	Settlement.add_morale(-1.0, "Yiyecek yetmedi")
	for d in [1, 2, 3]:
		_day(d)
		check(not hints.queued_hints().has(&"weather") and not hints.queued_hints().has(&"morale") and not hints.queued_hints().has(HintOverlay.HORDE),
				"%d. gün gizli göstergenin ipucu yok: %s" % [d, hints.queued_hints()])
	_day(4)
	check(hints.queued_hints().has(HintOverlay.HORDE) and not hints.queued_hints().has(&"weather"), "4. sabah yarınki büyük sürü söylenir: %s" % [hints.queued_hints()])
	Weather.set_forecast(Weather.RAIN)
	_day(5)
	check(hints.queued_hints().has(&"weather"), "hava göstergesi belirince ipucusu gelir: %s" % [hints.queued_hints()])
	# Sırada beklerken günü geçen duyuru gösterilmez ve görülmüş sayılmaz.
	hints._queue.assign([HintOverlay.HORDE])
	hints._ctx_wait = 0.0
	hints._process(0.1)
	check(hints.current_id() != HintOverlay.HORDE and not HintStore.is_seen(HintOverlay.HORDE), "günü geçen 'yarın' ipucu gösterilmez")
	_day(9)
	check(hints.queued_hints().has(HintOverlay.HORDE), "sonraki büyük dalgada yeniden istenir")
	Settlement.set_morale(Settlement.config.low_threshold - 1.0)
	check(hints.queued_hints().has(&"morale"), "moral kademesi değişince ipucusu gelir")
	await _free_maps()
	HintStore.reset()

## KARARLAR 118: üstte aynı anda tek satır yazı. Sıra: bildirim, ipucu, görev satırı.
func _test_one_line() -> void:
	_reset()
	HintStore.reset()
	var map := await _new_map()
	var hud := _hud(map)
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	hud.set_process(false)
	hints.set_process(false)
	hud._leader().global_position.x = -650.0
	hints._queue.clear()
	hud.tick_notices(1000.0)
	hud._quest_left = hud.quest_show_sec
	hud.refresh_presence()
	check(hud.quest_rect().has_area(), "görev satırı görünür")
	hints.show_hint(&"equipment")
	hints._process(0.01)
	check(hints.is_showing() and not hud.quest_rect().has_area(), "ipucu varken görev satırı bekler")
	check(hints.panel_rect().size.y <= 18.0 and hints.panel_rect().end.x < 590.0, "ipucu tek satır: %s" % hints.panel_rect())
	hud.notify("Deneme")
	hints._process(0.01)
	check(not hints.is_showing() and not hud.quest_rect().has_area() and hud.notice_rect().has_area(), "bildirim gelince ipucu yer verir")
	hud.tick_notices(1000.0)
	hints._process(0.01)
	check(hints.current_id() == &"equipment", "bildirim bitince geri gelir")
	hints._process(hints.show_time)
	hud._process(0.01)
	check(not hints.is_showing() and not hud.quest_rect().has_area(), "ipucunun hemen ardından görev satırı yazılmaz")
	hud._process(hud.line_gap_sec)
	check(hud.quest_rect().has_area(), "biraz sonra döner")
	for lang in ["tr", "en"]:
		TranslationServer.set_locale(lang)
		for h: Array in HintOverlay.HINTS + HintOverlay.CONTEXT_HINTS:
			hints.show_hint(h[0])
			check(hints.panel_rect().size.y <= 18.0 and hints.panel_rect().end.x < 590.0, "%s ipucu tek satıra sığar: '%s' %s" % [lang, hints.current_text(), hints.panel_rect()])
	TranslationServer.set_locale("tr")
	await _free_maps()
	HintStore.reset()

## İlk günlerde değişmeyen hedef arada bir yeniden yazılır, sonra nasıl açılacağı bir kez söylenir; bekleme süresinde
## değişen yönlendirme kaybolmaz, süre dolunca yazılır.
func _test_goal_line() -> void:
	_reset()
	HintStore.reset()
	var map := await _new_map()
	var hud := _hud(map)
	var hints := map.get_node("UI/HintOverlay") as HintOverlay
	hud.set_process(false)
	hints.set_process(false)
	hints._queue.clear()
	hud.tick_notices(1000.0)
	hud.set_hint_on(false)
	var seen := 0.0
	for i in 180:
		hud.tick_notices(1000.0)
		hud._process(0.5)
		if hud.quest_rect().has_area():
			seen += 0.5
	check(seen >= 18.0 and seen <= 45.0, "90 sn bekleyen oyuncu hedefi yeniden görür: %.1f sn" % seen)
	check(hints.queued_hints().has(HintOverlay.GOAL), "satırın nasıl açılacağı söylenir")
	hud.reveal()
	check(HintStore.is_seen(HintOverlay.GOAL) and not hints.queued_hints().has(HintOverlay.GOAL), "oyuncu kendisi açınca ipucu gerekmez")
	_day(12)
	hud.tick_notices(1000.0)
	hud.refresh_quest()
	hud._reveal_left = 0.0
	hud._quest_left = 0.0
	hud._quest_quiet = 15.0
	hud._quest_desc = "Önceki yönlendirme"
	hud.refresh_quest()
	hud._process(2.0)
	check(not hud.quest_rect().has_area(), "bekleme süresinde satır sık sık belirmez")
	for i in 32:
		hud.tick_notices(1000.0)
		hud._process(0.5)
	check(hud.quest_rect().has_area(), "beklerken değişen hedef süre dolunca yazılır")
	await _free_maps()
	HintStore.reset()

## Dünyada kısa ad; kilitli yükseltmede yalnız araştırmanın adı. Tam metin yönetim ekranında. Seçili kaynağın konturu.
func _test_short_titles() -> void:
	_reset()
	var map := await _new_map()
	_build(map, &"headquarters")
	_build(map, &"wood_workshop")
	_build(map, &"watchtower")
	await _frames()
	var by_id := func(id: StringName) -> BuildSite:
		for s in map.get_node("BuildSites").get_children():
			if (s as BuildSite).building_data.id == id and (s as BuildSite).state == BuildSite.State.BUILT:
				return s
		return null
	var wood: BuildSite = by_id.call(&"wood_workshop")
	check(wood.get_short_title() == "Odun Atölyesi Sv.2" and wood.get_short_title(true) == wood.next_level_effect() and wood.next_level_effect().contains("×"),
			"kısa ad, basılı tutunca getiri: '%s' / '%s'" % [wood.get_short_title(), wood.get_short_title(true)])
	check(ManagementMenu.upgrade_row_text(wood).contains(wood.next_level_effect()), "getiri yönetim ekranında: %s" % ManagementMenu.upgrade_row_text(wood))
	var tower: BuildSite = by_id.call(&"watchtower")
	for i in 4:
		if tower.locked_research() != "":
			break
		tower.building.call("set_level", tower.level() + 1) if tower.building.has_method("set_level") else tower.building.set("level", tower.level() + 1)
	check(tower.locked_research() != "" and tower.pay_cost(null).is_empty() and ManagementMenu.upgrade_row_text(tower).contains(tower.locked_research()),
			"kilitli yükseltme: '%s' / '%s'" % [tower.locked_research(), ManagementMenu.upgrade_row_text(tower)])
	var ctx := (map.get_node("UI/TouchControls") as TouchControls).interact_button
	ctx.set_target(tower)
	check(ctx.get_prompt_text() == tower.locked_research() and ctx._lock.visible, "dünyada kilit simgesi ve araştırmanın adı: %s" % ctx.get_prompt_text())
	ctx.set_target(null)
	check(not ctx._lock.visible, "hedef yokken simge yok")
	for p in map.get_node("Regions/Baslangic/Pickups").get_children():
		var v := (p as ResourcePickup).harvest_visual()
		EventBus.interaction_target_changed.emit(p)
		check(v != null and v.is_highlighted(), "seçilen kaynağın konturu: %s" % p.name)
		EventBus.interaction_target_changed.emit(null)
		check(not v.is_highlighted(), "seçim kalkınca söner: %s" % p.name)
	# Taşma alanındaki komşu yığınlar da çevre nesnesidir.
	check((map.get_node("Regions/Kasaba/Pickups/Wood1") as ResourcePickup).source != null, "sınırdaki yığın çevre nesnesi olur")
	await _free_maps()

func run() -> int:
	var old_weather := Weather.config
	await _test_first_days()
	Weather.config = old_weather
	await _test_other_triggers()
	await _test_doctor()
	await _test_doctor_load()
	await _test_save()
	await _test_day_label()
	await _test_notices()
	await _test_management()
	await _test_quest_one_line()
	await _test_goal_line()
	await _test_hints()
	await _test_one_line()
	await _test_short_titles()
	_reset()
	DayNightManager.running = true
	return failures
