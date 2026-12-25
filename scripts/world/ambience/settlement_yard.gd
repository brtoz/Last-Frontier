class_name SettlementYard
extends Node2D
## Yan yana kurulu binaları tek yerleşim gibi bağlar: arkalarında kesintisiz yama işi çit, aralarında direk ve fener
## ipi, önlerinde çiğnenmiş toprak ve temas gölgesi. Yalnız görünüştür; yarım saniyede bir noktaların durumuna bakar.

const POLL_SEC := 0.5
## Çizimleri arasında bundan az boşluk olan binalar aynı avluda sayılır.
const JOIN_GAP := 44.0
const POLE := Color("43312a")
const POLE_LIGHT := Color("80634d")
const ROPE := Color("2b1f1b")
const BULB_OFF := Color("a58262")
const BULB_ON := Color("ffe9a0")
const HALO := Color("f5a942")

## Bina önü: zeminin üstünde, binaların altında.
class Apron extends Node2D:
	var tex: Texture2D
	var spans: Array[Vector2] = []
	func _draw() -> void:
		for s in spans:
			var x := s.x - 6.0
			while x < s.y + 6.0:
				var w := minf(tex.get_width(), s.y + 6.0 - x)
				draw_texture_rect_region(tex, Rect2(x, 0, w, tex.get_height()), Rect2(0, 0, w, tex.get_height()))
				x += w

## Fenerler: gece dünyanın karartmasından etkilenmez.
class Bulbs extends Node2D:
	var at: PackedVector2Array = PackedVector2Array()
	var glow := 0.0
	func _draw() -> void:
		# Önce bütün hâleler, sonra bütün ampuller: ikişer çizim çağrısı.
		if glow > 0.02:
			var tex := LampGlow.halo([9.0, 5.0], [0.10, 0.28])
			for p in at:
				draw_texture(tex, p - Vector2(9, 9), Color(HALO, glow))
		for p in at:
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 3)), Color(BULB_OFF * DayNightVisual.color_at(DayNightVisual.visual_hours()), 1.0).lerp(BULB_ON, glow))

## Pencereli binaların önünde yere düşen basamaklı ışık; akşam belirir.
class Pools extends Node2D:
	const LIGHT := Color("c9782e")
	var tex: Texture2D
	var at: PackedFloat32Array = PackedFloat32Array()
	func _init() -> void:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		visible = false
	func _draw() -> void:
		for x in at:
			draw_texture(tex, Vector2(roundf(x - tex.get_width() * 0.5), -1.0), LIGHT)

var ambience: RegionAmbience
var span := Vector2(-1000, 1000)
## Avlular: [sol, sağ] ve direk x'leri.
var yards: Array[Vector2] = []
var poles: PackedFloat32Array = PackedFloat32Array()

var _apron: Apron
var _bulbs: Bulbs
var _pools: Pools
var _poll := 0.0
var _seen := ""

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_apron = Apron.new()
	_apron.tex = ambience.yard_ground
	_apron.z_as_relative = false
	add_child(_apron)
	if ambience.light_pool != null:
		_pools = Pools.new()
		_pools.tex = ambience.light_pool
		_pools.z_as_relative = false
		add_child(_pools)
	_bulbs = Bulbs.new()
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_bulbs.material = m
	add_child(_bulbs)

func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = POLL_SEC
	refresh()
	var g := clampf(DayNightVisual.darkness / 0.5, 0.0, 1.0)
	if absf(g - _bulbs.glow) > 0.02:
		_bulbs.glow = g
		_bulbs.queue_redraw()
		if _pools != null:
			_pools.visible = g > 0.02
			_pools.modulate = Color(g, g, g)

## Kurulu (ya da kurulmakta olan) binaların çizim aralıklarını okur; değiştiyse yeniden çizer.
func refresh() -> void:
	var spans: Array[Vector2] = []
	var solid: Array[Vector2] = []
	var lit := PackedFloat32Array()
	var key := ""
	for n in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or not s.revealed or s.building_data == null or s.global_position.x < span.x or s.global_position.x > span.y + 100.0:
			continue
		var w := _width(s) * 0.5
		var r := Vector2(s.global_position.x - w, s.global_position.x + w)
		spans.append(r)
		if s.state == BuildSite.State.BUILT:
			solid.append(r)
			if VisualKit.load_frames(WindowLight.light_path(String(s.building_data.id))) != null:
				lit.append(s.global_position.x)
		key += "%s%d," % [s.name, s.state]
	if key == _seen:
		return
	_seen = key
	solid.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	yards.clear()
	poles.clear()
	for r in solid:
		if not yards.is_empty() and r.x - yards[-1].y <= JOIN_GAP:
			poles.append(roundf((r.x + yards[-1].y) * 0.5))
			yards[-1].y = maxf(yards[-1].y, r.y)
		else:
			yards.append(r)
	_apron.spans = spans
	_apron.queue_redraw()
	if _pools != null:
		_pools.at = lit
		_pools.queue_redraw()
	_bulbs.at.clear()
	if ambience.rope_height > 0.0:
		for i in range(1, poles.size()):
			_hang(poles[i - 1], poles[i])
	_bulbs.queue_redraw()
	queue_redraw()

func _width(s: BuildSite) -> float:
	var f := VisualKit.load_frames(VisualKit.frames_path("buildings", String(s.building_data.id)))
	return maxf(VisualKit.frame_size(f).x, 24.0)

func _hang(a: float, b: float) -> void:
	if b - a > 190.0:
		return
	var n := maxi(2, int((b - a) / 26.0))
	for i in range(1, n):
		_bulbs.at.append(_rope(a, b, float(i) / n) + Vector2(0, 2))

func _rope(a: float, b: float, f: float) -> Vector2:
	return Vector2(roundf(lerpf(a, b, f)), roundf(-ambience.rope_height + (b - a) * 0.4 * f * (1.0 - f)))

func _draw() -> void:
	var tex := ambience.yard_fence
	for y in yards:
		if y.y - y.x < 100.0:
			continue  # tek başına duran duvar ya da kule avlu değildir
		draw_texture_rect_region(tex, Rect2(y.x + 4.0, 1.0 - tex.get_height(), y.y - y.x - 8.0, tex.get_height()),
				Rect2(fposmod(y.x, tex.get_width()), 0, y.y - y.x - 8.0, tex.get_height()))
	if ambience.rope_height <= 0.0:
		return
	for x in poles:
		draw_rect(Rect2(x - 1.0, -ambience.rope_height - 3.0, 3.0, ambience.rope_height + 3.0), POLE)
		draw_rect(Rect2(x - 1.0, -ambience.rope_height - 3.0, 1.0, ambience.rope_height + 3.0), POLE_LIGHT)
	for i in range(1, poles.size()):
		if poles[i] - poles[i - 1] > 190.0:
			continue
		_draw_rope(poles[i - 1], poles[i])

## İp: aynı yükseklikteki pikseller tek dörtgen (bütün ipler ve direkler tek çizimde toplanır).
func _draw_rope(a: float, b: float) -> void:
	var x0 := a
	var y0 := _rope(a, b, 0.0).y
	for x in range(int(a) + 1, int(b) + 1):
		var y := _rope(a, b, (x - a) / (b - a)).y
		if y != y0 or x == int(b):
			draw_rect(Rect2(x0, y0, x - x0, 1.0), ROPE)
			x0 = x
			y0 = y
