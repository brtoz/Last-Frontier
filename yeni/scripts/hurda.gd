class_name Hurda
extends Sprite2D
## Tek hurda parçası: ya yerde seker ya da bir hedefe yay çizerek uçar.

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


func _init() -> void:
	texture = preload("res://assets/arayuz/hurda.png")
	hframes = 3
	z_index = 6


func uc(nereye: Callable, sonra: Callable) -> void:
	hedef = nereye
	varinca = sonra
	_bas = position
	_t = 0.0


func ucuyor() -> bool:
	return hedef.is_valid()


func _physics_process(dt: float) -> void:
	if ucuyor():
		_t += dt / 0.28
		var son: Vector2 = hedef.call()
		position = _bas.lerp(son, _t) + Vector2(0, -26.0 * sin(clampf(_t, 0, 1) * PI))
		if _t >= 1.0:
			var f := varinca
			hedef = Callable()
			f.call()
			queue_free()
		return
	bekle -= dt
	if hiz != Vector2.ZERO:
		hiz.y += 420.0 * dt
		position += hiz * dt
		if position.y >= -4.0:
			position.y = -4.0
			hiz = Vector2(hiz.x * 0.5, -hiz.y * 0.4) if hiz.y > 60.0 else Vector2.ZERO
