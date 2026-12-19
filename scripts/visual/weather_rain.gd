class_name WeatherRain
extends Node2D
## Yağmur (A4): görünen alanda eğik 1 px çizgiler, zemine düşen damlada kısa sıçrama ve hafif
## karanlık filtre. WeatherVisual yönetir (`set_intensity`). Tek düğüm, tek çizim çağrısı grubu.
## Damla sayısı: `base_drops` × PerfQuality parçacık çarpanı; DÜŞÜK kalitede `low_quality_drops`.

@export var base_drops := 160
@export var low_quality_drops := 20
## Damla hızı (px/sn); x negatif: rüzgâr soldan sağa değil, sağdan sola eğer.
@export var velocity := Vector2(-70.0, 430.0)
@export var speed_jitter := 0.25
@export var drop_length := 7.0
@export var drop_color := Color("#a9c0d0")
## Karanlık filtre (yağmurlu hava).
@export var filter_color := Color(0.10, 0.12, 0.20, 0.26)
@export var splash_life := 0.12
@export var splash_color := Color("#c8d8f0")

var intensity := 0.0
## Damlalar: x, y görünen alanın sol üstüne göre (px); hız çarpanı ayrı dizide.
var _drops := PackedVector2Array()
var _speed := PackedFloat32Array()
## Sıçramalar: x (dünya), kalan ömür.
var _splashes: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()
var _view := Rect2(-320, -300, 640, 360)

func _ready() -> void:
	_rng.seed = 7
	rebuild()

## Kalite seviyesindeki damla sayısı.
func drop_count(lvl := -1) -> int:
	var q := PerfQuality.level() if lvl < 0 else lvl
	if q <= int(Settings.Quality.LOW):
		return low_quality_drops
	return maxi(1, int(round(float(base_drops) * float(PerfQuality.value(&"particle_scale", q)))))

func rebuild() -> void:
	var n := drop_count()
	_drops.resize(n)
	_speed.resize(n)
	for i in n:
		_drops[i] = Vector2(_rng.randf() * _view.size.x, _rng.randf() * _view.size.y)
		_speed[i] = 1.0 + _rng.randf_range(-speed_jitter, speed_jitter)
	_splashes.clear()

func active_drops() -> int:
	return _drops.size() if visible else 0

func set_intensity(v: float) -> void:
	intensity = v
	var on := v > 0.001
	if visible != on:
		visible = on
	set_process(on)
	if on:
		queue_redraw()

func _process(delta: float) -> void:
	_view = WeatherVisual.view_rect(self)
	var w := maxf(_view.size.x, 1.0)
	var ground := -_view.position.y   # zeminin (y = 0) görünen alandaki yüksekliği
	var bottom := minf(_view.size.y, ground) if ground > 0.0 else _view.size.y
	for i in _drops.size():
		var p := _drops[i] + velocity * _speed[i] * delta
		if p.y > bottom:
			if ground > 0.0 and ground <= _view.size.y and _splashes.size() < 24 and _rng.randf() < 0.5:
				_splashes.append(Vector2(_view.position.x + fposmod(p.x, w), splash_life))
			p.y = -drop_length - _rng.randf() * 40.0
			p.x = _rng.randf() * w
		p.x = fposmod(p.x, w)
		_drops[i] = p
	for i in range(_splashes.size() - 1, -1, -1):
		var s := _splashes[i]
		s.y -= delta
		if s.y <= 0.0:
			_splashes.remove_at(i)
		else:
			_splashes[i] = s
	queue_redraw()

func _draw() -> void:
	if intensity <= 0.001:
		return
	var f := filter_color
	f.a *= intensity
	draw_rect(_view, f)
	var tail := velocity.normalized() * drop_length
	var pts := PackedVector2Array()
	pts.resize(_drops.size() * 2)
	for i in _drops.size():
		var head := (_view.position + _drops[i]).floor()
		pts[i * 2] = head
		pts[i * 2 + 1] = (head - tail).floor()
	var c := drop_color
	c.a = 0.75 * intensity
	if not pts.is_empty():
		draw_multiline(pts, c, -1.0)
	var sc := splash_color
	sc.a = 0.8 * intensity
	for s in _splashes:
		var x := floorf(s.x)
		draw_rect(Rect2(x - 1.0, -1.0, 1.0, 1.0), sc)
		draw_rect(Rect2(x + 1.0, -1.0, 1.0, 1.0), sc)
		draw_rect(Rect2(x, -2.0, 1.0, 1.0), sc)
