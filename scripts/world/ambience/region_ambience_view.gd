class_name RegionAmbienceView
extends Node2D
## `RegionAmbience`'ı çizen düğüm; `RegionBackground` ekler. Her katman tek dörtgendir ve bir kez çizilir: kamera
## kıpırdayınca yalnız düğümün x'i kayar (tam sayı). Gökyüzü ve arka katmanlar CanvasModulate'ten etkilenmez,
## rengini saatten alır; zemin, süs ve ön plan dünyanın ışığındadır.
## Bölge sınırı, her yan ayrı:
## - Komşunun da ortamı varsa geçiş sınır çizgisindedir. Ağaçta önce gelen bölge çizgiyi biraz aşarak altta kalır, sonra
##   gelen onun üstünde noktalanarak belirir; sınır çizimini (`border`) yalnız sonraki koyar, gökleri yumuşak karışır.
## - Komşu eski arka planlıysa ya da yoksa ortam `RegionAmbience.overlap` kadar taşar ve onu örter; bittiği yerde
##   `border` durur, gökyüzü ondan sonra da sis gibi `SKY_FADE` boyunca incelir.

## Sınır çalılığı uzak ormanla oyun düzlemi arasındadır: hafif pus alır.
const BORDER_HAZE := 0.2
## Bulutların bölge kenarında sönme yarı genişliği ve komşu yığınların çevre nesnesi olduğu taşma payı (px).
const CLOUD_FADE := 260.0
## Uzun gövde ve direk gibi ekranın üstünden çıkan yumuşak kenarlı katman: sınır korusunun arkasında, kısa mesafede
## söner; komşunun göğünde yarı saydam gövde kalmaz.
const TALL_FADE := 60.0
const TALL_SPEED := 0.4
const DRESS_REACH := 125.0
const LAYER_SHADER := preload("res://shaders/ambience_layer.gdshader")
const EDGE_SHADER := preload("res://shaders/ambience_edge.gdshader")
const SKY_SHADER := preload("res://shaders/ambience_sky.gdshader")
## Mutlak z sıraları: ışık direkleri -1'de, binalar ve karakterler 0-1'dedir.
const Z_SKY := -48  # komşu bölgelerin arka planının (-51..-49) önünde, sisin (-40) arkasında
const Z_BORDER := -3
const Z_YARD := -2
const Z_GROUND := 0
const Z_GROUND_FRONT := 3  # karakterlerin (lider: 2) önünde
const Z_FRONT := 16
## Gökyüzü dörtgeni: ekrandan biraz geniş, ufku zeminin az altında.
const SKY_SIZE := Vector2(720, 320)
## Gökyüzünün komşu bölgenin üstünde incelerek bittiği uzunluk (px).
const SKY_FADE := 520.0

## Tek kez çizilen dikişsiz şerit.
class Strip extends Node2D:
	var tex: Texture2D
	var rect := Rect2()
	func _init(t: Texture2D, r: Rect2) -> void:
		tex = t
		rect = r
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	func _draw() -> void:
		draw_texture_rect(tex, rect, true)

class SkyQuad extends Node2D:
	func _draw() -> void:
		# UV'nin dolması için beyaz 1x1 doku: düz dörtgenin UV'si olmaz.
		draw_texture_rect(_white(), Rect2(-SKY_SIZE * Vector2(0.5, 1.0), SKY_SIZE), false)
	static var _tex: Texture2D
	static func _white() -> Texture2D:
		if _tex == null:
			var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
			_tex = ImageTexture.create_from_image(img)
		return _tex

## Süsler: hepsi tek düğümde.
class Props extends Node2D:
	var list: Array[AmbienceProp] = []
	func _draw() -> void:
		for p in list:
			if p == null or p.texture == null:
				continue
			var s := p.texture.get_size()
			for x in p.at:
				draw_texture(p.texture, Vector2(roundf(x - s.x * 0.5), 1.0 - s.y))
			for x in p.mirrored_at:
				draw_texture_rect(p.texture, Rect2(roundf(x - s.x * 0.5), 1.0 - s.y, -s.x, s.y), false)

## Ortamın iki ucundaki koru; geçiş onun arkasında kalır.
class Border extends Node2D:
	var tex: Texture2D
	var at := Vector2.ZERO
	func _draw() -> void:
		var s := tex.get_size()
		if not is_nan(at.y):
			draw_texture_rect(tex, Rect2(roundf(at.y - s.x * 0.5), 3.0 - s.y, s.x, s.y), false)
		if not is_nan(at.x):
			draw_texture_rect(tex, Rect2(roundf(at.x - s.x * 0.5), 3.0 - s.y, -s.x, s.y), false)

var ambience: RegionAmbience
## Bölgenin dünya x aralığı; `area` taşmasıyla birlikte ortamın çizildiği aralık (uçları silinmenin ortası).
var span := Vector2(-1000, 1000)
var area := Vector2(-1000, 1000)

var yard: SettlementYard
var _sky: SkyQuad
var _sky_mat: ShaderMaterial
## [düğüm, AmbienceLayer, ShaderMaterial, sürüklenme]
var _layers: Array = []
var _border_mat: ShaderMaterial
var _hour := -1.0
## İki yanın komşu durumu (`Edge`) ve sınır çizimlerinin yeri (NAN: yok).
var sides: Array[Edge] = [Edge.OPEN, Edge.OPEN]
var _border_at: Array[float] = [NAN, NAN]
## Gökyüzünün görünür aralığı.
var _sky_span := Vector2.ZERO
## Kamera yüksekliğini en son veren ortam: sınırı geçince çıkan bölge girenin değerini silmesin.
static var _camera_owner: RegionAmbienceView

## OPEN: komşu yok ya da eski arka planlı. UNDER: komşu benden sonra gelir, üstüme çizilir. OVER: komşu benden önce.
enum Edge { OPEN, UNDER, OVER }

static func create(a: RegionAmbience, range_x: Vector2) -> RegionAmbienceView:
	var v := RegionAmbienceView.new()
	v.name = "Ambience"
	v.ambience = a
	v.span = range_x
	return v

## Sınırın iki yanını komşuya göre kurar.
func _find_sides() -> void:
	var half := SKY_FADE * 0.5 + ambience.border_fade
	area = Vector2.ZERO
	for i in 2:
		var dir := -1.0 if i == 0 else 1.0
		var edge := span[i]
		sides[i] = _side_of(edge + dir * 8.0)
		match sides[i]:
			Edge.OPEN:
				area[i] = edge + dir * ambience.overlap
				_sky_span[i] = area[i] + dir * SKY_FADE * 0.5
				_border_at[i] = area[i] if ambience.overlap > 0.0 else NAN
			Edge.UNDER:
				area[i] = edge + dir * ambience.border_fade * 2.0
				_sky_span[i] = edge + dir * half * 2.0
				_border_at[i] = NAN
			Edge.OVER:
				area[i] = edge
				_sky_span[i] = edge
				_border_at[i] = edge

## Sınır çiziminin x'i (0 sol, 1 sağ); o yanda yoksa NAN.
func border_at(side: int) -> float:
	return _border_at[side]

func _side_of(x: float) -> Edge:
	var region := get_parent().get_parent() as Region if get_parent() != null else null
	if region == null or region.get_parent() == null:
		return Edge.OPEN
	for r in region.get_parent().get_children():
		var other := r as Region
		if other == null or other == region or x < other.position.x or x >= other.position.x + other.width:
			continue
		for c in other.get_children():
			if c is RegionBackground and (c as RegionBackground).ambience != null:
				return Edge.UNDER if other.get_index() > region.get_index() else Edge.OVER
	return Edge.OPEN

func _exit_tree() -> void:
	if _camera_owner == self:
		_camera_owner = null

func _ready() -> void:
	_find_sides()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_level = true  # dünya koordinatı: bölgenin konumundan ve z'sinden bağımsız
	_sky = SkyQuad.new()
	_sky_mat = _material(SKY_SHADER)
	_sky_mat.set_shader_parameter(&"span", Vector3(_sky_span.x, _sky_span.y, SKY_FADE * 0.5 + ambience.border_fade))
	_sky_mat.set_shader_parameter(&"celestial", 1.0 if ambience.open_sky else 0.0)
	_sky_mat.set_shader_parameter(&"size", SKY_SIZE)
	_add(_sky, _sky_mat, Z_SKY)
	for i in ambience.layers.size():
		var l := ambience.layers[i]
		if l == null or l.texture == null:
			continue
		var h := l.texture.get_height()
		var w := (area.y - area.x) * maxf(1.0, l.speed) + SKY_SIZE.x * 2.0
		var y := 0.0 if l.pin_top else l.bottom - h
		var s := Strip.new(l.texture, Rect2(-w * 0.5, y, w, h))
		var m := _material(EDGE_SHADER if l.front else LAYER_SHADER)
		if not l.front:
			m.set_shader_parameter(&"haze", l.haze)
			m.set_shader_parameter(&"alpha", l.alpha)
			m.set_shader_parameter(&"glow", l.glow)
			m.set_shader_parameter(&"low_haze", 0.0 if l.pin_top else 0.22)
			if l.alpha < 1.0:
				m.set_shader_parameter(&"soft", true)
				m.set_shader_parameter(&"span", soft_span(l))
		_add(s, m, Z_FRONT if l.front else Z_SKY + 1 + i)
		_layers.append([s, l, m, 0.0])
	if ambience.ground != null:
		_add_strip(ambience.ground, -ambience.ground_rise, Z_GROUND)
	if ambience.ground_front != null:
		_add_strip(ambience.ground_front, ambience.ground_front_bottom - ambience.ground_front.get_height(), Z_GROUND_FRONT)
	var pr := Props.new()
	pr.list = ambience.props
	pr.position.x = span.x
	_add(pr, null, Z_YARD)
	if ambience.yard_fence != null:
		yard = SettlementYard.new()
		yard.ambience = ambience
		yard.span = span
		_add(yard, null, Z_YARD)
	if ambience.border != null and not (is_nan(_border_at[0]) and is_nan(_border_at[1])):
		var b := Border.new()
		b.tex = ambience.border
		b.at = Vector2(_border_at[0], _border_at[1])
		_border_mat = _material(LAYER_SHADER)
		_border_mat.set_shader_parameter(&"span", Vector3(-1e6, 1e6, 1.0))
		_border_mat.set_shader_parameter(&"haze", BORDER_HAZE)
		_add(b, _border_mat, Z_BORDER)
	apply_quality()
	_dress_border.call_deferred()
	EventBus.settings_changed.connect(apply_quality)
	refresh_colors(true)
	_follow(0.0)

## Taşma alanında komşunun yığınları da çevre nesnesi olarak görünür (yalnız çizim; sahnesi ve verisi değişmez).
func _dress_border() -> void:
	if ambience.border_sources.is_empty() or not is_inside_tree():
		return
	var region := get_parent().get_parent()
	if region == null or region.get_parent() == null:
		return
	var i := 0
	for r in region.get_parent().get_children():
		if r == region or not r is Region or r.find_children("*", "RegionAmbienceView", true, false).size() > 0:
			continue
		for n in r.find_children("*", "ResourcePickup", true, false):
			var p := n as ResourcePickup
			var x := p.global_position.x
			var s := ambience.border_sources.get(p.resource_type) as HarvestSource
			if s != null and p.source == null and x > area.x - DRESS_REACH and x < area.y + DRESS_REACH:
				p.dress(s, i % 2 == 1)
				i += 1

## Yumuşak kenarlı katmanın görünür aralığı ve sönme yarı genişliği.
func soft_span(l: AmbienceLayer) -> Vector3:
	if l.speed < TALL_SPEED:
		return Vector3(area.x, area.y, CLOUD_FADE)
	return Vector3(area.x if sides[0] == Edge.OPEN else span.x, area.y if sides[1] == Edge.OPEN else span.y, TALL_FADE)

func _add(n: Node2D, m: Material, z: int) -> void:
	n.z_as_relative = false
	n.z_index = z
	n.material = m
	add_child(n)

func _add_strip(t: Texture2D, y: float, z: int) -> void:
	_add(Strip.new(t, Rect2(area.x - 128.0, y, area.y - area.x + 256.0, t.get_height())), _material(EDGE_SHADER), z)

func _material(s: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter(&"span", Vector3(area.x, area.y, ambience.border_fade))
	return m

## Az donanımda en pahalı (ekranı en çok kaplayan) katmanlar düşer; derinlik hiçbir seviyede dört katmanın altına inmez.
func apply_quality() -> void:
	for e: Array in _layers:
		(e[0] as Node2D).visible = Settings.quality >= (e[1] as AmbienceLayer).min_quality

func visible_layer_count() -> int:
	return _layers.filter(func(e: Array) -> bool: return (e[0] as Node2D).visible).size()

func _process(delta: float) -> void:
	_follow(delta)
	refresh_colors()

func _follow(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var at := cam.get_screen_center_position() if cam != null else Vector2.ZERO
	var half := get_viewport_rect().size * 0.5
	# Görünen alan bölgeye hiç değmiyorsa iş yok.
	var fade := SKY_FADE * 0.5 + ambience.border_fade
	visible = at.x + half.x > _sky_span.x - fade and at.x - half.x < _sky_span.y + fade
	_set_camera(cam, at.x > (area.x if sides[0] == Edge.OPEN else span.x) and at.x < (area.y if sides[1] == Edge.OPEN else span.y))
	if not visible:
		return
	_sky.position = Vector2(roundf(at.x), 4.0)
	for e: Array in _layers:
		var l: AmbienceLayer = e[1]
		e[3] = fposmod(float(e[3]) + l.drift * delta, float(l.texture.get_width()))
		var x := roundf((at.x) * (1.0 - l.speed) + e[3] + l.day_shift * DayNightManager.day)
		# Şerit ekranın çevresinde kalsın diye tam doku boyu kaydırılır.
		var w := float(l.texture.get_width())
		x += roundf((at.x - x) / w) * w
		(e[0] as Node2D).position = Vector2(x, roundf(at.y - half.y) if l.pin_top else 0.0)

## Bölgedeyken kamera ambiyansın yüksekliğine iner; çıkınca harita geneline döner. Geçişi kameranın yumuşatması yapar.
func _set_camera(cam: Camera2D, inside: bool) -> void:
	if inside == (_camera_owner == self) or cam == null or not cam.get_parent() is Player or not cam.get_parent().is_node_ready():
		return
	_camera_owner = self if inside else null
	(cam.get_parent() as Player).set_view_offset(ambience.camera_offset_y if inside else NAN)

## Saatin renklerini katmanlara yazar.
func refresh_colors(force := false) -> void:
	var h := DayNightVisual.visual_hours()
	var p := ambience.palette
	if p == null:
		return
	if not force and absf(h - _hour) < 0.01:
		return
	_hour = h
	for k: Array in [[&"top", p.sky_top], [&"mid", p.sky_mid], [&"horizon", p.sky_horizon]]:
		_sky_mat.set_shader_parameter(k[0], p.color_at(k[1], h) * ambience.sky_tint)
	_sky_mat.set_shader_parameter(&"sun", p.value_at(p.sun, h))
	_sky_mat.set_shader_parameter(&"stars", p.value_at(p.stars, h))
	var hz := p.color_at(p.haze_color, h) * ambience.haze_tint
	var lt := p.color_at(p.light_color, h) * ambience.light_tint
	for e: Array in _layers:
		if not (e[1] as AmbienceLayer).front:
			(e[2] as ShaderMaterial).set_shader_parameter(&"haze_color", hz)
			(e[2] as ShaderMaterial).set_shader_parameter(&"light_color", lt)
	if _border_mat != null:
		_border_mat.set_shader_parameter(&"haze_color", hz)
		_border_mat.set_shader_parameter(&"light_color", lt)
