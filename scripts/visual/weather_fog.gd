class_name WeatherFog
extends Node2D
## Sis şeridi (A4): zemine yakın, `period` px'de tekrar eden piksel bulut kümeleri. Her katman kendi
## parallax hızıyla kayar (1.0 = dünya ile birlikte, 0 = ekrana sabit) ve rüzgârla yavaşça sürüklenir.
## Gece daha yoğun ve yüksektir (DayNightVisual.darkness). Ön katman (`front`) alçak ve daha saydamdır;
## görünen alanın tamamına hafif bir pus da çizer. DÜŞÜK kalitede yalnızca ilk katman çizilir.

## Katman başına parallax hızı (uzaktan yakına).
@export var speeds: PackedFloat32Array = PackedFloat32Array([0.3, 0.6])
@export var front := false
@export var period := 384.0
## Rüzgâr sürüklenmesi (px/sn, katman hızıyla çarpılır).
@export var drift := 6.0
@export var day_color := Color("#b4bcc4")
## Gece rengi (CanvasModulate gece mavisiyle çarpılınca soluk mavi-gri görünür).
@export var night_color := Color("#dfe8f6")
## Gündüz katman saydamlığı; gece `night_boost` kadar artar.
@export var base_alpha := 0.34
@export var night_boost := 0.6
## Bulut yüksekliği (px); gece `night_height` kadar uzar.
@export var height := 46.0
@export var night_height := 0.35
@export var haze_alpha := 0.10

var intensity := 0.0
## Katman başına desen: [[x0, x1, y, kenar mı], ...] (desen koordinatı; y zeminden yukarı, pozitif).
var _layers: Array = []
var _time := 0.0
var _view := Rect2(-320, -300, 640, 360)

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	_layers.clear()
	var rng := RandomNumberGenerator.new()
	for li in speeds.size():
		rng.seed = 31 + li * 17 + (100 if front else 0)
		var spans: Array = []
		var h := height * (0.55 if front else (0.8 + 0.25 * float(li)))
		var x := 0.0
		while x < period:
			var w := rng.randf_range(48.0, 110.0)
			var top := rng.randf_range(0.55, 1.0) * h
			_puff(spans, x, w, top)
			x += w * rng.randf_range(0.55, 0.9)
		_layers.append(spans)

## Basamaklı yarım elips: alt satırlar geniş, üst satırlar dar (4 px'lik basamaklar).
func _puff(spans: Array, x: float, w: float, top: float) -> void:
	var steps := maxi(2, int(top / 4.0))
	for s in steps:
		var t := float(s) / float(steps)
		var half := w * 0.5 * sqrt(maxf(1.0 - t * t, 0.0))
		var cx := x + w * 0.5
		spans.append([floorf(cx - half), floorf(cx + half), floorf(t * top), s == steps - 1])

func visible_layers() -> int:
	return 1 if PerfQuality.level() <= int(Settings.Quality.LOW) else speeds.size()

func set_intensity(v: float) -> void:
	intensity = v
	var on := v > 0.001
	if visible != on:
		visible = on
	set_process(on)
	if on:
		queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_view = WeatherVisual.view_rect(self)
	queue_redraw()

func _darkness() -> float:
	return clampf(DayNightVisual.darkness, 0.0, 1.0)

## Gece yoğunluk çarpanı (testler için).
func density() -> float:
	return intensity * (1.0 + night_boost * _darkness())

func _draw() -> void:
	if intensity <= 0.001:
		return
	var dark := _darkness()
	var col := day_color.lerp(night_color, dark)
	var hscale := 1.0 + night_height * dark
	var cam_x := _view.position.x + _view.size.x * 0.5
	if front and haze_alpha > 0.0:
		var hz := col
		hz.a = haze_alpha * density()
		draw_rect(_view, hz)
	var n := mini(visible_layers(), _layers.size())
	for li in n:
		var f := speeds[li]
		var a := clampf(base_alpha * density() * (0.7 if front else 1.0), 0.0, 0.85)
		var c := col
		c.a = a
		var edge := col
		edge.a = a * 0.5
		# desen başlangıcı: f = 1 dünyaya, f = 0 ekrana sabit
		var shift := fposmod(-cam_x * f + _time * drift * f, period)
		var start := _view.position.x + shift - period
		var tiles := int(ceil(_view.size.x / period)) + 2
		for k in tiles:
			var ox := floorf(start + float(k) * period)
			for sp in _layers[li]:
				var y0 := -floorf((float(sp[2]) + 4.0) * hscale)
				var y1 := -floorf(float(sp[2]) * hscale)
				draw_rect(Rect2(ox + float(sp[0]), y0, float(sp[1]) - float(sp[0]), y1 - y0), edge if sp[3] else c)
