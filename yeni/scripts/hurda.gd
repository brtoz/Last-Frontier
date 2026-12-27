class_name Hurda
extends Sprite2D
## Tek hurda parçası: ya yerde seker ya da bir hedefe yay çizerek uçar. Yerde duran ara ara parlar.

const YER := -5.0

var oyun: Oyun
var hiz := Vector2.ZERO
var bekle := 0.0
## Hangi gün düştü; ertesi akşam toplanmamışsa kaybolur.
var gun := 1
## Uçuyorsa: hedefin yerini veren ve varınca çağrılan işlevler.
var hedef: Callable
var varinca: Callable
var _bas := Vector2.ZERO
var _t := 0.0
var _pirilti := 0.0


func _init() -> void:
	texture = preload("res://assets/arayuz/hurda.png")
	hframes = 3
	z_index = 6


func _ready() -> void:
	oyun.manzara.isiksiz(self)                              # gece de seçilir
	_pirilti = oyun.zar.randf_range(0.2, 3.0)


func uc(nereye: Callable, sonra: Callable) -> void:
	hedef = nereye
	varinca = sonra
	_bas = position
	_t = 0.0
	queue_redraw()


func ucuyor() -> bool:
	return hedef.is_valid()


func _physics_process(dt: float) -> void:
	self_modulate = Color.WHITE.lerp(Color("8f94b8"), oyun.manzara.karanlik)
	if ucuyor():
		_t += dt / 0.28
		var son: Vector2 = hedef.call()
		position = _bas.lerp(son, _t * _t * (3.0 - 2.0 * _t)) + Vector2(0, -30.0 * sin(clampf(_t, 0, 1) * PI))
		if _t >= 1.0:
			var f := varinca
			hedef = Callable()
			f.call()
			queue_free()
		return
	bekle -= dt
	_pirilti -= dt
	if _pirilti < 0.24:
		queue_redraw()
		if _pirilti < 0.0:
			_pirilti = 2.6 + fposmod(position.x * 0.37, 1.4)
	if hiz != Vector2.ZERO:
		hiz.y += 420.0 * dt
		position += hiz * dt
		if position.y >= YER:
			position.y = YER
			if hiz.y > 110.0:
				oyun.ses.cal(&"hurda", position.x, 0.62)
			hiz = Vector2(hiz.x * 0.3, -hiz.y * 0.42) if hiz.y > 45.0 else Vector2.ZERO


## Kısa yıldız: önce nokta, sonra artı.
func _draw() -> void:
	if ucuyor() or _pirilti >= 0.24 or hiz != Vector2.ZERO:
		return
	var u := 2 if _pirilti < 0.16 and _pirilti > 0.06 else 1
	var c := Color("ffe9a0")
	draw_rect(Rect2(-3 - u, -4, u * 2 + 1, 1), c)
	draw_rect(Rect2(-3, -4 - u, 1, u * 2 + 1), c)
