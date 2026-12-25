extends Node
## S. Görsel Entegrasyon testleri: sahnelerde VisualComponent ve kare dosyası yolları, durum →
## animasyon eşlemesi (kodla üretilen SpriteFrames), ceset ve kaldırma, bina durumları, inşaat
## karesi, kaliteye göre katman/ışık/parçacık, gece rengi, kare yokken yer tutucu, piksel düzeni.

const ZOMBIE_SCENE := preload("res://scenes/enemies/zombie.tscn")
const UNIT_SCENE := preload("res://scenes/units/unit.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const SITE_SCENE := preload("res://scenes/buildings/build_site.tscn")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	var old_quality := Settings.quality
	Settings.quality = Settings.Quality.HIGH
	_test_scene_contract()
	await _test_placeholder_without_frames()
	await _test_zombie_mapping()
	await _test_unit_mapping()
	await _test_player_mapping()
	await _test_crowd_spread()
	await _test_survivor()
	await _test_building_states()
	await _test_construction()
	_test_quality()
	await _test_quality_nodes()
	await _test_night_color()
	_test_pixel()
	VisualKit.frames_override.clear()
	Fx.set_limit_override(-1)
	Settings.quality = old_quality
	return failures

# --- Yardımcılar ---
func _tex(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)

## anims: {ad: [kare sayısı, fps, döngü]}
func _frames(anims: Dictionary, size := Vector2i(48, 48)) -> SpriteFrames:
	var tex := _tex(size.x, size.y)
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for a in anims:
		var spec: Array = anims[a]
		sf.add_animation(a)
		sf.set_animation_speed(a, float(spec[1]))
		sf.set_animation_loop(a, bool(spec[2]))
		for i in int(spec[0]):
			sf.add_frame(a, tex)
	return sf

func _zombie_frames() -> SpriteFrames:
	return _frames({&"idle": [4, 5, true], &"walk": [6, 6, true], &"run": [6, 14, true],
			&"attack": [6, 10, false], &"hit": [2, 10, false], &"death": [6, 10, false]})

func _unit_frames() -> SpriteFrames:
	return _frames({&"idle": [4, 5, true], &"walk": [6, 10, true], &"work": [6, 8, true],
			&"attack": [6, 12, false], &"defend": [3, 6, true], &"injured": [2, 6, false],
			&"death": [6, 10, false]})

func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame

func _remains_nodes() -> Array:
	var out: Array = []
	for r in get_tree().get_nodes_in_group(&"fx_remains"):
		if not r.is_queued_for_deletion():
			out.append(r)
	return out

func _new_remains(before: Array) -> Array:
	var out: Array = []
	for r in _remains_nodes():
		if not before.has(r):
			out.append(r)
	return out

func _all_freed(nodes: Array) -> bool:
	for n in nodes:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			return false
	return true

func _vc_path(scene_path: String, under := ".") -> String:
	var inst := (load(scene_path) as PackedScene).instantiate()
	var host := inst.get_node_or_null(under)
	var v := VisualComponent.of(host)
	var out := v.frames_path if v else "<yok>"
	inst.free()
	return out

func _has_child(scene_path: String, under: String, child: String) -> bool:
	var inst := (load(scene_path) as PackedScene).instantiate()
	var host := inst.get_node_or_null(under)
	var ok := host != null and host.get_node_or_null(child) != null
	inst.free()
	return ok

# --- 1. Sahne sözleşmesi ---
func _test_scene_contract() -> void:
	var expect := {
		"res://scenes/player/player.tscn": ["characters", "player", ".", "Animator"],
		"res://scenes/units/unit.tscn": ["units", "worker", ".", "Animator"],
		"res://scenes/enemies/zombie.tscn": ["zombies", "walker", ".", "Animator"],
		"res://scenes/world/caches/supply_cache.tscn": ["environment", "supply_cache", ".", "PropVisual"],
		"res://scenes/world/documents/document_pickup.tscn": ["environment", "document", ".", "PropVisual"],
		"res://scenes/story/story_point.tscn": ["environment", "story_point", ".", "PropVisual"],
	}
	for k in ["wood", "metal", "food", "ammo", "medicine", "fuel"]:
		expect["res://scenes/world/pickups/%s_pickup.tscn" % k] = ["environment", "%s_pickup" % k, ".", "PropVisual"]
	for k in ["barricade", "broken_bridge", "checkpoint_gate", "debris", "locked_door"]:
		expect["res://scenes/world/obstacles/%s.tscn" % k] = ["environment", k, "Visual", "PropVisual"]
	var v := "res://scenes/world/vehicle/vehicle.tscn"
	for pair in [["Wreck", "vehicle_wreck"], ["Drive", "vehicle"], ["ReturnPoint", "vehicle"], ["Selector", "vehicle_sign"]]:
		check(_vc_path(v, pair[0]) == VisualKit.frames_path("environment", pair[1]), "araç %s kare yolu" % pair[0])
		check(_has_child(v, pair[0], "PropVisual"), "araç %s PropVisual" % pair[0])
	for path in expect:
		var e: Array = expect[path]
		check(_vc_path(path, e[2]) == VisualKit.frames_path(e[0], e[1]), "%s kare yolu %s" % [path, e[1]])
		check(_has_child(path, e[2], e[3]), "%s sürücüsü %s" % [path, e[3]])
	# Binalar: kare yolu BuildingData.id'ye göre.
	var dir := DirAccess.open("res://data/buildings")
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		var data := load("res://data/buildings/" + f) as BuildingData
		if data == null or data.scene == null:
			continue
		n += 1
		check(_vc_path(data.scene.resource_path) == VisualKit.frames_path("buildings", data.id), "bina %s kare yolu" % data.id)
		check(_has_child(data.scene.resource_path, ".", "BuildingVisual"), "bina %s BuildingVisual" % data.id)
	check(n >= 8, "en az 8 bina sahnesi denetlendi")
	check(_has_child("res://scenes/buildings/build_site.tscn", ".", "SiteVisual"), "inşa noktasında SiteVisual")
	# Tür/rol yolları
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var za := z.get_node("Animator") as CharacterAnimator
	za.body = z
	for id in ["walker", "runner", "brute", "spitter", "denek0"]:
		z.stats = load("res://data/zombies/%s.tres" % id) as ZombieStats
		check(za.expected_frames_path() == VisualKit.frames_path("zombies", id), "zombi %s kare yolu" % id)
	z.free()
	var u := UNIT_SCENE.instantiate() as Unit
	var ua := u.get_node("Animator") as CharacterAnimator
	ua.body = u
	for r in [Const.ROLE_WORKER, Const.ROLE_SOLDIER, Const.ROLE_DOCTOR, Const.ROLE_ENGINEER]:
		u.role = r
		check(ua.expected_frames_path() == VisualKit.frames_path("units", String(r)), "birlik %s kare yolu" % r)
	u.free()

# --- 2. Kare yokken yer tutucu ---
func _test_placeholder_without_frames() -> void:
	# Varlıklar artık üretildi (V1-V3): "dosya yok" durumu override ile (null = dosya yok) taklit edilir.
	for id in ["walker", "runner", "brute", "spitter", "denek0"]:
		VisualKit.frames_override[VisualKit.frames_path("zombies", id)] = null
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	VisualComponent.of(z).frames_path = ""
	add_child(z)
	z.set_physics_process(false)
	await _wait(1)
	var v := VisualComponent.of(z)
	check(v != null and not v.has_frames(), "kare dosyası yok: sprite kurulmaz")
	check((z.get_node("Visual") as CanvasItem).visible, "kare yokken zombi yer tutucusu görünür")
	z.queue_free()
	for id in ["walker", "runner", "brute", "spitter", "denek0"]:
		VisualKit.frames_override.erase(VisualKit.frames_path("zombies", id))
	var wall := (load("res://scenes/buildings/wall.tscn") as PackedScene).instantiate() as Building
	VisualComponent.of(wall).frames_path = ""
	wall.setup(load("res://data/buildings/wall.tres") as BuildingData, null)
	add_child(wall)
	check((wall.get_node("Visual") as CanvasItem).visible and (wall.get_node("Top") as CanvasItem).visible,
			"kare yokken bina yer tutucusu görünür")
	wall.queue_free()
	var wood_path := VisualKit.frames_path("environment", "wood_pickup")
	VisualKit.frames_override[wood_path] = null
	var p := (load("res://scenes/world/pickups/wood_pickup.tscn") as PackedScene).instantiate()
	VisualComponent.of(p).frames_path = ""
	add_child(p)
	check((p.get_node("LogBottom") as CanvasItem).visible, "kare yokken toplanabilir yer tutucusu görünür")
	p.queue_free()
	VisualKit.frames_override.erase(wood_path)
	await _wait(1)

# --- 3. Zombi ---
func _make_zombie(sf: SpriteFrames) -> Zombie:
	var z := ZOMBIE_SCENE.instantiate() as Zombie
	var v := VisualComponent.of(z)
	v.frames = sf
	var a := z.get_node("Animator") as CharacterAnimator
	a.auto_frames = false
	a.corpse_hold = 0.05
	add_child(z)
	z.set_physics_process(false)
	return z

func _test_zombie_mapping() -> void:
	var z := _make_zombie(_zombie_frames())
	var v := VisualComponent.of(z)
	var a := z.get_node("Animator") as CharacterAnimator
	check(v.has_frames() and not (z.get_node("Visual") as CanvasItem).visible, "kare varken zombi yer tutucusu gizli")
	check(is_equal_approx(v.sprite.offset.y, -24.0), "ayak hizası: 48 px karede offset -24")
	z.velocity = Vector2(35, 0)
	a.update_animation()
	check(v.sprite.animation == &"walk", "zombi yürüyünce walk")
	check(not v.sprite.flip_h, "sağa giderken sağa bakar")
	z.velocity = Vector2(-75, 0)
	a.update_animation()
	check(v.sprite.animation == &"run", "hızlı zombi run")
	check(v.sprite.flip_h, "sola giderken sola bakar (face)")
	z.velocity = Vector2.ZERO
	a.update_animation()
	check(v.sprite.animation == &"idle", "duran zombi idle")
	(z.get_node("AttackComponent") as AttackComponent).attacked.emit(self, 5.0)
	a.update_animation()
	check(v.sprite.animation == &"attack", "saldırınca attack")
	await get_tree().create_timer(0.7).timeout
	a.update_animation()
	check(v.sprite.animation == &"idle", "saldırı bitince idle'a döner")
	z.health.take_damage(1.0)
	a.update_animation()
	check(v.sprite.animation == &"hit", "hasar alınca hit")
	var before := _remains_nodes()
	z.health.take_damage(99999.0)
	await _wait(1)
	var corpse := _new_remains(before)
	check(corpse.size() == 1 and corpse[0] is AnimatedSprite2D and corpse[0].animation == &"death",
			"ölünce ceset (death animasyonu) oluşur")
	check(not v.visible, "ölünce asıl sprite gizlenir")
	await get_tree().create_timer(1.6).timeout
	check(not is_instance_valid(z), "ölü zombi düğümü kaldırılır")
	check(_all_freed(corpse), "ceset death + bekleme sonunda kaldırılır")
	# Walker'da run yok: hızlıyken walk'a düşer.
	var z2 := _make_zombie(_frames({&"idle": [4, 5, true], &"walk": [6, 6, true]}))
	var a2 := z2.get_node("Animator") as CharacterAnimator
	z2.velocity = Vector2(80, 0)
	a2.update_animation()
	check(VisualComponent.of(z2).sprite.animation == &"walk", "run yoksa walk'a düşer")
	z2.queue_free()
	await _wait(1)

# --- 4. Birlik ---
func _test_unit_mapping() -> void:
	var worker_sf := _unit_frames()
	var soldier_sf := _unit_frames()
	VisualKit.frames_override[VisualKit.frames_path("units", "worker")] = worker_sf
	VisualKit.frames_override[VisualKit.frames_path("units", "soldier")] = soldier_sf
	VisualKit.frames_override[VisualKit.frames_path("units", "doctor")] = null
	var u := UNIT_SCENE.instantiate() as Unit
	VisualComponent.of(u).frames_path = ""
	var a := u.get_node("Animator") as CharacterAnimator
	a.corpse_hold = 0.05
	add_child(u)
	u.set_physics_process(false)
	var v := VisualComponent.of(u)
	check(v.has_frames() and v.frames == worker_sf, "işçi kare dosyası")
	u.velocity = Vector2(55, 0)
	a.update_animation()
	check(v.sprite.animation == &"walk", "birlik yürüyünce walk")
	u.velocity = Vector2(137, 0)
	a.update_animation()
	check(v.sprite.animation == &"walk", "birlikte run yok: hızlıyken walk")
	u.velocity = Vector2.ZERO
	u.state = Unit.State.WORKING
	a.update_animation()
	check(v.sprite.animation == &"work", "çalışırken work")
	u.state = Unit.State.DEFENDING
	a.update_animation()
	check(v.sprite.animation == &"defend", "savunmada defend")
	u.state = Unit.State.INJURED
	a.update_animation()
	check(v.sprite.animation == &"injured", "yaralıyken injured")
	u.state = Unit.State.IDLE
	a.update_animation()
	check(v.sprite.animation == &"idle", "boşta idle")
	u.set_role(Const.ROLE_SOLDIER)
	a.sync_frames()
	check(v.frames == soldier_sf, "işçi → asker: kare dosyası değişir")
	u.state = Unit.State.FIGHTING
	(u.get_node("AttackComponent") as AttackComponent).attacked.emit(self, 5.0)
	a.update_animation()
	check(v.sprite.animation == &"attack", "asker ateş edince attack")
	u.set_role(Const.ROLE_DOCTOR)
	a.sync_frames()
	check(not v.has_frames() and (u.get_node("Visual") as CanvasItem).visible,
			"kare dosyası olmayan role geçince yer tutucu geri gelir")
	u.set_role(Const.ROLE_WORKER)
	a.sync_frames()
	check(v.has_frames() and not (u.get_node("Visual") as CanvasItem).visible, "işçiye dönünce sprite geri gelir")
	var before := _remains_nodes()
	u.health.take_damage(99999.0)
	await _wait(1)
	var corpse := _new_remains(before)
	check(corpse.size() == 1, "birlik ölünce ceset oluşur")
	await get_tree().create_timer(1.6).timeout
	check(not is_instance_valid(u), "ölü birlik düğümü kaldırılır")
	check(_all_freed(corpse), "birlik cesedi kaldırılır")
	VisualKit.frames_override.clear()

# --- 5. Oyuncu ---
## Sıkışık duran askerin yalnız çizimi açılır; gövdesi, tek duran asker ve köylü yerinde kalır.
func _test_crowd_spread() -> void:
	var list: Array[Unit] = []
	for i in 6:
		var u := UNIT_SCENE.instantiate() as Unit
		u.role = Const.ROLE_WORKER if i == 5 else Const.ROLE_SOLDIER
		u.position = Vector2(500.0 - i * 8.0 if i < 4 else (100.0 if i == 4 else 492.0), 0)
		add_child(u)
		u.process_mode = Node.PROCESS_MODE_DISABLED
		list.append(u)
	var out := CrowdSpread.compute(list, 0.0)
	var xs: Array = list.slice(0, 4).map(func(u: Unit) -> float: return u.position.x + (out[u.get_instance_id()] as Vector2).x)
	check(is_equal_approx(xs[0], 500.0), "en dıştaki asker yerinde: %s" % [xs])
	for i in 3:
		check(xs[i] - xs[i + 1] >= CrowdSpread.GAP - 1.0, "askerler arası en az %d px çizilir: %s" % [int(CrowdSpread.GAP), xs])
		check((out[list[i].get_instance_id()] as Vector2).y != (out[list[i + 1].get_instance_id()] as Vector2).y, "komşu askerler ayrı derinlikte")
	check(out[list[4].get_instance_id()] == Vector2.ZERO, "tek duran asker kaymaz")
	check(not out.has(list[5].get_instance_id()), "köylü sayılmaz")
	check(out == CrowdSpread.compute(list, 0.0), "dizilim kararlı")
	list[1].velocity.x = 60.0
	check(not CrowdSpread.compute(list, 0.0).has(list[1].get_instance_id()), "tek başına yürüyen açılmaz")
	list[5].position.x = 494.0
	list[5].velocity.x = 60.0
	var walk := CrowdSpread.compute(list, 0.0)
	var gap := absf(list[1].position.x + (walk[list[1].get_instance_id()] as Vector2).x - list[5].position.x - (walk[list[5].get_instance_id()] as Vector2).x)
	check(gap >= CrowdSpread.OTHERS_GAP - 1.0, "aynı yöne yan yana yürüyen iki kişi açılır: %.0f" % gap)
	list[5].position.x = 498.0
	var after := CrowdSpread.compute(list, 0.0, NAN, walk)
	check(signf((after[list[5].get_instance_id()] as Vector2).x) == signf((walk[list[5].get_instance_id()] as Vector2).x), "öne geçince yer değiştirmez")
	var led := CrowdSpread.compute(list, 0.0, 500.0)
	check(led[list[0].get_instance_id()].y == 0.0 and CrowdSpread.is_back(list[0]), "liderin üstündeki asker arka sırada")
	list[5].velocity.x = 0.0
	list[5].position.x = 700.0
	check(is_equal_approx(list[2].global_position.x, 484.0), "gerçek konum değişmez")
	list[1].velocity.x = 0.0
	for i in 5:
		list[i].position.x = 300.0
	var piled := CrowdSpread.compute(list, 0.0)
	for o: Vector2 in piled.values():
		check(absf(o.x) <= CrowdSpread.MAX_SHIFT, "yığılan askerde kayma sınırı aşılmaz: %.0f" % o.x)
	var drawn := {}
	for o: Vector2 in piled.values():
		drawn[o.x] = true
	check(drawn.size() == 5, "aynı noktadaki beş asker ayrı ayrı çizilir: %s" % [drawn.keys()])
	for u in list:
		u.free()
	await _wait(1)

func _test_player_mapping() -> void:
	var p := PLAYER_SCENE.instantiate() as Player
	p.use_spawn_marker = false
	var v := VisualComponent.of(p)
	v.frames = _frames({&"idle": [4, 5, true], &"walk": [6, 10, true], &"run": [6, 14, true],
			&"interact": [4, 8, false], &"injured": [2, 6, false], &"death": [6, 10, false]})
	var a := p.get_node("Animator") as CharacterAnimator
	a.auto_frames = false
	add_child(p)
	p.set_physics_process(false)
	p.velocity = Vector2(50, 0)
	a.update_animation()
	check(v.sprite.animation == &"walk", "oyuncu yavaş: walk")
	p.velocity = Vector2(110, 0)
	a.update_animation()
	check(v.sprite.animation == &"walk", "oyuncu tam yürüyüş: walk (A3: koşu ayrı)")
	p.velocity = Vector2(p.speed * p.run_multiplier, 0)
	a.update_animation()
	check(v.sprite.animation == &"run", "oyuncu koşu hızı: run")
	p.velocity = Vector2.ZERO
	p.health.take_damage(1.0)
	a.update_animation()
	check(v.sprite.animation == &"injured", "oyuncu hasar alınca injured")
	var it := Interactable.new()
	add_child(it)
	a._on_target_changed(it)
	it.interact(p)
	a.update_animation()
	check(v.sprite.animation == &"interact", "etkileşimde interact")
	it.queue_free()
	p.health.take_damage(99999.0)
	await _wait(2)
	check(is_instance_valid(p) and v.sprite.animation == &"death", "oyuncu ölünce death, düğüm kalır")
	p.queue_free()
	await _wait(1)

# --- 5b. Hayatta kalan (kurtarılmayı bekleyen) ---
func _test_survivor() -> void:
	var scene := load("res://scenes/units/survivor.tscn") as PackedScene
	check(_vc_path("res://scenes/units/survivor.tscn") == VisualKit.frames_path("units", "worker"), "hayatta kalan kare yolu")
	check(_has_child("res://scenes/units/survivor.tscn", ".", "PropVisual"), "hayatta kalanda PropVisual")
	# Kare yok (override null): yer tutucu görünür.
	var worker_path := VisualKit.frames_path("units", "worker")
	var had_override := VisualKit.frames_override.has(worker_path)
	var old_override: Variant = VisualKit.frames_override.get(worker_path)
	VisualKit.frames_override[worker_path] = null
	var s0 := scene.instantiate()
	var s0v := VisualComponent.of(s0)
	if s0v:
		s0v.frames_path = ""
	add_child(s0)
	check((s0.get_node("Body") as CanvasItem).visible and (s0.get_node("Head") as CanvasItem).visible,
			"kare yokken hayatta kalan yer tutucusu görünür")
	s0.queue_free()
	if had_override:
		VisualKit.frames_override[worker_path] = old_override
	else:
		VisualKit.frames_override.erase(worker_path)
	# Rolüne göre kare dosyası; etkileşim vurgusu (Marker) kalır.
	var doctor_sf := _unit_frames()
	VisualKit.frames_override[VisualKit.frames_path("units", "doctor")] = doctor_sf
	var s1 := scene.instantiate()
	s1.role = Const.ROLE_DOCTOR
	add_child(s1)
	var v := VisualComponent.of(s1)
	check(v.has_frames() and v.frames == doctor_sf, "doktor adayı doktor karesini kullanır")
	check(v.sprite.animation == &"idle", "hayatta kalan idle")
	check(not (s1.get_node("Body") as CanvasItem).visible and not (s1.get_node("Head") as CanvasItem).visible,
			"kare varken gövde yer tutucusu gizli")
	check((s1.get_node("Marker") as CanvasItem).visible, "etkileşim vurgusu görünür kalır")
	s1.set_rescued(true)
	check(not s1.visible, "kurtarılınca mevcut davranış: gizlenir")
	s1.queue_free()
	VisualKit.frames_override.clear()
	await _wait(1)

# --- 6. Binalar ---
func _test_building_states() -> void:
	var data := load("res://data/buildings/wall.tres") as BuildingData
	var sf := _frames({&"idle": [1, 1, false], &"idle_2": [1, 1, false], &"idle_3": [1, 1, false],
			&"damaged": [1, 1, false], &"destroyed": [6, 12, false], &"construction": [4, 1, false]}, Vector2i(16, 48))
	var wall := data.scene.instantiate() as Building
	VisualComponent.of(wall).frames = sf
	wall.setup(data, null)
	add_child(wall)
	var v := VisualComponent.of(wall)
	var bv := wall.get_node("BuildingVisual") as BuildingVisual
	check(v.sprite.animation == &"idle", "bina sağlam: idle")
	check(not (wall.get_node("Visual") as CanvasItem).visible and not (wall.get_node("Top") as CanvasItem).visible,
			"kare varken binanın tüm yer tutucuları gizli")
	wall.level = 2
	bv.refresh()
	check(v.sprite.animation == &"idle_2", "seviye 2: idle_2")
	wall.level = 3
	bv.refresh()
	check(v.sprite.animation == &"idle_3", "seviye 3: idle_3")
	wall.health.set_health(wall.health.max_health * 0.4)
	check(v.sprite.animation == &"damaged", "can %50 altı: damaged")
	wall.health.set_health(wall.health.max_health * 0.9)
	check(v.sprite.animation == &"idle_3", "onarılınca idle'a döner")
	var before := _remains_nodes()
	wall.health.take_damage(999999.0)
	await _wait(1)
	check(not is_instance_valid(wall) or wall.is_queued_for_deletion(), "yıkılan bina hemen kaldırılır")
	var debris := _new_remains(before)
	check(debris.size() == 1 and debris[0] is AnimatedSprite2D and debris[0].animation == &"destroyed",
			"yıkılınca enkaz (destroyed animasyonu) kalır")
	# Kare yokken yer tutucu enkaz.
	var wall2 := data.scene.instantiate() as Building
	VisualComponent.of(wall2).frames_path = ""
	wall2.setup(data, null)
	add_child(wall2)
	var before2 := _remains_nodes()
	wall2.health.take_damage(999999.0)
	await _wait(1)
	var rubble := _new_remains(before2)
	check(rubble.size() == 1 and rubble[0] is Polygon2D, "kare yokken yer tutucu enkaz")
	# Kulede gece ışığı.
	var tdata := load("res://data/buildings/watchtower.tres") as BuildingData
	var tower := tdata.scene.instantiate() as Building
	tower.setup(tdata, null)
	add_child(tower)
	var lights := 0
	for c in tower.get_node("BuildingVisual").get_children():
		if c is NightLight:
			lights += 1
	check(lights >= 1, "gözetleme kulesinde gece ışığı")
	tower.queue_free()
	await _wait(1)

# --- 7. İnşaat ---
func _test_construction() -> void:
	var data := load("res://data/buildings/storage.tres") as BuildingData
	var sf := _frames({&"construction": [4, 1, false], &"idle": [1, 1, false]}, Vector2i(64, 56))
	VisualKit.frames_override[VisualKit.frames_path("buildings", data.id)] = sf
	var site := SITE_SCENE.instantiate() as BuildSite
	site.building_data = data
	site.site_id = "test_gorsel_site"
	add_child(site)
	var v := VisualComponent.of(site)
	var sv := site.get_node("SiteVisual") as BuildSiteVisual
	sv.refresh()
	check(v.visible and v.sprite.frame == 0, "boş inşa noktası kaba inşaat (iskele karesi) olarak görünür")
	sv.ghost_when_empty = false
	sv.refresh()
	check(not v.visible, "kaba inşaat kapalıyken boş noktada görsel gizli")
	sv.ghost_when_empty = true
	check((site.get_node("Marker") as CanvasItem).visible, "boş noktada işaret görünür")
	site.load_save_data({"state": BuildSite.State.BUILDING, "work_done": 0.0})
	sv.refresh()
	check(v.visible and v.sprite.animation == &"construction" and v.sprite.frame == 0, "inşaat başında 1. kare")
	site.job.work_done = site.job.work_required * 0.5
	sv.refresh()
	check(v.sprite.frame == 2, "inşaat %50: 3. kare")
	site.job.work_done = site.job.work_required * 0.99
	sv.refresh()
	check(v.sprite.frame == 3, "inşaat sonu: son kare")
	check(not v.sprite.is_playing(), "inşaat karesi ilerlemeye göre durur")
	site._clear()
	sv.refresh()
	check(v.visible and v.sprite.frame == 0, "iptalde nokta yeniden kaba inşaata döner")
	site.revealed = false
	sv.refresh()
	check(not v.visible, "açılmamış noktada görsel gizli")
	site.queue_free()
	VisualKit.frames_override.clear()
	await _wait(1)

# --- 8. Kalite ---
func _test_quality() -> void:
	check(VisualKit.parallax_layers(3, Settings.Quality.LOW) == 1, "düşük: 1 katman")
	check(VisualKit.parallax_layers(3, Settings.Quality.MEDIUM) == 2, "orta: 2 katman")
	check(VisualKit.parallax_layers(4, Settings.Quality.HIGH) == 4, "yüksek: tüm katmanlar")
	check(not VisualKit.lights_enabled(Settings.Quality.LOW), "düşük: ışık kapalı")
	check(VisualKit.lights_enabled(Settings.Quality.MEDIUM) and not VisualKit.light_shadows(Settings.Quality.MEDIUM),
			"orta: ışık açık, gölgesiz")
	check(VisualKit.light_shadows(Settings.Quality.HIGH), "yüksek: gölge açık")
	check(VisualKit.particle_scale(Settings.Quality.LOW) < VisualKit.particle_scale(Settings.Quality.MEDIUM)
			and VisualKit.particle_scale(Settings.Quality.MEDIUM) < VisualKit.particle_scale(Settings.Quality.HIGH),
			"parçacık sayısı kaliteyle artar")

func _test_quality_nodes() -> void:
	var host := Node2D.new()
	add_child(host)
	Fx.set_limit_override(100)
	Settings.quality = Settings.Quality.HIGH
	var hi := Fx.spawn(host, &"dust", Vector2.ZERO)
	Settings.quality = Settings.Quality.LOW
	var lo := Fx.spawn(host, &"dust", Vector2.ZERO)
	check(hi != null and lo != null and lo.amount < hi.amount, "düşük kalitede daha az parçacık")
	check(hi.amount <= 32, "efekt başına ≤ 32 parçacık")
	Fx.set_limit_override(-1)
	for e in get_tree().get_nodes_in_group(Fx.GROUP_ACTIVE):
		e.free()
	var made := 0
	for i in 6:
		if Fx.spawn(host, &"blood", Vector2.ZERO) != null:
			made += 1
	check(made == Fx.max_active(), "aynı anda en çok %d parçacık efekti (düşük)" % Fx.max_active())
	for e in get_tree().get_nodes_in_group(Fx.GROUP_ACTIVE):
		e.free()
	check(Fx.muzzle_flash(host, Vector2.ZERO, -1.0) != null, "namlu ışığı oluşur")
	# Işık kaliteye uyar.
	var l := NightLight.create(Color.WHITE, 64.0)
	host.add_child(l)
	l.set_darkness(1.0)
	Settings.quality = Settings.Quality.LOW
	l.apply_quality()
	check(not l.enabled, "düşük kalitede ışık kapalı")
	Settings.quality = Settings.Quality.MEDIUM
	l.set_darkness(1.0)
	l.apply_quality()
	check(l.enabled and not l.shadow_enabled, "orta kalitede ışık gölgesiz")
	Settings.quality = Settings.Quality.HIGH
	l.apply_quality()
	check(l.enabled and l.shadow_enabled, "yüksek kalitede gölgeli")
	l.set_darkness(0.0)
	check(not l.enabled, "gündüz ışık sönük")
	# Parallax katmanları kaliteye uyar.
	var region := (load("res://scenes/world/regions/orman.tscn") as PackedScene).instantiate()
	var bg := region.get_node("Background") as RegionBackground
	bg.ambience = null  # Ortamı olmayan bölgenin üç katmanlı yolu sınanır; ortamlı yol test_ortam*.gd'de.
	add_child(region)
	check(bg.texture_region_id() == "orman", "arka plan doku klasörü bölge kimliği")
	check(RegionBackground.texture_path("orman", 1) == "res://assets/environment/orman/layer_1.png", "katman dosya yolu")
	check(bg.uses_textures(), "orman dokuları (V3) yüklü: dokular çiziliyor")
	Settings.quality = Settings.Quality.LOW
	check(bg.visible_layer_count() == 1, "düşük: 1 parallax katmanı")
	Settings.quality = Settings.Quality.MEDIUM
	check(bg.visible_layer_count() == 2, "orta: 2 parallax katmanı")
	Settings.quality = Settings.Quality.HIGH
	check(bg.visible_layer_count() == 3 and bg.layer_count() == 3, "yüksek: tüm katmanlar")
	region.queue_free()
	host.queue_free()
	await _wait(1)

# --- 9. Gece rengi ---
func _test_night_color() -> void:
	var night := Color("#5f73b5")
	check(DayNightVisual.color_at(0.0).is_equal_approx(night), "gece yarısı gece rengi")
	check(DayNightVisual.color_at(12.0).is_equal_approx(Color.WHITE), "öğlen beyaz")
	check(DayNightVisual.color_at(19.2).is_equal_approx(Color("#ffc9a0")), "akşam rengi")
	check(DayNightVisual.color_at(6.0).is_equal_approx(Color("#c8d2e8")), "şafak rengi")
	check(is_equal_approx(DayNightVisual.darkness_of(night), 1.0) and DayNightVisual.darkness_of(Color.WHITE) < 0.01,
			"karanlık düzeyi: gece 1, gündüz 0")
	var dn := DayNightVisual.new()
	var lifted := dn.adjust_for_quality(night, Settings.Quality.LOW)
	check(lifted.get_luminance() > night.get_luminance(), "düşük kalitede gece daha açık (ışık yok)")
	check(dn.adjust_for_quality(night, Settings.Quality.HIGH).is_equal_approx(night), "yüksek kalitede gece rengi aynen")
	# Sahnede: CanvasModulate gece rengini alır, ışıklar yanar.
	var host := Node2D.new()
	var cm := CanvasModulate.new()
	cm.name = "CanvasModulate"
	host.add_child(cm)
	var holder := Node.new()
	holder.name = "Visuals"
	host.add_child(holder)
	dn.name = "DayNight"
	holder.add_child(dn)
	var l := NightLight.create(Color.WHITE, 64.0)
	host.add_child(l)
	var old_phase := DayNightManager.phase
	var old_time := DayNightManager.phase_time
	var old_running := DayNightManager.running
	DayNightManager.running = false
	DayNightManager.phase = DayNightManager.Phase.NIGHT
	DayNightManager.phase_time = DayNightManager.night_length * 0.5
	add_child(host)
	await _wait(2)
	check(cm.color.is_equal_approx(night), "gece CanvasModulate gece rengi")
	check(l.enabled and l.energy > 0.5, "gece ışık yanar")
	DayNightManager.phase = DayNightManager.Phase.DAY
	DayNightManager.phase_time = DayNightManager.day_length * 0.5
	await _wait(2)
	check(cm.color.is_equal_approx(Color.WHITE), "gündüz CanvasModulate beyaz")
	check(not l.enabled, "gündüz ışık kapalı")
	DayNightManager.phase = old_phase
	DayNightManager.phase_time = old_time
	DayNightManager.running = old_running
	host.queue_free()
	await _wait(1)

# --- 10. Piksel düzeni ---
func _test_pixel() -> void:
	check(bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", false)),
			"çizimde konumlar tam piksele yuvarlanır")
	check(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)) == 0,
			"varsayılan doku filtresi nearest")
	var host := Node2D.new()
	var v := VisualComponent.new()
	host.add_child(v)
	VisualKit.apply_frames(v, _frames({&"idle": [1, 1, true]}, Vector2i(64, 64)))
	check(v.sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "sprite nearest filtre")
	check(is_equal_approx(v.sprite.offset.y, -32.0), "64 px karede ayak hizası -32")
	host.free()
