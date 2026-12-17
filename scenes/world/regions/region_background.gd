class_name RegionBackground
extends Node2D
## Bölgenin yer tutucu parallax arka planı (ART-BIBLE 8, GDD 13.2).
## Üç katman: uzak siluet (0,10), orta-uzak (0,30), orta (0,60). Gökyüzü (0,0) haritanın `Sky`
## düğümüdür; oyun alanı 1,00. Her katman `period` px'de tekrar eden dikdörtgen siluetlerden oluşur
## ve yalnızca bölgenin x aralığına kırpılarak çizilir: iki bölgenin sınırında her biri kendi
## tarafını çizer. Doku yok; tek düğüm, kamera kıpırdayınca yeniden çizilir (mobil bütçesi).
## Bölge uzaktayken RegionManager onu gizler ve işlemeyi durdurur.

enum Style { SETTLEMENT, TOWN, FOREST, MILITARY }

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

## Stil başına varsayılan renkler (palet: assets/palette). Uzak katmanlar gökyüzüne yakın, açık.
const STYLE_COLORS := {
	Style.SETTLEMENT: [Color("#8aa0a8"), Color("#6a5f72"), Color("#4a3526")],
	Style.TOWN: [Color("#9aa6b0"), Color("#6a5f72"), Color("#433a52")],
	Style.FOREST: [Color("#7f9a86"), Color("#4f7a44"), Color("#2f4a33")],
	Style.MILITARY: [Color("#97a084"), Color("#6f8574"), Color("#4a5a52")],
}
const STYLE_DETAILS := {
	Style.SETTLEMENT: [Color("#9a8f95"), Color("#433a52"), Color("#2a1f1a")],
	Style.TOWN: [Color("#cfc4b8"), Color("#2b2438"), Color("#1a1626")],
	Style.FOREST: [Color("#86a85a"), Color("#2f4a33"), Color("#1e2b22")],
	Style.MILITARY: [Color("#9db0a0"), Color("#3b4650"), Color("#2c3a36")],
}

## Katman başına şekiller: [[Rect2, ayrıntı mı (bool)], ...]; Rect2 desen koordinatında (y yukarı negatif).
var _layers: Array = []
var _last_cam_x := INF

func _ready() -> void:
	_build()

func _process(_delta: float) -> void:
	var cx := _camera_x()
	if absf(cx - _last_cam_x) >= 0.5:
		_last_cam_x = cx
		queue_redraw()

func layer_count() -> int:
	return _layers.size()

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

func _draw() -> void:
	if _layers.is_empty():
		return
	var rr := _region_range()
	var cam_x := _last_cam_x if not is_inf(_last_cam_x) else _camera_x()
	var half := _half_view_width()
	var vmin := maxf(cam_x - half, rr.x)
	var vmax := minf(cam_x + half, rr.y)
	if vmin >= vmax:
		return
	var center := (rr.x + rr.y) * 0.5 if not is_inf(rr.x) else 0.0
	var origin := global_position.x
	var base := rr.x if not is_inf(rr.x) else 0.0
	var colors := _colors(layer_colors, STYLE_COLORS)
	var details := _colors(detail_colors, STYLE_DETAILS)
	for i in _layers.size():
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
				draw_rect(Rect2(x0 - origin, rect.position.y, x1 - x0, rect.size.y), col)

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
