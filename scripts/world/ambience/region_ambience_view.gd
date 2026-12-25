class_name RegionAmbienceView
extends Node2D
## `RegionAmbience`'ı çizen düğüm; `RegionBackground` ekler. Her katman tek dörtgendir ve bir kez çizilir: kamera
## kıpırdayınca yalnız düğümün x'i kayar (tam sayı); yalnız sınıra yakın uzak katman her karede yeniden çizilir. Gökyüzü ve arka katmanlar CanvasModulate'ten etkilenmez,
## rengini saatten alır; zemin, süs ve ön plan dünyanın ışığındadır.
## Bölge sınırı, her yan ayrı:
## - Komşunun da ortamı varsa geçiş sınır çizgisindedir ve hiçbir nesne saydamlaşmaz, noktalanmaz, yarım kalmaz: yakın
##   katmanlar nesne aralarında biter ve komşununkiyle tek manzara gibi kayar (`_join`), uzak tepeler ve kuleler ufka
##   iner (`Strip.sink`). Zemin noktalanarak değişir, gökler yumuşak karışır; sınır çizimini (`border`) yalnız ağaçta
##   sonra gelen koyar.
## - Komşu eski arka planlıysa ya da yoksa ortam `RegionAmbience.overlap` kadar taşar ve onu örter; bittiği yerde
##   `border` durur, gökyüzü ondan sonra da sis gibi `SKY_FADE` boyunca incelir.

## Sınır çalılığı uzak ormanla oyun düzlemi arasındadır: hafif pus alır.
const BORDER_HAZE := 0.2
## Bulutların bölge kenarında sönme yarı genişliği ve komşu yığınların çevre nesnesi olduğu taşma payı (px).
const CLOUD_FADE := 260.0
## Uzak tepeler ve kuleler sınıra bu kadar kala (px) ufka inmeye başlar; sınırda `SINK_HEIGHT` yüksekliğinde kalır,
## orasını koru örter.
const SINK_REACH := 460.0
const SINK_HEIGHT := 46.0
## Yakın katmanın bittiği yerde dip örtüsünün (çalı, sırt) toprağa indiği uzunluk ve birleşimden en çok sapma (px).
const TAPER := 96
const JOIN_SLACK := 160.0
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

## Dikişsiz şerit: [x0, x1] aralığında `origin`'den başlayarak yinelenir.
class Strip extends Node2D:
	var tex: Texture2D
	var top := 0.0
	var x0 := 0.0
	var x1 := 0.0
	## Dokunun 0. sütununun x'i (tam sayı: piksel ızgarası bozulmaz).
	var origin := 0.0
	## Uçlardaki dip örtüsünün yüksekliği; 0: düz biter.
	var ends := Vector2.ZERO
	## Dokunun dolu dörtgenleri (`AmbienceLayer.tiles`).
	var tiles: PackedInt32Array
	## Ufka inen katman: parçalar ve sınır çizgileri (dünya x; yoksa sonsuz).
	var cells: PackedInt32Array
	var borders := Vector2(-INF, INF)
	var _sunk := false
	func _init(t: Texture2D, r: Rect2) -> void:
		tex = t
		top = r.position.y
		x0 = roundf(r.position.x)
		x1 = roundf(r.end.x)
		origin = x0
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	## `from`..`to` sütunlarını çizer; `crop` üstten kırpar, `drop` aşağı indirir (dip hep aynı yerde).
	func _part(from: float, to: float, crop := 0.0, drop := 0.0) -> void:
		var h := tex.get_height() - maxf(crop, drop)
		if to > from and h > 0.0:
			var src := Rect2(fposmod(from - origin, tex.get_width()), crop, to - from, h)
			draw_texture_rect_region(tex, Rect2(from, top + maxf(crop, drop), to - from, h), src)
	## [x0, x1] boyunca yalnız dolu dörtgenler: katmanların çoğu boş pikseldir, mobil GPU'da boş piksel de boyamadır.
	func _draw_tiles() -> void:
		var w := float(tex.get_width())
		var base := origin + floorf((x0 - origin) / w) * w
		while base < x1:
			for i in range(0, tiles.size(), 4):
				var a := maxf(base + tiles[i], x0)
				var b := minf(base + tiles[i] + tiles[i + 2], x1)
				if b > a:
					draw_texture_rect_region(tex, Rect2(a, top + tiles[i + 1], b - a, tiles[i + 3]), Rect2(a - base, tiles[i + 1], b - a, tiles[i + 3]))
			base += w
	func _draw() -> void:
		if _sunk:
			_draw_sunk()
			return
		if tiles.is_empty():
			_part(x0, x1)
		else:
			_draw_tiles()
		for side in 2:
			if ends[side] <= 0.0:
				continue
			for i in range(0, TAPER, 4):
				var f := float(i) / TAPER
				# Dip yavaş alçalan, hafif tırtıklı bir sırt olur.
				var y := roundf(ends[side] * (1.0 - f * f) + sin(i * 0.55) * 1.6)
				var at := x1 + i if side == 1 else x0 - i - 4
				_part(at, at + 4, tex.get_height() - y)
	## Kamera sınıra yakınsa her karede, değilse durum değişince yeniden çizer. `view`: görünen dünya aralığı.
	func sink(view: Vector2) -> void:
		var near := view.x < borders.x + SINK_REACH or view.y > borders.y - SINK_REACH
		if near or _sunk:
			queue_redraw()
		_sunk = near
		_view = view
	var _view := Vector2.ZERO
	func _draw_sunk() -> void:
		var from := maxf(_view.x - 8.0, borders.x) - position.x
		var to := minf(_view.y + 8.0, borders.y) - position.x
		if to <= from:
			return
		var w := tex.get_width()
		@warning_ignore("integer_division")
		var n := cells.size() / 2
		var base := origin + floorf((from - origin) / w) * w
		var run := from
		var run_drop := -1.0
		while base < to:
			for i in n:
				var a := base + cells[i * 2]
				var b := base + (cells[i * 2 + 2] if i + 1 < n else w)
				if b <= from or a >= to:
					continue
				var d := minf(a + position.x - borders.x, borders.y - b - position.x)
				var k := 1.0 - smoothstep(0.0, SINK_REACH, d)
				var drop := roundf(maxf(cells[i * 2 + 1] - SINK_HEIGHT, 0.0) * k)
				if drop != run_drop:
					if run_drop >= 0.0:
						_part(run, a, 0.0, run_drop)
					run = maxf(a, from)
					run_drop = drop
			base += w
		_part(run, to, 0.0, maxf(run_drop, 0.0))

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
var _sky_shown: Sprite2D
## Gökyüzü ekranın her pikselinde değil, saat ilerledikçe bir kez küçük bir dokuya çizilir; ekrana o doku basılır.
var _sky_port: SubViewport
var _sky_mat: ShaderMaterial
var _sky_hour := -1.0
## Yeni kurulan gökyüzü dokusunun dolması için kalan kare; o sürede haritanın düz `Sky` zemini görünür.
var _sky_wait := 2
## [düğüm, AmbienceLayer, ShaderMaterial, sürüklenme]
var _layers: Array = []
var _border_mat: ShaderMaterial
## Dünyanın ışığındaki şeritler: [düğüm, kenar malzemesi, görünür aralık].
var _edges: Array = []
var _hour := -1.0
## İki yanın komşu durumu (`Edge`) ve sınır çizimlerinin yeri (NAN: yok).
var sides: Array[Edge] = [Edge.OPEN, Edge.OPEN]
var _border_at: Array[float] = [NAN, NAN]
## Komşu açık hava mı (`RegionAmbience.open_sky`).
var _open_neighbour: Array[bool] = [true, true]
## Gökyüzünün görünür aralığı.
var _sky_span := Vector2.ZERO
## Kamera yüksekliğini en son veren ortam: sınırı geçince çıkan bölge girenin değerini silmesin.
static var _camera_owner: RegionAmbienceView
## Kapalı mekânlar (yer altı): gün ışığı girmez.
static var _closed: Array[RegionAmbienceView] = []
static var _all: Array[RegionAmbienceView] = []
## Kapalı mekânda gün ışığının söndüğü derinlik (px): girişteki duvarın kalınlığı.
const INDOOR_DEPTH := 240.0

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
		sides[i] = _side_of(edge + dir * 8.0, i)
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

func _side_of(x: float, side: int) -> Edge:
	var region := get_parent().get_parent() as Region if get_parent() != null else null
	if region == null or region.get_parent() == null:
		return Edge.OPEN
	for r in region.get_parent().get_children():
		var other := r as Region
		if other == null or other == region or x < other.position.x or x >= other.position.x + other.width:
			continue
		for c in other.get_children():
			if c is RegionBackground and (c as RegionBackground).ambience != null:
				_open_neighbour[side] = (c as RegionBackground).ambience.open_sky
				return Edge.UNDER if other.get_index() > region.get_index() else Edge.OVER
	return Edge.OPEN

## Ortamların gökyüzü [from, to] aralığını saydamlık kalmadan örtüyor mu: haritanın düz `Sky` zemini o zaman boşuna boyanmaz.
static func covers(from: float, to: float) -> bool:
	var x := from
	for _i in _all.size():
		if x >= to:
			return true
		for v in _all:
			var fade := SKY_FADE * 0.5 + v.ambience.border_fade
			if v._sky_wait == 0 and v.is_visible_in_tree() and v._sky_span.x + fade <= x + 1.0:
				x = maxf(x, v._sky_span.y - fade)
	return x >= to

## Kapalı mekânın içinde 1, dışında 0; girişte duvarın arkasında yumuşar.
static func indoor_at(x: float) -> float:
	var best := 0.0
	for v in _closed:
		var d := INF
		for i in 2:
			if v.sides[i] != Edge.OPEN:
				d = minf(d, x - v.span.x if i == 0 else v.span.y - x)
		if x >= v.span.x - v.ambience.overlap and x <= v.span.y + v.ambience.overlap:
			best = maxf(best, smoothstep(0.0, INDOOR_DEPTH, d))
	return best

func _exit_tree() -> void:
	_all.erase(self)
	_closed.erase(self)
	if _camera_owner == self:
		_camera_owner = null

func _ready() -> void:
	_find_sides()
	if not ambience.open_sky:
		_closed.append(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_level = true  # dünya koordinatı: bölgenin konumundan ve z'sinden bağımsız
	_sky = SkyQuad.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY_SHADER
	_sky_mat.set_shader_parameter(&"celestial", 1.0 if ambience.open_sky else 0.0)
	_sky_mat.set_shader_parameter(&"size", SKY_SIZE)
	_sky.material = _sky_mat
	_sky.position = SKY_SIZE * Vector2(0.5, 1.0)
	_sky_port = SubViewport.new()
	_sky_port.size = Vector2i(SKY_SIZE)
	_sky_port.disable_3d = true
	_sky_port.gui_disable_input = true
	_sky_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_sky_port.add_child(_sky)
	add_child(_sky_port)
	var shown := Sprite2D.new()
	shown.texture = _sky_port.get_texture()
	shown.offset = SKY_SIZE * Vector2(0.0, -0.5)
	var sm := _material(LAYER_SHADER)
	sm.set_shader_parameter(&"span", Vector3(_sky_span.x, _sky_span.y, SKY_FADE * 0.5 + ambience.border_fade))
	sm.set_shader_parameter(&"soft", true)
	sm.set_shader_parameter(&"haze", 0.0)
	sm.set_shader_parameter(&"low_haze", 0.0)
	_add(shown, sm, Z_SKY)
	_sky_shown = shown
	_all.append(self)
	for i in ambience.layers.size():
		var l := ambience.layers[i]
		if l == null or l.texture == null:
			continue
		var h := l.texture.get_height()
		var w := (area.y - area.x) * maxf(1.0, l.speed) + SKY_SIZE.x * 2.0
		var y := 0.0 if l.pin_top else l.bottom - h
		var s := Strip.new(l.texture, Rect2(-w * 0.5, y, w, h))
		s.tiles = l.tiles
		var m := _material(EDGE_SHADER if l.front else LAYER_SHADER)
		m.set_shader_parameter(&"span", _closed_span())
		if not l.cells.is_empty():
			s.cells = l.cells
			s.borders = Vector2(span.x if _joined(0) else -INF, span.y if _joined(1) else INF)
		elif not l.cuts_end.is_empty():
			_join(s, l)
		if not l.front:
			m.set_shader_parameter(&"haze", l.haze)
			m.set_shader_parameter(&"alpha", l.alpha)
			m.set_shader_parameter(&"glow", l.glow)
			m.set_shader_parameter(&"low_haze", 0.0 if l.pin_top else 0.22)
			if l.alpha < 1.0:
				m.set_shader_parameter(&"soft", true)
				m.set_shader_parameter(&"span", soft_span(l))
		_add(s, m, Z_FRONT if l.front else Z_SKY + 1 + i)
		if l.front:
			_edges.append([s, m, _closed_span()])
		_layers.append([s, l, m, 0.0])
	if ambience.ground != null:
		_add_strip(ambience.ground, -ambience.ground_rise, Z_GROUND)
	if ambience.ground_front != null:
		_add_strip(ambience.ground_front, ambience.ground_front_bottom - ambience.ground_front.get_height(), Z_GROUND_FRONT)
	var pr := Props.new()
	pr.list = ambience.props
	pr.position.x = span.x
	pr.modulate = ambience.props_tint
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

## Yumuşak kenarlı katmanın (bulut, sis) görünür aralığı ve sönme yarı genişliği.
func soft_span(_l: AmbienceLayer) -> Vector3:
	return Vector3(area.x, area.y, CLOUD_FADE)

## O yandaki komşunun da ortamı var mı; ikisi de açık havaysa katmanlar birbirine eklenir.
func _joined(side: int) -> bool:
	return sides[side] != Edge.OPEN and ambience.open_sky and _open_neighbour[side]

## Kapalı mekân sınırında (yer altı) katmanlar çizgide düz kesilir: kesik, oradaki yapının arkasındadır.
func _closed_span() -> Vector3:
	return Vector3(
		span.x if sides[0] != Edge.OPEN and not _joined(0) else -1e6,
		span.y if sides[1] != Edge.OPEN and not _joined(1) else 1e6, 1.0)

## Katmanı bölge sınırlarında nesnelerin arasında bitirir. İki komşunun aynı hızdaki katmanları tek manzara gibi
## kayar: birleşim yeri katmanla birlikte yürür ve kamera sınırdayken tam korunun arkasındadır.
func _join(s: Strip, l: AmbienceLayer) -> void:
	s.x0 = roundf(area.x * l.speed) - SKY_SIZE.x * 2.0
	s.x1 = roundf(area.y * l.speed) + SKY_SIZE.x * 2.0
	for side in 2:
		if not _joined(side) and not (l.front and sides[side] != Edge.OPEN):
			continue
		var cut := _cut_near(span[side] * l.speed, l.cuts_end if side == 1 else l.cuts_start, s.origin, l.texture.get_width(), 1.0 if side == 1 else -1.0)
		s.ends[side] = cut.y
		if side == 1:
			s.x1 = cut.x
		else:
			s.x0 = cut.x

## `x`'e en yakın kesik (x, dip yüksekliği): komşunun içine `JOIN_SLACK`'e kadar taşmak, arada boşluk bırakmaktan iyidir.
static func _cut_near(x: float, cuts: PackedInt32Array, origin: float, w: int, dir: float) -> Vector2:
	var best := Vector2(x, 0.0)
	var score := INF
	for i in range(0, cuts.size(), 2):
		var c := origin + cuts[i]
		c += roundf((x - c) / w) * w
		for k: float in [-w, 0.0, w]:
			var d := (c + k - x) * dir
			var v := absf(d) if d > -30.0 and d <= JOIN_SLACK else absf(d) + JOIN_SLACK
			if v < score:
				score = v
				best = Vector2(c + k, cuts[i + 1])
	return best

func _add(n: Node2D, m: Material, z: int) -> void:
	n.z_as_relative = false
	n.z_index = z
	n.material = m
	add_child(n)

func _add_strip(t: Texture2D, y: float, z: int) -> void:
	var s := Strip.new(t, Rect2(area.x - 128.0, y, area.y - area.x + 256.0, t.get_height()))
	var m := _material(EDGE_SHADER)
	_add(s, m, z)
	_edges.append([s, m, Vector3(area.x, area.y, ambience.border_fade)])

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
	# Sonra gelen komşunun gökyüzü örttüyse benimki boşuna boyanmaz.
	var hidden := (sides[0] == Edge.UNDER and at.x + half.x < span.x - fade) or (sides[1] == Edge.UNDER and at.x - half.x > span.y + fade)
	var inner := (sides[0] == Edge.OPEN or at.x - half.x > span.x) and (sides[1] == Edge.OPEN or at.x + half.x < span.y)
	if _sky_wait > 0:
		_sky_wait -= 1
		_sky_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sky_shown.visible = _sky_wait == 0 and not hidden and (ambience.open_sky or not inner)
	# Kenar gölgelendiricisi yalnız sınır görünürken gerekir.
	for e: Array in _edges:
		var sp: Vector3 = e[2]
		(e[0] as Node2D).material = null if at.x - half.x > sp.x + sp.z and at.x + half.x < sp.y - sp.z else e[1]
	_sky_shown.position = Vector2(roundf(at.x), 4.0)
	for e: Array in _layers:
		var l: AmbienceLayer = e[1]
		e[3] = fposmod(float(e[3]) + l.drift * delta, float(l.texture.get_width()))
		var x := roundf((at.x) * (1.0 - l.speed) + e[3] + l.day_shift * DayNightManager.day)
		# Şerit ekranın çevresinde kalsın diye tam doku boyu kaydırılır.
		var w := float(l.texture.get_width())
		x += roundf((at.x - x) / w) * w
		var s := e[0] as Strip
		if not l.cuts_end.is_empty():
			s.position.x = roundf(at.x * (1.0 - l.speed))  # iki ucu belli şerit: çevrilmez
			continue
		s.position = Vector2(x, roundf(at.y - half.y) if l.pin_top else 0.0)
		if not s.cells.is_empty():
			s.sink(Vector2(at.x - half.x, at.x + half.x))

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
	if force or absf(h - _sky_hour) > 0.04:
		_bake_sky(p, h)
	var hz := p.color_at(p.haze_color, h) * ambience.haze_tint
	var lt := p.color_at(p.light_color, h) * ambience.light_tint
	for e: Array in _layers:
		if not (e[1] as AmbienceLayer).front:
			(e[2] as ShaderMaterial).set_shader_parameter(&"haze_color", hz)
			(e[2] as ShaderMaterial).set_shader_parameter(&"light_color", lt)
	if _border_mat != null:
		_border_mat.set_shader_parameter(&"haze_color", hz)
		_border_mat.set_shader_parameter(&"light_color", lt)

func _bake_sky(p: AmbiencePalette, h: float) -> void:
	_sky_hour = h
	for k: Array in [[&"top", p.sky_top], [&"mid", p.sky_mid], [&"horizon", p.sky_horizon]]:
		_sky_mat.set_shader_parameter(k[0], p.color_at(k[1], h) * ambience.sky_tint)
	_sky_mat.set_shader_parameter(&"sun", p.value_at(p.sun, h))
	_sky_mat.set_shader_parameter(&"stars", p.value_at(p.stars, h))
	_sky_port.render_target_update_mode = SubViewport.UPDATE_ONCE
