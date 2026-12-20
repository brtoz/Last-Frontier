extends Node
## H (Dünya ve Bölgeler) testleri: engeller, depolar, bölge içerikleri, kayıt.

const DEBRIS := preload("res://scenes/world/obstacles/debris.tscn")
const BRIDGE := preload("res://scenes/world/obstacles/broken_bridge.tscn")
const CACHE := preload("res://scenes/world/caches/supply_cache.tscn")
const REGION_SCENES := {
	&"baslangic": "res://scenes/world/regions/baslangic.tscn",
	&"orman": "res://scenes/world/regions/orman.tscn",
	&"kasaba": "res://scenes/world/regions/kasaba.tscn",
	&"askeri": "res://scenes/world/regions/askeri.tscn",
}
const MAP := "res://scenes/world/test_map.tscn"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	RegionManager.reset()
	JobBoard.reset()
	ResourceManager.reset()
	await _test_blocking()
	_test_cost_and_job()
	_test_cancel_and_auto()
	_test_obstacle_save()
	_test_cache()
	await _test_region_contents()
	await _test_map()
	RegionManager.reset()
	JobBoard.reset()
	ResourceManager.reset()
	return failures

func _region(id: StringName, x: float, w: float, open: bool) -> Region:
	var r := Region.new()
	r.id = id
	r.width = w
	r.unlocked_by_default = open
	r.position = Vector2(x, 0)
	add_child(r)
	return r

func _body(mask: int, x: float) -> CharacterBody2D:
	var b := CharacterBody2D.new()
	b.collision_layer = 0
	b.collision_mask = mask
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 30)
	cs.shape = shape
	b.add_child(cs)
	b.position = Vector2(x, -20)
	add_child(b)
	return b

## Gövdeyi sola yürütür (yerçekimi yok).
func _walk_left(b: CharacterBody2D, steps: int) -> void:
	for i in steps:
		b.move_and_collide(Vector2(-6, 0))

func _mask_of(scene_path: String) -> int:
	var n := (load(scene_path) as PackedScene).instantiate() as CollisionObject2D
	var m := n.collision_mask
	n.free()
	return m

# --- 1. Engel oyuncuyu ve birliği durdurur, zombiyi geçirir ---
func _test_blocking() -> void:
	var player_mask := _mask_of("res://scenes/player/player.tscn")
	var zombie_mask := _mask_of("res://scenes/enemies/zombie.tscn")
	var obstacle_bit := Const.layer_bit(Const.LAYER_OBSTACLES)
	check(player_mask & obstacle_bit != 0, "oyuncu maskesinde engel katmanı var")
	check(zombie_mask & obstacle_bit == 0, "zombi maskesinde engel katmanı yok")
	# Unit maskesini betik _ready'de kurar.
	var unit := (load("res://scenes/units/unit.tscn") as PackedScene).instantiate() as Unit
	add_child(unit)
	check(unit.collision_mask & obstacle_bit != 0, "birlik maskesinde engel katmanı var")
	unit.free()

	var region := _region(&"h_test_block", -2000, 1000, false)
	var obs := DEBRIS.instantiate() as RegionObstacle
	obs.region_id = &"h_test_block"
	obs.position = Vector2(0, 0)
	add_child(obs)
	check(obs.is_in_group(Const.GROUP_OBSTACLES), "obstacles grubunda")
	check(obs.is_in_group(Const.GROUP_INTERACTABLES), "interactables grubunda")
	var blocker := obs.get_node("Blocker") as StaticBody2D
	check(blocker.collision_layer == obstacle_bit, "engel gövdesi katman 7")
	var player_body := _body(player_mask, 120.0)
	var zombie_body := _body(zombie_mask, 120.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_walk_left(player_body, 60)
	_walk_left(zombie_body, 60)
	check(player_body.position.x > 0.0, "oyuncu engelde durdu (x=%.1f)" % player_body.position.x)
	check(zombie_body.position.x < -100.0, "zombi engelden geçti (x=%.1f)" % zombie_body.position.x)
	# Temizlenince oyuncu geçer.
	ResourceManager.add(Const.RES_WOOD, 100)
	obs.interact(null)
	obs.job.add_work(obs.job.work_required)
	check(obs.is_cleared(), "engel temizlendi")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_walk_left(player_body, 60)
	check(player_body.position.x < -100.0, "temizlenince oyuncu geçer (x=%.1f)" % player_body.position.x)
	for n in [player_body, zombie_body, obs, region]:
		n.free()
	ResourceManager.reset()
	JobBoard.reset()

# --- 2. Maliyet ve iş akışı ---
func _test_cost_and_job() -> void:
	var region := _region(&"h_test_job", 2000, 1000, false)
	var obs := BRIDGE.instantiate() as RegionObstacle
	obs.region_id = &"h_test_job"
	obs.position = Vector2(1500, 0)
	add_child(obs)
	var cleared := [0]
	var on_cleared := func(o: Node) -> void:
		if o == obs:
			cleared[0] += 1
	EventBus.obstacle_cleared.connect(on_cleared)

	# Kaynak yetersiz: ödeme yok, iş yok.
	for t in Const.ALL_RESOURCES:
		ResourceManager.load_save_data({String(t): 0})
	check(obs.can_interact(null), "yetersiz kaynakta da etkileşilebilir (prompt eksiği söyler)")
	check(obs.get_prompt().contains("eksik"), "prompt eksik kaynağı söyler: %s" % obs.get_prompt())
	obs.interact(null)
	check(obs.state == RegionObstacle.State.INTACT and obs.job == null, "yetersiz kaynakta iş açılmaz")
	check(JobBoard.open_jobs().is_empty(), "panoda iş yok")

	# Yeterli kaynak: maliyet ödenir, CLEAR işi ilan edilir.
	ResourceManager.add(Const.RES_WOOD, 25)
	ResourceManager.add(Const.RES_METAL, 12)
	obs.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 5 and ResourceManager.get_amount(Const.RES_METAL) == 2, "köprü maliyeti ödendi (20 odun, 10 metal)")
	check(obs.state == RegionObstacle.State.CLEARING and obs.job != null, "iş başladı")
	check(obs.job.type == Job.Type.CLEAR, "iş türü CLEAR")
	check(JobBoard.open_jobs().has(obs.job), "iş panoda")
	check(obs.job.target == obs.get_work_point(), "işin hedefi çalışma noktası")
	check(obs.get_work_point().global_position.x < obs.global_position.x, "çalışma noktası yerleşim (sol) tarafında")
	check(not obs.can_interact(null), "çalışılırken yeniden etkileşilmez")
	obs.interact(null)
	check(ResourceManager.get_amount(Const.RES_WOOD) == 5, "ikinci etkileşimde ikinci ödeme yok")
	check(not RegionManager.is_unlocked(&"h_test_job"), "iş bitmeden bölge kilitli")

	obs.job.add_work(obs.work_required * 0.5)
	check(obs.state == RegionObstacle.State.CLEARING, "yarım iş temizlemez")
	var j := obs.job
	j.add_work(obs.work_required)
	check(obs.is_cleared() and obs.job == null, "iş bitince engel kalkar")
	check(RegionManager.is_unlocked(&"h_test_job"), "RegionManager.is_unlocked true")
	check(cleared[0] == 1, "obstacle_cleared bir kez yayıldı")
	check(not (obs.get_node("Visual") as Node2D).visible, "temizlenen engel gizli")
	check(not JobBoard.open_jobs().has(j), "biten iş panodan kalktı")
	EventBus.obstacle_cleared.disconnect(on_cleared)
	obs.free()
	region.free()
	ResourceManager.reset()
	JobBoard.reset()

func _test_cancel_and_auto() -> void:
	var region := _region(&"h_test_auto", -3000, 500, false)
	var obs := DEBRIS.instantiate() as RegionObstacle
	obs.region_id = &"h_test_auto"
	obs.position = Vector2(-1000, 0)
	add_child(obs)
	ResourceManager.add(Const.RES_WOOD, 50)
	check(obs.get_prompt().begins_with("Temizle"), "enkaz prompt'u: %s" % obs.get_prompt())
	var before := ResourceManager.get_amount(Const.RES_WOOD)
	obs.interact(null)
	check(obs.get_work_point().global_position.x > obs.global_position.x, "sol engelde çalışma noktası sağda")
	JobBoard.cancel(obs.job)
	check(obs.state == RegionObstacle.State.INTACT and ResourceManager.get_amount(Const.RES_WOOD) == before, "iptal: maliyet iade, engel yerinde")
	# debug_auto_clear: sahipsiz iş kendiliğinden ilerler.
	obs.debug_auto_clear = true
	obs.debug_clear_speed = 1.0
	obs.interact(null)
	obs._process(obs.work_required * 0.5)
	check(obs.job != null and is_equal_approx(obs.job.work_done, obs.work_required * 0.5), "otomatik temizleme ilerler")
	obs.job.worker = self
	obs._process(obs.work_required)
	check(obs.state == RegionObstacle.State.CLEARING, "iş sahipliyse otomatik ilerlemez")
	obs.job.worker = null
	obs._process(obs.work_required)
	check(obs.is_cleared() and RegionManager.is_unlocked(&"h_test_auto"), "otomatik temizleme bölgeyi açar")
	obs.free()
	region.free()
	ResourceManager.reset()
	JobBoard.reset()

# --- Kayıt gidiş-dönüşü (engel) ---
func _roundtrip(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d)) as Dictionary

func _test_obstacle_save() -> void:
	RegionManager.reset()
	var region := _region(&"h_test_save", 3000, 500, false)
	var a := DEBRIS.instantiate() as RegionObstacle
	a.region_id = &"h_test_save"
	a.obstacle_id = "test_enkaz"
	add_child(a)
	check(a.get_save_id() == "obstacle:test_enkaz", "kayıt kimliği")
	check(a.is_in_group(Const.GROUP_SAVEABLE), "saveable grubunda")
	ResourceManager.add(Const.RES_WOOD, 50)
	a.interact(null)
	a.job.add_work(3.5)
	var d := _roundtrip(a.get_save_data())
	a.free()
	JobBoard.reset()

	var b := DEBRIS.instantiate() as RegionObstacle
	b.region_id = &"h_test_save"
	add_child(b)
	b.load_save_data(d)
	check(b.state == RegionObstacle.State.CLEARING and b.job != null, "yüklenince iş sürüyor")
	check(b.job != null and is_equal_approx(b.job.work_done, 3.5), "iş ilerlemesi geri geldi")
	check(JobBoard.open_jobs().size() == 1, "yüklemede tek iş ilan edildi")
	b.load_save_data(d)
	check(JobBoard.open_jobs().size() == 1, "ikinci yükleme işi çoğaltmaz")
	b.job.add_work(100.0)
	var d2 := _roundtrip(b.get_save_data())
	b.free()
	region.free()
	RegionManager.reset()
	JobBoard.reset()

	var region2 := _region(&"h_test_save", 3000, 500, false)
	var c := DEBRIS.instantiate() as RegionObstacle
	c.region_id = &"h_test_save"
	add_child(c)
	check(not RegionManager.is_unlocked(&"h_test_save"), "yeni oyunda kilitli")
	c.load_save_data(d2)
	check(c.is_cleared(), "temizlenmiş engel geri geldi")
	check(RegionManager.is_unlocked(&"h_test_save"), "yüklenen temiz engel bölgeyi açık tutar")
	check(not c.can_interact(null), "temizlenmiş engel etkileşime kapalı")
	c.load_save_data({"state": RegionObstacle.State.INTACT})
	check(c.state == RegionObstacle.State.INTACT and (c.get_node("Visual") as Node2D).visible, "INTACT kaydı engeli geri koyar")
	c.free()
	region2.free()
	RegionManager.reset()
	ResourceManager.reset()

# --- 3. Terk edilmiş depolar ---
func _test_cache() -> void:
	ResourceManager.reset()
	var region := _region(&"askeri", 5000, 1000, true)
	var cache := CACHE.instantiate() as SupplyCache
	cache.contents = {"ammo": 8, "metal": 4}
	cache.cache_id = "test_depo"
	cache.position = Vector2(5500, 0)
	add_child(cache)
	var mult := RegionData.for_id(&"askeri").resource_multiplier
	var ammo0 := ResourceManager.get_amount(Const.RES_AMMO)
	var metal0 := ResourceManager.get_amount(Const.RES_METAL)
	var got := [{}]
	var on_open := func(c: Node, loot: Dictionary) -> void:
		if c == cache:
			got[0] = loot
	EventBus.cache_opened.connect(on_open)
	check(cache.can_interact(null) and cache.get_prompt().begins_with("Ara"), "kapalı depo aranabilir")
	cache.interact(null)
	var ammo_exp := roundi(8.0 * mult)
	check(ResourceManager.get_amount(Const.RES_AMMO) == ammo0 + ammo_exp, "depo mühimmat verdi (bölge çarpanıyla %d)" % ammo_exp)
	check(ResourceManager.get_amount(Const.RES_METAL) == metal0 + roundi(4.0 * mult), "depo metal verdi")
	check(int(got[0].get(Const.RES_AMMO, 0)) == ammo_exp, "cache_opened yağma bilgisiyle yayıldı")
	check(cache.opened and not cache.can_interact(null), "depo bir kez aranır")
	cache.interact(null)
	check(ResourceManager.get_amount(Const.RES_AMMO) == ammo0 + ammo_exp, "ikinci aramada kaynak yok")
	EventBus.cache_opened.disconnect(on_open)
	var d := _roundtrip(cache.get_save_data())
	check(cache.get_save_id() == "cache:test_depo" and cache.is_in_group(Const.GROUP_SAVEABLE), "depo kayıt kimliği")
	cache.free()
	var cache2 := CACHE.instantiate() as SupplyCache
	cache2.contents = {"ammo": 8}
	cache2.position = Vector2(5500, 0)
	add_child(cache2)
	cache2.load_save_data(d)
	check(cache2.opened and not cache2.can_interact(null), "aranmış depo kayıttan geri geldi")
	var before := ResourceManager.get_amount(Const.RES_AMMO)
	cache2.interact(null)
	check(ResourceManager.get_amount(Const.RES_AMMO) == before, "yüklenen boş depo kaynak vermez")
	cache2.load_save_data({"opened": false})
	check(cache2.can_interact(null), "kapalı kayıt depoyu yeniden doldurur")
	# Depo kapasitesi doluyken bildirilen miktar gerçekten eklenendir.
	ResourceManager.set_capacity(Const.RES_AMMO, ResourceManager.get_amount(Const.RES_AMMO) + 3)
	var capped := [{}]
	var on_capped := func(c: Node, loot: Dictionary) -> void:
		if c == cache2:
			capped[0] = loot
	EventBus.cache_opened.connect(on_capped)
	cache2.interact(null)
	EventBus.cache_opened.disconnect(on_capped)
	check(int(capped[0].get(Const.RES_AMMO, -1)) == 3, "kapasite kesince cache_opened eklenen miktarı bildirir (%s)" % [capped[0]])
	check(ResourceManager.get_amount(Const.RES_AMMO) == ResourceManager.get_capacity(Const.RES_AMMO), "stok kapasitede")
	ResourceManager.set_capacity(Const.RES_AMMO, -1)
	cache2.free()
	region.free()
	ResourceManager.reset()

# --- 4. Bölge içerikleri ---
func _survivors(r: Node) -> Array[Survivor]:
	var out: Array[Survivor] = []
	for c in r.get_node("Survivors").get_children():
		if c is Survivor:
			out.append(c)
	return out

func _pickup_types(r: Node) -> Dictionary:
	var out := {}
	for c in r.get_node("Pickups").get_children():
		if c is ResourcePickup:
			out[StringName(c.resource_type)] = int(out.get(StringName(c.resource_type), 0)) + 1
	return out

func _test_region_contents() -> void:
	for id: StringName in REGION_SCENES:
		var data := RegionData.for_id(id)
		check(data != null and data.id == id, "bölge verisi var: %s" % id)
		var r := (load(REGION_SCENES[id]) as PackedScene).instantiate() as Region
		check(r.id == id, "sahne kimliği %s" % id)
		check(r.get_node("Background") is RegionBackground, "%s arka planı" % id)
		r.free()
	check(RegionData.for_id(&"askeri").danger_level > RegionData.for_id(&"kasaba").danger_level, "Askerî Kasaba'dan tehlikeli")
	check(RegionData.for_id(&"askeri").resource_multiplier > RegionData.for_id(&"baslangic").resource_multiplier, "uzak bölge daha bol")
	check(RegionData.for_id(&"yok") == null, "bilinmeyen bölge verisi null")

	var orman := (load(REGION_SCENES[&"orman"]) as PackedScene).instantiate() as Region
	var kasaba := (load(REGION_SCENES[&"kasaba"]) as PackedScene).instantiate() as Region
	var askeri := (load(REGION_SCENES[&"askeri"]) as PackedScene).instantiate() as Region
	# Hayatta kalanlar ve roller
	var roles := func(r: Region) -> Array:
		return _survivors(r).map(func(s: Survivor) -> StringName: return s.role)
	check((roles.call(kasaba) as Array).has(Const.ROLE_DOCTOR), "Kasaba'da doktor adayı")
	check((roles.call(askeri) as Array).has(Const.ROLE_ENGINEER), "Askerî'de mühendis adayı")
	for r: Region in [orman, kasaba, askeri]:
		check((roles.call(r) as Array).count(Const.ROLE_WORKER) >= 2, "%s bölgesinde birkaç işçi" % r.id)
	# Kaynak dağılımı (PLAN-ASAMA5 tablosu)
	var ot := _pickup_types(orman)
	check(ot.has(Const.RES_WOOD) and ot.has(Const.RES_FOOD), "Orman: odun ve yiyecek")
	check(int(ot.get(Const.RES_WOOD, 0)) + int(ot.get(Const.RES_FOOD, 0)) > int(ot.get(Const.RES_METAL, 0)) * 4, "Orman'da odun/yiyecek ağırlıklı")
	var kt := _pickup_types(kasaba)
	check(kt.has(Const.RES_FOOD) and kt.has(Const.RES_METAL) and kt.has(Const.RES_MEDICINE), "Kasaba: yiyecek, metal, ilaç")
	var at := _pickup_types(askeri)
	check(at.has(Const.RES_AMMO) and at.has(Const.RES_FUEL) and at.has(Const.RES_METAL), "Askerî: mühimmat, yakıt, metal")
	for r: Region in [orman, kasaba, askeri]:
		check(r.get_node("Caches").get_child_count() >= 1, "%s bölgesinde terk edilmiş depo" % r.id)
	# Engeller: kilitli bölgeyi açar, sınırda durur.
	var debris := orman.get_node("Obstacles").get_child(0) as RegionObstacle
	check(debris != null and debris.region_id == &"orman", "Orman engeli Orman'ı açar")
	check(debris != null and absf(orman.position.x + debris.position.x - orman.width - orman.position.x) < 64.0, "enkaz Orman'ın yerleşim tarafı sınırında")
	var bridge := askeri.get_node("Obstacles").get_child(0) as RegionObstacle
	check(bridge != null and bridge.region_id == &"askeri", "köprü Askerî'yi açar")
	check(bridge != null and bridge.position.x < 64.0, "köprü Askerî'nin başında")
	check(bridge != null and debris != null and bridge.work_required > debris.work_required, "köprü daha çok iş")
	check(bridge != null and bridge.cost.has(&"metal") and debris != null and debris.cost.has(&"wood"), "köprü odun+metal, enkaz odun")
	check(debris != null and not debris.debug_auto_clear and bridge != null and not bridge.debug_auto_clear, "test haritasında debug_auto_clear kapalı (işçiler CLEAR alır)")
	# Bölge çarpanı uzak bölgedeki toplanabilirlere uygulanır.
	var base_amount := ((load("res://scenes/world/pickups/wood_pickup.tscn") as PackedScene).instantiate() as ResourcePickup)
	var orman_wood := orman.get_node("Pickups/Wood1") as ResourcePickup
	var raw := orman_wood.amount
	base_amount.free()
	orman.position = Vector2(-4000, 0)
	add_child(orman)
	check(orman_wood.amount == maxi(1, roundi(raw * RegionData.for_id(&"orman").resource_multiplier)), "Orman çarpanı uygulandı (%d → %d)" % [raw, orman_wood.amount])
	check(not orman.is_unlocked, "Orman kilitli başlar")
	var bg := orman.get_node("Background") as RegionBackground
	check(bg.layer_count() == 3, "arka plan 3 parallax katmanı")
	bg.queue_redraw()
	await get_tree().process_frame
	orman.free()
	kasaba.free()
	askeri.free()

# --- Test haritası bütünlüğü ---
func _test_map() -> void:
	RegionManager.reset()
	ResourceManager.reset()
	var m: Node = (load(MAP) as PackedScene).instantiate()
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	# Kayıt kimlikleri benzersiz.
	var ids := {}
	var dup := []
	for n in get_tree().get_nodes_in_group(Const.GROUP_SAVEABLE):
		if not n.has_method("get_save_id") or not m.is_ancestor_of(n):
			continue
		var id: String = n.get_save_id()
		if ids.has(id):
			dup.append(id)
		ids[id] = true
	check(dup.is_empty(), "kayıt kimlikleri benzersiz %s" % [dup])
	var sids := {}
	var sdup := []
	for s in Survivor.all(get_tree()):
		if not m.is_ancestor_of(s):
			continue
		if sids.has(s.get_survivor_id()):
			sdup.append(s.get_survivor_id())
		sids[s.get_survivor_id()] = true
	check(sdup.is_empty(), "survivor_id benzersiz %s" % [sdup])
	check(ids.has("obstacle:orman_enkaz") and ids.has("obstacle:askeri_kopru"), "iki engel haritada")
	check(not RegionManager.is_unlocked(&"orman") and not RegionManager.is_unlocked(&"askeri"), "Orman ve Askerî kilitli")
	check(RegionManager.is_unlocked(&"kasaba"), "Kasaba açık")
	# Başlangıç bölgesinde ilk dakikalara yetecek odun/metal (|x| < 1000).
	var wood := ResourceManager.get_amount(Const.RES_WOOD)
	var metal := ResourceManager.get_amount(Const.RES_METAL)
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		var p := n as ResourcePickup
		if p == null or not m.is_ancestor_of(p) or absf(p.global_position.x) >= 1000.0:
			continue
		if p.resource_type == "wood":
			wood += p.amount * p.uses
		elif p.resource_type == "metal":
			metal += p.amount * p.uses
	var debris := m.get_node("Regions/Orman/Obstacles/orman_enkaz") as RegionObstacle
	check(wood >= 6 * 2 + int(debris.cost.get(&"wood", 0)), "Başlangıç'ta iki duvar ve enkaz için odun var (%d)" % wood)
	check(metal >= 4, "Başlangıç'ta biraz metal var (%d)" % metal)
	# Haritadaki bütün kaynak noktaları ve hayatta kalanlar bölge sahnelerinde.
	check(m.get_node("Pickups").get_child_count() == 0, "genel Pickups boş")
	for u in m.get_node("Units").get_children():
		check(not u is Survivor, "genel Units'te hayatta kalan yok: %s" % u.name)
	for n in get_tree().get_nodes_in_group(Const.GROUP_INTERACTABLES):
		if (n is ResourcePickup or n is Survivor) and m.is_ancestor_of(n):
			var r := RegionManager.region_at((n as Node2D).global_position.x)
			check(r != null and r.is_ancestor_of(n), "%s kendi bölgesinin sahnesinde" % n.name)
	check(m.get_node_or_null("Regions/Baslangic/Pickups/WoodL1") is ResourcePickup, "WoodL1 Başlangıç'ta")
	check(m.get_node_or_null("Regions/Baslangic/Survivors/SurvivorL1") is Survivor, "SurvivorL1 Başlangıç'ta")
	check(m.get_node_or_null("Regions/Orman/Survivors/SurvivorL2") is Survivor, "SurvivorL2 Orman'da")
	m.free()
	await get_tree().process_frame
	RegionManager.reset()
	JobBoard.reset()
	ResourceManager.reset()
