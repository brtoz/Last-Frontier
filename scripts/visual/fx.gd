class_name Fx
## Görsel efektler (S, GDD 13.2, Art Bible 9): namlu ışığı, kan, toz, kıvılcım, Spitter tükürüğü,
## Denek 0 kükremesi; ölüm sonrası ceset ve bina enkazı.
## Parçacıklar `CPUParticles2D` (gl_compatibility ve düşük donanım için güvenli). Sayı kaliteye bağlı
## (`VisualKit.particle_scale`); aynı anda en çok `max_active()` parçacık efekti (Art Bible 9: ≤ 3,
## düşükte 2). Namlu ışığı parçacık değildir, sınıra girmez.
## Efektler sahnedeki `Visuals/Effects` kapsayıcısına, yoksa sahne köküne eklenir.

const GROUP_ACTIVE := &"fx_particles"
const Z_INDEX := 20

## Tür → [parçacık sayısı (yüksek), ömür sn, renk, hız, yerçekimi y, yayılma derecesi, boyut]
const SPECS := {
	&"blood": [10, 0.45, Color("#7a1f2b"), 60.0, 260.0, 60.0, 2.0],
	&"blood_human": [10, 0.45, Color("#b8323c"), 60.0, 260.0, 60.0, 2.0],
	&"dust": [18, 0.9, Color("#9a8f95"), 30.0, -20.0, 180.0, 3.0],
	&"spark": [10, 0.3, Color("#ffe9a0"), 90.0, 200.0, 45.0, 1.0],
	&"spit": [8, 0.35, Color("#86a85a"), 50.0, 120.0, 30.0, 2.0],
	&"roar": [24, 0.8, Color("#cfc4b8"), 110.0, 0.0, 180.0, 2.0],
}

static var _limit_override := -1

## X2: parçacık türü → V3 efekt karesi kimliği (`assets/effects/<id>/`). Kare dosyası yoksa eski
## parçacık yolu kalır.
const SPRITE_IDS := {
	&"blood": &"blood_zombie",
	&"blood_human": &"blood_human",
	&"dust": &"dust",
	&"spark": &"hit_spark",
	&"spit": &"spit",
	&"roar": &"dust",
	&"sparkle": &"build_sparkle",
	&"explosion": &"explosion",
	&"muzzle": &"muzzle_flash",
}
## Zemine oturan efektler (karenin alt kenarı nokta); diğerleri noktaya ortalı.
const GROUNDED: Array[StringName] = [&"dust", &"build_sparkle", &"explosion"]
## Yön alan efektler (kareler sağa bakar; sola `flip_h`).
const DIRECTIONAL: Array[StringName] = [&"spit", &"muzzle_flash", &"blood_zombie", &"blood_human", &"hit_spark"]
## Işık gibi parlayan efektler: additive karışım, gece renginden etkilenmez (Art Bible 9).
const GLOWING: Array[StringName] = [&"muzzle_flash", &"hit_spark", &"build_sparkle", &"explosion"]
## Kare yokken de sprite'sız kalan türler (parçacık karşılığı yok).
const PARTICLE_FREE: Array[StringName] = [&"sparkle", &"explosion", &"muzzle"]
## Orta kalitede sprite'ın yanındaki parçacık oranı (yüksekte 1, düşükte 0: yalnız sprite).
const MEDIUM_PARTICLE_SHARE := 0.5

static var _glow_material: CanvasItemMaterial

## Sprite efekti + kaliteye bağlı parçacık (X2). Kare dosyası varsa tek seferlik sprite (havuzdan)
## oynar; düşük kalitede yalnız sprite, ortada yarım, yüksekte tam parçacık eşlik eder. Kare dosyası
## yoksa eski parçacık yolu (`spawn`). Döner: oluşan sprite ya da parçacık (yoksa null).
static func effect(from: Node, kind: StringName, pos: Vector2, dir := 1.0) -> Node2D:
	var id: StringName = SPRITE_IDS.get(kind, &"")
	var s: FxSprite = sprite(from, id, pos, dir) if id != &"" else null
	if s == null:
		return spawn(from, kind, pos, dir) if not PARTICLE_FREE.has(kind) else null
	if PARTICLE_FREE.has(kind) or VisualKit.quality() == Settings.Quality.LOW:
		return s
	var p := spawn(from, kind, pos, dir)
	if p and VisualKit.quality() == Settings.Quality.MEDIUM:
		p.amount = maxi(1, int(round(float(p.amount) * MEDIUM_PARTICLE_SHARE)))
	return s

## Efekt karesi var mı (`assets/effects/<id>/<id>_frames.tres`).
static func has_sprite(id: StringName) -> bool:
	return _effect_frames(id) != null

static func _effect_frames(id: StringName) -> SpriteFrames:
	var f := VisualKit.load_frames(VisualKit.frames_path("effects", String(id)))
	if f == null or f.get_animation_names().is_empty():
		return null
	return f

## Etkin efekt sprite'ı sayısı.
static func active_sprites(tree: SceneTree) -> int:
	return tree.get_nodes_in_group(FxSprite.GROUP).size()

## Tek seferlik efekt sprite'ı (havuzdan). Kare dosyası yoksa ya da efekt sınırı doluysa
## (`PerfQuality.max_effects`) null.
static func sprite(from: Node, id: StringName, pos: Vector2, dir := 1.0) -> FxSprite:
	if from == null or not from.is_inside_tree():
		return null
	var f := _effect_frames(id)
	if f == null:
		return null
	if active_sprites(from.get_tree()) >= PerfQuality.max_effects():
		return null
	var pool := NodePool.get_pool(from, StringName("fx_" + String(id)), func() -> Node: return FxSprite.new(),
			PerfQuality.max_effects(Settings.Quality.HIGH))
	var s := pool.acquire() as FxSprite
	s.effect_id = id
	s.z_index = Z_INDEX
	var anim: StringName = f.get_animation_names()[0]
	if f.has_animation(&"default"):
		anim = &"default"
	var size := VisualKit.frame_size(f)
	s.flip_h = DIRECTIONAL.has(id) and dir < 0.0
	if id == &"muzzle_flash":
		# Namlu karenin sol kenarında (V3): nokta sol kenar, ışık ileri uzanır.
		s.offset = Vector2(roundf(size.x * 0.5) * (-1.0 if s.flip_h else 1.0), 0.0)
	elif GROUNDED.has(id):
		s.offset = Vector2(0.0, -roundf(size.y * 0.5))
	else:
		s.offset = Vector2.ZERO
	s.material = _glow() if GLOWING.has(id) else null
	s.global_position = pos.round()
	s.start(f, anim, VisualKit.anim_length(f, anim))
	return s

static func _glow() -> CanvasItemMaterial:
	if _glow_material == null:
		_glow_material = CanvasItemMaterial.new()
		_glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _glow_material

## Bina tamamlanınca parıltı (X2; V3 `build_sparkle`). Kare yoksa bir şey yapmaz.
static func sparkle(from: Node, pos: Vector2) -> Node2D:
	return effect(from, &"sparkle", pos)

## Patlama (X2; V3 `explosion`): şimdilik tetikleyicisi yok, ileride patlayıcılar için.
static func explosion(from: Node, pos: Vector2) -> Node2D:
	var s := effect(from, &"explosion", pos)
	effect(from, &"dust", pos)
	return s

## Aynı anda en çok kaç parçacık efekti.
static func max_active() -> int:
	if _limit_override >= 0:
		return _limit_override
	return 2 if VisualKit.quality() == Settings.Quality.LOW else 3

## Test için: sınırı geçici olarak değiştirir (-1 = varsayılan).
static func set_limit_override(n: int) -> void:
	_limit_override = n

## Efektlerin ekleneceği düğüm.
static func container(from: Node) -> Node:
	if from == null or not from.is_inside_tree():
		return null
	var scene := from.get_tree().current_scene
	if scene:
		var c := scene.get_node_or_null("Visuals/Effects")
		if c:
			return c
		if scene != from and scene.is_ancestor_of(from):
			return scene
	return from.get_parent()

## Etkin parçacık efekti sayısı.
static func active_count(tree: SceneTree) -> int:
	var n := 0
	for e in tree.get_nodes_in_group(GROUP_ACTIVE):
		if not e.is_queued_for_deletion():
			n += 1
	return n

## Parçacık efekti oluşturur. `dir`: yatay yön (-1 sol, 1 sağ). Sınır doluysa ya da kalite
## sayıyı sıfıra indirirse null döner.
static func spawn(from: Node, kind: StringName, pos: Vector2, dir := 1.0) -> CPUParticles2D:
	if not SPECS.has(kind):
		return null
	var parent := container(from)
	if parent == null:
		return null
	if active_count(from.get_tree()) >= max_active():
		return null
	var s: Array = SPECS[kind]
	var amount := int(round(float(s[0]) * VisualKit.particle_scale()))
	if amount < 1:
		return null
	var p := CPUParticles2D.new()
	p.name = "Fx_" + String(kind)
	p.add_to_group(GROUP_ACTIVE)
	p.z_index = Z_INDEX
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = mini(amount, 32)
	p.lifetime = float(s[1])
	p.color = s[2]
	p.initial_velocity_min = float(s[3]) * 0.5
	p.initial_velocity_max = float(s[3])
	p.gravity = Vector2(0.0, float(s[4]))
	p.spread = float(s[5])
	p.direction = Vector2(signf(dir) if dir != 0.0 else 1.0, -0.4).normalized()
	p.scale_amount_min = float(s[6])
	p.scale_amount_max = float(s[6])
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == &"dust":
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(16.0, 2.0)
		p.direction = Vector2.UP
		p.color_ramp = _fade_ramp(s[2])
	elif kind == &"roar":
		p.direction = Vector2.UP
		p.damping_min = 80.0
		p.damping_max = 120.0
		p.color_ramp = _fade_ramp(s[2])
	parent.add_child(p)
	p.global_position = pos.round()
	p.emitting = true
	p.finished.connect(p.queue_free)
	# Güvenlik: finished gelmezse (işlem durmuşsa) ömür bitince yine silinir.
	p.get_tree().create_timer(p.lifetime + 0.5, false).timeout.connect(p.queue_free)
	return p

static func _fade_ramp(c: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, c)
	var end := c
	end.a = 0.0
	g.set_color(1, end)
	return g

## Namlu ışığı (asker ateşi): 2 kare süren küçük sarı parlama. Parçacık sınırına girmez.
## X2: `muzzle_flash` karesi varsa sprite oynar (yüksek kalitede yine ek kıvılcım).
static func muzzle_flash(from: Node, pos: Vector2, dir := 1.0) -> Node2D:
	var fs := sprite(from, &"muzzle_flash", pos, dir)
	if fs:
		if VisualKit.quality() == Settings.Quality.HIGH:
			spawn(from, &"spark", pos, dir)
		return fs
	var parent := container(from)
	if parent == null:
		return null
	var flash := Polygon2D.new()
	flash.name = "Fx_muzzle"
	flash.z_index = Z_INDEX
	var d := signf(dir) if dir != 0.0 else 1.0
	flash.polygon = PackedVector2Array([Vector2(0, -2), Vector2(5 * d, -1), Vector2(7 * d, 0),
			Vector2(5 * d, 1), Vector2(0, 2)])
	flash.color = Color("#ffe9a0")
	parent.add_child(flash)
	flash.global_position = pos.round()
	flash.get_tree().create_timer(0.05, false).timeout.connect(flash.queue_free)
	if VisualKit.quality() == Settings.Quality.HIGH:
		spawn(from, &"spark", pos, dir)
	return flash

## Denek 0 kükremesi: genişleyen halka + toz parçacıkları.
static func roar(from: Node, pos: Vector2) -> Node2D:
	var parent := container(from)
	if parent == null:
		return null
	var ring := Line2D.new()
	ring.name = "Fx_roar"
	ring.z_index = Z_INDEX
	ring.width = 2.0
	ring.default_color = Color("#cfc4b8")
	var pts := PackedVector2Array()
	for i in 17:
		var a := TAU * float(i) / 16.0
		pts.append(Vector2(cos(a), sin(a) * 0.5) * 12.0)
	ring.points = pts
	parent.add_child(ring)
	ring.global_position = (pos + Vector2(0, -24)).round()
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(6, 6), 0.6)
	tw.tween_property(ring, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(ring.queue_free)
	effect(from, &"roar", pos + Vector2(0, -24))
	return ring

## Ceset / enkaz: `anim` animasyonunu bir kez oynatan bağımsız sprite. Sahibi silinse de kalır;
## `hold` sn son karede bekler, sonra solup silinir. Kare dosyasında `anim` yoksa null.
static func remains(from: Node2D, frames: SpriteFrames, anim: StringName, flip := false,
		offset := Vector2.ZERO, hold := 1.5) -> AnimatedSprite2D:
	if frames == null or not frames.has_animation(anim):
		return null
	var parent := container(from)
	if parent == null:
		return null
	var s := AnimatedSprite2D.new()
	s.name = "Remains_" + String(anim)
	s.sprite_frames = frames
	s.centered = true
	s.offset = offset
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.add_to_group(&"fx_remains")
	parent.add_child(s)
	s.global_position = from.global_position.round()
	s.play(anim)
	var life := VisualKit.anim_length(frames, anim) + hold
	var tw := s.create_tween()
	tw.tween_interval(life)
	tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.tween_callback(s.queue_free)
	return s

## Kare dosyası yokken bina enkazı: alçak koyu yığın (yer tutucu), `hold` sn sonra solar.
static func rubble_placeholder(from: Node2D, width: float, hold := 3.0) -> Polygon2D:
	var parent := container(from)
	if parent == null:
		return null
	var r := Polygon2D.new()
	r.name = "Remains_rubble"
	var hw := maxf(width * 0.5, 8.0)
	r.polygon = PackedVector2Array([Vector2(-hw, 0), Vector2(-hw * 0.6, -6), Vector2(-hw * 0.1, -9),
			Vector2(hw * 0.4, -5), Vector2(hw, 0)])
	r.color = Color("#433a52")
	r.add_to_group(&"fx_remains")
	parent.add_child(r)
	r.global_position = from.global_position.round()
	var tw := r.create_tween()
	tw.tween_interval(hold)
	tw.tween_property(r, "modulate:a", 0.0, 0.5)
	tw.tween_callback(r.queue_free)
	return r
