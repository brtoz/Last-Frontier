class_name RegionBackground
extends Node2D
## Bölgenin yer tutucu parallax arka planı (ART-BIBLE 8, GDD 13.2).
## Üç katman: uzak siluet (0,10), orta-uzak (0,30), orta (0,60). Gökyüzü (0,0) haritanın `Sky`
## düğümüdür; oyun alanı 1,00. Her katman `period` px'de tekrar eden dikdörtgen siluetlerden oluşur
## ve yalnızca bölgenin x aralığına kırpılarak çizilir: iki bölgenin sınırında her biri kendi
## tarafını çizer. Doku yok; tek düğüm, kamera kıpırdayınca yeniden çizilir (mobil bütçesi).
## Bölge uzaktayken RegionManager onu gizler ve işlemeyi durdurur.
## Aşama 7 (S): `assets/environment/<bölge>/layer_<n>.png` dokuları varsa çizim yerine onlar
## kullanılır (n = 0 gökyüzü, kameraya sabit; 1.. uzaktan yakına parallax, ART-BIBLE 8). Doku alt
## kenarı zemindir (y = 0), yatayda doku genişliğinde tekrar eder. Görünen parallax katman sayısı
## grafik kalitesine bağlı (düşük 1, orta 2, yüksek hepsi; uzak katmanlar önce); gökyüzü hep çizilir.

## Aşama 6 (P): HOSPITAL, INDUSTRIAL, UNDERGROUND (Yer Altı Tesisi girişi), CITY (Şehir Merkezi),
## SHELTER (Son Sığınak). Yeni stiller sona eklenir (sahnelerdeki sayısal değerler değişmesin).
enum Style { SETTLEMENT, TOWN, FOREST, MILITARY, HOSPITAL, INDUSTRIAL, UNDERGROUND, CITY, SHELTER }

## Bölgenin bütün ortamı (gökyüzü, katmanlar, zemin, ön plan, süs). Doluysa aşağıdaki siluet ve doku katmanları
## çizilmez, yerini `RegionAmbienceView` alır.
@export var ambience: RegionAmbience
## Siluet türü (bölgeye göre).
@export var style: Style = Style.SETTLEMENT
## Katman renkleri, uzaktan yakına (3 renk). Boşsa stilin varsayılanı.
@export var layer_colors: PackedColorArray = PackedColorArray()
## Pencere/ayrıntı rengi, uzaktan yakına (3 renk). Boşsa stilin varsayılanı.
@export var detail_colors: PackedColorArray = PackedColorArray()
## Katman hızları, uzaktan yakına (ART-BIBLE 8).
@export var layer_speeds: PackedFloat32Array = PackedFloat32Array([0.10, 0.30, 0.60])
## Katmanların en büyük yükseklikleri (px), uzaktan yakına (ART-BIBLE 8: 160, 144, 128).
@export var layer_heights: PackedFloat32Array = PackedFloat32Array([160.0, 144.0, 128.0])
## Desenin tekrar genişliği (px).
@export var period := 512.0
## Rastgele siluet tohumu (bölgeler birbirinden farklı görünsün).
@export var seed_value := 1
## Doku katmanlarının hızları, katman numarasına göre (0 gökyüzü, 1-3 ART-BIBLE 8).
@export var texture_speeds: PackedFloat32Array = PackedFloat32Array([0.0, 0.10, 0.30, 0.60, 0.80])
## Doku klasörü kimliği; boşsa üst Region'un `id`'si.
@export var region_id := ""
## Komşu bölgeyle geçiş genişliğinin yarısı (px); 0: eski sert kesik.
@export var blend_width := 96.0
## Geçiş şeridi sayısı (saydamlık basamakları).
const BLEND_STEPS := 12
## Aranacak en yüksek katman numarası.
const MAX_TEXTURE_LAYERS := 6

## Stil başına varsayılan renkler (palet: assets/palette). Uzak katmanlar gökyüzüne yakın, açık.
const STYLE_COLORS := {
	Style.SETTLEMENT: [Color("#8aa0a8"), Color("#6a5f72"), Color("#4a3526")],
	Style.TOWN: [Color("#9aa6b0"), Color("#6a5f72"), Color("#433a52")],
	Style.FOREST: [Color("#7f9a86"), Color("#4f7a44"), Color("#2f4a33")],
	Style.MILITARY: [Color("#97a084"), Color("#6f8574"), Color("#4a5a52")],
	Style.HOSPITAL: [Color("#a9b4bc"), Color("#9a8f95"), Color("#6a5f72")],
	Style.INDUSTRIAL: [Color("#9a8f95"), Color("#6e4e34"), Color("#3b4650")],
	Style.UNDERGROUND: [Color("#7f93a0"), Color("#433a52"), Color("#2b2438")],
	Style.CITY: [Color("#8a96a8"), Color("#433a52"), Color("#1a1626")],
	Style.SHELTER: [Color("#97a084"), Color("#6a5f72"), Color("#3b4650")],
}
const STYLE_DETAILS := {
	Style.SETTLEMENT: [Color("#9a8f95"), Color("#433a52"), Color("#2a1f1a")],
	Style.TOWN: [Color("#cfc4b8"), Color("#2b2438"), Color("#1a1626")],
	Style.FOREST: [Color("#86a85a"), Color("#2f4a33"), Color("#1e2b22")],
	Style.MILITARY: [Color("#9db0a0"), Color("#3b4650"), Color("#2c3a36")],
	Style.HOSPITAL: [Color("#cfc4b8"), Color("#2f4f7a"), Color("#b8323c")],
	Style.INDUSTRIAL: [Color("#c9a46a"), Color("#2a1f1a"), Color("#e8923a")],
	Style.UNDERGROUND: [Color("#9a8f95"), Color("#1a1626"), Color("#f5c542")],
	Style.CITY: [Color("#cfc4b8"), Color("#1a1626"), Color("#0d0b14")],
	Style.SHELTER: [Color("#9db0a0"), Color("#cfc4b8"), Color("#7f93a0")],
}

## Katman başına şekiller: [[Rect2, ayrıntı mı (bool)], ...]; Rect2 desen koordinatında (y yukarı negatif).
var _layers: Array = []
var _last_cam_x := INF
## Gökyüzü dokusu (layer_0) ve parallax dokuları (layer_1..), yoksa boş.
var _sky_texture: Texture2D
var _textures: Array[Texture2D] = []

## `ambience`'ı çizen düğüm (ortamı yoksa ya da bölge uzaktaysa null).
var view: RegionAmbienceView
## Kamera bölgeye bu kadar yakınsa dokular beklenerek yüklenir (ışınlanma, kayıt açılışı); uzaksa arka planda.
const LOAD_NOW := 700.0

func _ready() -> void:
	_build()
	if ambience == null:
		load_textures()
	else:
		wake()
		var region := get_parent() as Region
		if region != null:
			region.active_changed.connect(_on_region_active)
	_order_by_position.call_deferred()
	if not EventBus.settings_changed.is_connected(queue_redraw):
		EventBus.settings_changed.connect(queue_redraw)

## Sağdaki bölgenin arka planı soldakinin üstüne çizilsin (sınır geçişi için): z sırası konumdan.
func _order_by_position() -> void:
	var rr := _region_range()
	if is_inf(rr.x) or blend_width <= 0.0:
		return
	z_index += clampi(roundi((rr.x + rr.y) * 0.5 / maxf(rr.y - rr.x, 1.0)), -20, 20)

## Ortam düğümünü kurar; dokuları bırakılmışsa geri alır (bekler).
func wake() -> void:
	set_process(false)
	ambience.restore()
	if view == null:
		view = RegionAmbienceView.create(ambience, _region_range())
		add_child(view)

## Uzak bölgenin ortamı bellekten çıkar (kalan bölgeler: liderin çevresi ve yerleşim).
func sleep() -> void:
	set_process(false)
	if view != null:
		view.free()
		view = null
	ambience.release()

func _on_region_active(active: bool) -> void:
	if not active:
		sleep()
	elif view == null:
		ambience.request()
		set_process(true)

func _process(_delta: float) -> void:
	if ambience != null:
		var rr := _region_range()
		var x := _camera_x()
		if maxf(rr.x - x, x - rr.y) < LOAD_NOW or ambience.ready_to_restore():
			wake()
		return
	var cx := _camera_x()
	if absf(cx - _last_cam_x) >= 0.5:
		_last_cam_x = cx
		queue_redraw()

func layer_count() -> int:
	return _layers.size()

## Doku klasörünün kimliği.
func texture_region_id() -> String:
	if region_id != "":
		return region_id
	var r := get_parent() as Region
	return String(r.id) if r else ""

static func texture_path(id: String, n: int) -> String:
	return "res://assets/environment/%s/layer_%d.png" % [id, n]

## Bölgenin doku katmanlarını yükler (layer_1'den başlayıp ilk eksikte durur).
func load_textures() -> void:
	_sky_texture = null
	_textures.clear()
	var id := texture_region_id()
	if id == "":
		return
	var p0 := texture_path(id, 0)
	if ResourceLoader.exists(p0):
		_sky_texture = load(p0) as Texture2D
	for n in range(1, MAX_TEXTURE_LAYERS + 1):
		var p := texture_path(id, n)
		if not ResourceLoader.exists(p):
			break
		var t := load(p) as Texture2D
		if t:
			_textures.append(t)
	queue_redraw()

## Doku katmanı kullanılıyor mu (yoksa yer tutucu çizim).
func uses_textures() -> bool:
	return not _textures.is_empty()

func texture_layer_count() -> int:
	return _textures.size()

## Kaliteye göre çizilen parallax katman sayısı.
func visible_layer_count() -> int:
	if view != null:
		return view.visible_layer_count()
	var total := _textures.size() if uses_textures() else _layers.size()
	return VisualKit.parallax_layers(total)

func _camera_x() -> float:
	var vp := get_viewport()
	if vp == null:
		return 0.0
	var cam := vp.get_camera_2d()
	if cam:
		return cam.get_screen_center_position().x
	var inv := get_canvas_transform().affine_inverse()
	return (inv * (vp.get_visible_rect().size * 0.5)).x

func _half_view_width() -> float:
	var vp := get_viewport()
	if vp == null:
		return 320.0
	var zoom := 1.0
	var cam := vp.get_camera_2d()
	if cam:
		zoom = cam.zoom.x
	return vp.get_visible_rect().size.x * 0.5 / maxf(zoom, 0.01) + 16.0

## Bölgenin dünya x aralığı (ebeveyn Region; yoksa düğümün kendisi ve sonsuz genişlik).
func _region_range() -> Vector2:
	var r := get_parent() as Region
	if r:
		return Vector2(r.x_min(), r.x_max())
	return Vector2(-INF, INF)

## Ortamı olan bölge hiçbir an yer tutucu çizmez: uykuda ve uyanırken `view` henüz yokken de.
func draws_placeholder() -> bool:
	return ambience == null

func _draw() -> void:
	if not draws_placeholder():
		return
	var rr := _region_range()
	var cam_x := _last_cam_x if not is_inf(_last_cam_x) else _camera_x()
	var half := _half_view_width()
	var view_min := floorf(cam_x - half)
	var view_max := ceilf(cam_x + half)
	if is_inf(rr.x) or blend_width <= 0.0:
		_draw_span(rr, cam_x, maxf(view_min, rr.x), minf(view_max, rr.y), 1.0)
		return
	# Bölge sınırında sert kesik olmasın: bu bölge sağ komşusunun içine `blend_width` kadar taşar
	# (tam opak), sol sınırında ise 2 × blend_width boyunca şeritler hâlinde belirir. Sağdaki bölge
	# soldakinin üstüne çizilir (z sırası _ready'de konumdan), böylece iki arka plan birbirine geçer.
	var ramp_min := rr.x - blend_width
	var ramp_max := rr.x + blend_width
	var step := (ramp_max - ramp_min) / float(BLEND_STEPS)
	for i in BLEND_STEPS:
		var x0 := ramp_min + step * i
		_draw_span(rr, cam_x, maxf(view_min, floorf(x0)), minf(view_max, floorf(x0 + step)), (float(i) + 0.5) / float(BLEND_STEPS))
	_draw_span(rr, cam_x, maxf(view_min, floorf(ramp_max)), minf(view_max, rr.y + blend_width), 1.0)

## Bölgenin katmanlarını [vmin, vmax) dünya aralığına kırparak, verilen saydamlıkla çizer.
func _draw_span(rr: Vector2, cam_x: float, vmin: float, vmax: float, alpha: float) -> void:
	if vmin >= vmax:
		return
	var center := (rr.x + rr.y) * 0.5 if not is_inf(rr.x) else 0.0
	var origin := global_position.x
	var base := rr.x if not is_inf(rr.x) else 0.0
	var mod := Color(1, 1, 1, alpha)
	if _sky_texture:
		_draw_texture_layer(_sky_texture, _texture_speed(0), cam_x, center, base, origin, vmin, vmax, mod)
	if uses_textures():
		for i in visible_layer_count():
			_draw_texture_layer(_textures[i], _texture_speed(i + 1), cam_x, center, base, origin, vmin, vmax, mod)
		return
	if _layers.is_empty():
		return
	var colors := _colors(layer_colors, STYLE_COLORS)
	var details := _colors(detail_colors, STYLE_DETAILS)
	for i in mini(visible_layer_count(), _layers.size()):
		var speed := layer_speeds[i] if i < layer_speeds.size() else 1.0
		var shift := roundf((cam_x - center) * (1.0 - speed))
		var u0 := vmin - base - shift
		var u1 := vmax - base - shift
		var k0 := floori(u0 / period)
		var k1 := floori(u1 / period)
		for k in range(k0, k1 + 1):
			var off := base + float(k) * period + shift
			for shape: Array in _layers[i]:
				var rect: Rect2 = shape[0]
				var x0 := maxf(off + rect.position.x, vmin)
				var x1 := minf(off + rect.position.x + rect.size.x, vmax)
				if x1 <= x0:
					continue
				var col: Color = details[i] if shape[1] else colors[i]
				col.a *= alpha
				draw_rect(Rect2(x0 - origin, rect.position.y, x1 - x0, rect.size.y), col)

func _texture_speed(n: int) -> float:
	return texture_speeds[n] if n < texture_speeds.size() else 1.0

## Dokuyu bölge aralığına kırparak yatayda tekrarlar; alt kenarı y = 0. Konumlar tam sayı.
func _draw_texture_layer(tex: Texture2D, speed: float, cam_x: float, center: float, base: float,
		origin: float, vmin: float, vmax: float, mod := Color.WHITE) -> void:
	var w := tex.get_width()
	var h := tex.get_height()
	if w <= 0 or h <= 0:
		return
	var period_px := float(w)
	var shift := roundf((cam_x - center) * (1.0 - speed))
	var k0 := floori((vmin - base - shift) / period_px)
	var k1 := floori((vmax - base - shift) / period_px)
	for k in range(k0, k1 + 1):
		var off := base + float(k) * period_px + shift
		var x0 := maxf(off, vmin)
		var x1 := minf(off + period_px, vmax)
		if x1 <= x0:
			continue
		draw_texture_rect_region(tex, Rect2(x0 - origin, -h, x1 - x0, h), Rect2(x0 - off, 0, x1 - x0, h), mod)

func _colors(custom: PackedColorArray, defaults: Dictionary) -> Array:
	var out: Array = (defaults[style] as Array).duplicate()
	for i in mini(custom.size(), out.size()):
		out[i] = custom[i]
	return out

# --- Siluet üretimi ---
func _build() -> void:
	_layers.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in layer_heights.size():
		var h := layer_heights[i]
		var shapes: Array = []
		match style:
			Style.FOREST:
				_forest(shapes, rng, i, h)
			Style.TOWN:
				_town(shapes, rng, i, h)
			Style.MILITARY:
				_military(shapes, rng, i, h)
			Style.HOSPITAL:
				_hospital(shapes, rng, i, h)
			Style.INDUSTRIAL:
				_industrial(shapes, rng, i, h)
			Style.UNDERGROUND:
				_underground(shapes, rng, i, h)
			Style.CITY:
				_city(shapes, rng, i, h)
			Style.SHELTER:
				_shelter(shapes, rng, i, h)
			_:
				_settlement(shapes, rng, i, h)
		_layers.append(shapes)

## y = 0 tabanlı dikdörtgen (yukarı doğru `h` yüksekliğinde).
static func _r(x: float, w: float, h: float) -> Rect2:
	return Rect2(x, -h, w, h)

## Basamaklı tepe/dağ silueti (piksel görünümlü).
func _hills(shapes: Array, rng: RandomNumberGenerator, max_h: float, step: float) -> void:
	var x := 0.0
	var h := max_h * 0.4
	while x < period:
		var w := minf(step, period - x)
		h = clampf(h + rng.randf_range(-max_h * 0.15, max_h * 0.15), max_h * 0.2, max_h)
		shapes.append([_r(x, w, h), false])
		x += w

func _settlement(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	match layer:
		0:
			_hills(shapes, rng, h * 0.6, 32.0)
		1:
			var x := 0.0
			while x < period - 48.0:
				var w := rng.randf_range(32.0, 64.0)
				var bh := rng.randf_range(h * 0.3, h * 0.6)
				shapes.append([_r(x, w, bh), false])
				x += w + rng.randf_range(40.0, 96.0)
			# Elektrik direkleri
			for px in [80.0, 336.0]:
				shapes.append([_r(px, 4.0, h * 0.8), false])
				shapes.append([Rect2(px - 10.0, -h * 0.8, 24.0, 3.0), false])
		_:
			var x := 16.0
			while x < period - 32.0:
				var th := rng.randf_range(h * 0.35, h * 0.7)
				shapes.append([_r(x + 8.0, 6.0, th * 0.4), true])
				shapes.append([Rect2(x, -th, 22.0, th * 0.65), false])
				x += rng.randf_range(90.0, 160.0)

func _forest(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	match layer:
		0:
			_hills(shapes, rng, h * 0.75, 24.0)
		_:
			var x := 0.0
			var gap := 28.0 if layer == 1 else 40.0
			while x < period - 24.0:
				var th := rng.randf_range(h * 0.5, h)
				var w := rng.randf_range(16.0, 32.0)
				# Gövde + üç basamaklı çam tacı
				shapes.append([_r(x + w * 0.5 - 2.0, 4.0, th * 0.3), true])
				shapes.append([Rect2(x, -th * 0.55, w, th * 0.3), false])
				shapes.append([Rect2(x + w * 0.2, -th * 0.8, w * 0.6, th * 0.27), false])
				shapes.append([Rect2(x + w * 0.4, -th, w * 0.2, th * 0.22), false])
				x += w + rng.randf_range(4.0, gap)

func _town(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			while x < period:
				var w := minf(rng.randf_range(24.0, 56.0), period - x)
				shapes.append([_r(x, w, rng.randf_range(h * 0.35, h)), false])
				x += w
		1:
			while x < period - 40.0:
				var w := rng.randf_range(48.0, 80.0)
				var bh := rng.randf_range(h * 0.4, h * 0.85)
				shapes.append([_r(x, w, bh), false])
				# Pencereler (karanlık)
				var wy := -bh + 10.0
				while wy < -16.0:
					shapes.append([Rect2(x + 8.0, wy, 6.0, 6.0), true])
					shapes.append([Rect2(x + w - 14.0, wy, 6.0, 6.0), true])
					wy += 20.0
				x += w + rng.randf_range(16.0, 56.0)
		_:
			while x < period - 32.0:
				if rng.randf() < 0.5:
					# Yıkık duvar
					var w := rng.randf_range(40.0, 96.0)
					shapes.append([_r(x, w, rng.randf_range(16.0, 40.0)), false])
					shapes.append([_r(x + w * 0.3, w * 0.25, rng.randf_range(40.0, h * 0.6)), false])
					x += w
				else:
					# Terk edilmiş araç
					shapes.append([_r(x, 64.0, 16.0), false])
					shapes.append([Rect2(x + 12.0, -28.0, 36.0, 12.0), false])
					shapes.append([Rect2(x + 16.0, -26.0, 12.0, 8.0), true])
					x += 64.0
				x += rng.randf_range(48.0, 120.0)

func _military(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			_hills(shapes, rng, h * 0.9, 40.0)
		1:
			while x < period - 64.0:
				if rng.randf() < 0.5:
					# Telsiz kulesi
					var th := rng.randf_range(h * 0.6, h)
					shapes.append([_r(x + 10.0, 4.0, th), false])
					shapes.append([Rect2(x, -th * 0.7, 24.0, 3.0), false])
					shapes.append([Rect2(x + 10.0, -th - 3.0, 4.0, 3.0), true])
					x += 24.0
				else:
					# Hangar
					var w := rng.randf_range(64.0, 112.0)
					shapes.append([_r(x, w, h * 0.35), false])
					shapes.append([Rect2(x + 8.0, -h * 0.45, w - 16.0, h * 0.1), false])
					shapes.append([_r(x + w * 0.35, w * 0.3, h * 0.25), true])
					x += w
				x += rng.randf_range(48.0, 120.0)
		_:
			while x < period - 48.0:
				if rng.randf() < 0.5:
					# Kum torbası siperi
					var w := rng.randf_range(48.0, 80.0)
					shapes.append([_r(x, w, 12.0), false])
					shapes.append([_r(x + 6.0, w - 12.0, 20.0), false])
					x += w
				else:
					# Çadır + tel örgü direği
					shapes.append([_r(x, 48.0, 20.0), false])
					shapes.append([Rect2(x + 8.0, -30.0, 32.0, 10.0), false])
					shapes.append([_r(x + 20.0, 8.0, 14.0), true])
					shapes.append([_r(x + 64.0, 3.0, 36.0), false])
					shapes.append([Rect2(x + 64.0, -30.0, 40.0, 2.0), false])
					x += 104.0
				x += rng.randf_range(40.0, 96.0)

## Pencere sırası: (x, y) sol üstten başlayarak `cols` x `rows` kare pencere (ayrıntı rengi).
func _windows(shapes: Array, x: float, top: float, w: float, bottom: float, size: float, gap: float) -> void:
	var wy := top + gap
	while wy + size < bottom - gap:
		var wx := x + gap
		while wx + size <= x + w - gap:
			shapes.append([Rect2(wx, wy, size, size), true])
			wx += size + gap
		wy += size + gap

func _hospital(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			# Uzak şehir silueti, düz damlar.
			while x < period:
				var w := minf(rng.randf_range(32.0, 72.0), period - x)
				shapes.append([_r(x, w, rng.randf_range(h * 0.3, h * 0.75)), false])
				x += w
		1:
			# Hastane blokları: geniş, çok katlı, düzenli pencereler; çatıda haç levhası.
			while x < period - 96.0:
				var w := rng.randf_range(96.0, 160.0)
				var bh := rng.randf_range(h * 0.6, h * 0.9)
				shapes.append([_r(x, w, bh), false])
				_windows(shapes, x, -bh, w, 0.0, 6.0, 8.0)
				if rng.randf() < 0.5:
					var cx := x + w * 0.5
					shapes.append([Rect2(cx - 2.0, -bh - 14.0, 4.0, 12.0), true])
					shapes.append([Rect2(cx - 6.0, -bh - 10.0, 12.0, 4.0), true])
				x += w + rng.randf_range(24.0, 72.0)
		_:
			# Ambulans, sedye, devrik çit.
			while x < period - 64.0:
				if rng.randf() < 0.5:
					shapes.append([_r(x, 56.0, 24.0), false])
					shapes.append([Rect2(x + 36.0, -32.0, 20.0, 8.0), false])
					shapes.append([Rect2(x + 8.0, -18.0, 20.0, 4.0), true])
					x += 56.0
				else:
					shapes.append([_r(x, 72.0, 3.0), false])
					var px := x
					while px < x + 72.0:
						shapes.append([_r(px, 2.0, 22.0), false])
						px += 12.0
					x += 72.0
				x += rng.randf_range(48.0, 112.0)

func _industrial(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			# Fabrika bacaları ve testere dişi çatılar (uzak).
			while x < period:
				var w := minf(rng.randf_range(40.0, 80.0), period - x)
				var bh := rng.randf_range(h * 0.25, h * 0.5)
				shapes.append([_r(x, w, bh), false])
				if rng.randf() < 0.4:
					shapes.append([_r(x + w * 0.5, 8.0, rng.randf_range(h * 0.7, h)), false])
				x += w
		1:
			# Testere dişi çatılı hangarlar, silolar, vinç.
			while x < period - 80.0:
				var pick := rng.randf()
				if pick < 0.45:
					var w := rng.randf_range(96.0, 144.0)
					var bh := h * 0.4
					shapes.append([_r(x, w, bh), false])
					var tx := x
					while tx < x + w - 8.0:
						shapes.append([Rect2(tx, -bh - 12.0, 8.0, 12.0), false])
						shapes.append([Rect2(tx + 8.0, -bh - 6.0, 8.0, 6.0), false])
						shapes.append([Rect2(tx + 2.0, -bh - 10.0, 4.0, 4.0), true])
						tx += 24.0
					x += w
				elif pick < 0.75:
					# Silo ikilisi.
					var sh := rng.randf_range(h * 0.55, h * 0.8)
					shapes.append([_r(x, 24.0, sh), false])
					shapes.append([_r(x + 28.0, 24.0, sh * 0.85), false])
					shapes.append([Rect2(x + 4.0, -sh + 8.0, 16.0, 3.0), true])
					x += 52.0
				else:
					# Vinç.
					var ch := rng.randf_range(h * 0.8, h)
					shapes.append([_r(x + 12.0, 6.0, ch), false])
					shapes.append([Rect2(x - 24.0, -ch, 88.0, 4.0), false])
					shapes.append([Rect2(x + 52.0, -ch + 4.0, 2.0, 28.0), true])
					x += 64.0
				x += rng.randf_range(32.0, 88.0)
		_:
			# Varil yığınları, konteynerler, boru hattı.
			while x < period - 48.0:
				if rng.randf() < 0.5:
					shapes.append([_r(x, 64.0, 28.0), false])
					shapes.append([Rect2(x + 4.0, -24.0, 56.0, 2.0), true])
					shapes.append([Rect2(x + 4.0, -12.0, 56.0, 2.0), true])
					x += 64.0
				else:
					for i in rng.randi_range(2, 4):
						shapes.append([_r(x + float(i) * 12.0, 10.0, 14.0), true])
					shapes.append([Rect2(x, -36.0, 80.0, 4.0), false])
					x += 80.0
				x += rng.randf_range(40.0, 104.0)

func _underground(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			# Kayalık sırt: tesis bir tepenin içine gömülü.
			_hills(shapes, rng, h, 24.0)
		1:
			# Beton bunker girişleri, havalandırma kuleleri, uyarı lambaları.
			while x < period - 72.0:
				if rng.randf() < 0.55:
					var w := rng.randf_range(80.0, 128.0)
					var bh := h * 0.35
					shapes.append([_r(x, w, bh), false])
					shapes.append([Rect2(x - 8.0, -bh - 6.0, w + 16.0, 6.0), false])
					shapes.append([_r(x + w * 0.35, w * 0.3, bh * 0.7), true])
					x += w
				else:
					var vh := rng.randf_range(h * 0.45, h * 0.7)
					shapes.append([_r(x, 16.0, vh), false])
					shapes.append([Rect2(x - 4.0, -vh - 4.0, 24.0, 4.0), false])
					shapes.append([Rect2(x + 6.0, -vh - 8.0, 4.0, 4.0), true])
					x += 24.0
				x += rng.randf_range(40.0, 112.0)
		_:
			# Güvenlik çiti ve uyarı tabelaları.
			while x < period - 32.0:
				shapes.append([_r(x, 3.0, 40.0), false])
				shapes.append([Rect2(x, -40.0, 64.0, 2.0), false])
				shapes.append([Rect2(x, -24.0, 64.0, 2.0), false])
				if rng.randf() < 0.4:
					shapes.append([Rect2(x + 24.0, -34.0, 16.0, 12.0), true])
				x += 64.0 + rng.randf_range(0.0, 64.0)

func _city(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			# Gökdelen silueti; bazıları yıkık (eğik tepe).
			while x < period:
				var w := minf(rng.randf_range(20.0, 48.0), period - x)
				var bh := rng.randf_range(h * 0.5, h)
				shapes.append([_r(x, w, bh), false])
				if rng.randf() < 0.3:
					shapes.append([Rect2(x, -bh - 8.0, w * 0.5, 8.0), false])
				x += w + rng.randf_range(0.0, 12.0)
		1:
			# Yüksek bloklar, sönük pencereler, kopuk dış cephe.
			while x < period - 48.0:
				var w := rng.randf_range(48.0, 88.0)
				var bh := rng.randf_range(h * 0.65, h)
				shapes.append([_r(x, w, bh), false])
				_windows(shapes, x, -bh, w, -12.0, 4.0, 8.0)
				if rng.randf() < 0.5:
					shapes.append([Rect2(x + w - 16.0, -bh - 12.0, 16.0, 12.0), false])
				x += w + rng.randf_range(8.0, 40.0)
		_:
			# Yanmış otobüs, devrik araçlar, moloz yığını, sokak lambası.
			while x < period - 48.0:
				var pick := rng.randf()
				if pick < 0.35:
					shapes.append([_r(x, 96.0, 28.0), false])
					for i in 6:
						shapes.append([Rect2(x + 6.0 + float(i) * 15.0, -24.0, 10.0, 8.0), true])
					x += 96.0
				elif pick < 0.7:
					shapes.append([_r(x, 24.0, 12.0), false])
					shapes.append([_r(x + 16.0, 40.0, 24.0), false])
					shapes.append([_r(x + 48.0, 20.0, 8.0), false])
					x += 72.0
				else:
					shapes.append([_r(x, 3.0, 64.0), false])
					shapes.append([Rect2(x, -64.0, 14.0, 3.0), false])
					x += 16.0
				x += rng.randf_range(32.0, 96.0)

func _shelter(shapes: Array, rng: RandomNumberGenerator, layer: int, h: float) -> void:
	var x := 0.0
	match layer:
		0:
			_hills(shapes, rng, h * 0.7, 48.0)
		1:
			# Karantina hattı: yüksek beton duvar, gözetleme kuleleri, anten.
			var wall_h := h * 0.35
			shapes.append([_r(0.0, period, wall_h), false])
			while x < period - 32.0:
				var th := rng.randf_range(h * 0.6, h * 0.8)
				shapes.append([_r(x + 8.0, 4.0, th), false])
				shapes.append([Rect2(x, -th, 20.0, 12.0), false])
				shapes.append([Rect2(x + 4.0, -th + 3.0, 12.0, 4.0), true])
				x += rng.randf_range(120.0, 200.0)
			shapes.append([_r(period * 0.6, 3.0, h), false])
			shapes.append([Rect2(period * 0.6 - 10.0, -h, 23.0, 2.0), true])
		_:
			# Çadırlar, jeneratör, beton bariyerler.
			while x < period - 48.0:
				if rng.randf() < 0.5:
					shapes.append([_r(x, 56.0, 18.0), false])
					shapes.append([Rect2(x + 8.0, -28.0, 40.0, 10.0), false])
					shapes.append([Rect2(x + 24.0, -14.0, 8.0, 14.0), true])
					x += 56.0
				else:
					for i in 3:
						shapes.append([_r(x + float(i) * 22.0, 18.0, 14.0), false])
						shapes.append([Rect2(x + float(i) * 22.0, -10.0, 18.0, 2.0), true])
					x += 66.0
				x += rng.randf_range(40.0, 104.0)
