class_name Figur
extends Node2D
## Yürüyen herkesin ortağı: çizim, yön, düz çizgide gitme. Dünya tek boyutludur (x); zemin y=0.

var oyun: Oyun
var cizim := AnimatedSprite2D.new()
var yon := 1
## Tek seferlik animasyon bu süre boyunca yürüyüşün üstüne yazar.
var _kilit := 0.0


func kur(o: Oyun, tur: StringName) -> void:
	oyun = o
	cizim.offset = Vector2(0, -36)
	cizim.material = o.manzara.kenar(tur)
	add_child(cizim)


func oynat(anim: StringName) -> void:
	if _kilit > 0.0 or (cizim.animation == anim and cizim.is_playing()):
		return
	cizim.play(anim)


## Bir kez oynar; süresince `oynat` bekler.
func bir_kez(anim: StringName, sure: float) -> void:
	_kilit = sure
	cizim.stop()
	cizim.play(anim)


func bak(y: int) -> void:
	if y != 0:
		yon = y
		cizim.flip_h = y < 0


## Hedefe yürür; varınca true.
func git(hedef: float, hiz: float, dt: float) -> bool:
	var d := hedef - position.x
	if absf(d) <= hiz * dt:
		position.x = hedef
		return true
	bak(signi(int(signf(d))))
	position.x += signf(d) * hiz * dt
	return false


func _physics_process(dt: float) -> void:
	_kilit = maxf(0.0, _kilit - dt)
	adim(dt)


func adim(_dt: float) -> void:
	pass
