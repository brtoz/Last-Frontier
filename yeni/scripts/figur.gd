class_name Figur
extends Node2D
## Yürüyen herkesin ortağı: çizim, yön, düz çizgide gitme. Dünya tek boyutludur (x); zemin y=0.

var oyun: Oyun
var cizim := AnimatedSprite2D.new()
var yon := 1
## Tek seferlik animasyon bu süre boyunca yürüyüşün üstüne yazar.
var _kilit := 0.0
## Yan yana duranlar üst üste binmesin diye çizimin kayması; kurallar `position`ı kullanır, bunu değil.
var kayma := 0.0
var _golge := Sprite2D.new()
## Yürüyüşün ilk karesi: yan yana gidenler aynı anda adım atmasın.
var _adim_faz := 0


func kur(o: Oyun, tur: StringName) -> void:
	oyun = o
	cizim.offset = Vector2(0, -36)
	cizim.material = o.manzara.kenar(tur)
	_golge.texture = Resim.golge()
	_golge.position.y = 1
	_golge.show_behind_parent = true
	add_child(_golge)
	add_child(cizim)
	_adim_faz = o.get_child_count() * 4
	cizim.speed_scale = o.zar.randf_range(0.92, 1.08)


func oynat(anim: StringName) -> void:
	if _kilit > 0.0 or (cizim.animation == anim and cizim.is_playing()):
		return
	cizim.play(anim)
	if anim == &"walk":
		cizim.frame = _adim_faz % 6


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
	_kay(dt)
	_golge.position.x = cizim.position.x
	adim(dt)


func _kay(dt: float) -> void:
	cizim.position.x = move_toward(cizim.position.x, kayma, dt * 40.0)


func adim(_dt: float) -> void:
	pass


## Yerinde duruyor mu (dağıtmaya girer).
func durgun() -> bool:
	return visible and String(cizim.animation) in ["idle", "sit", "work", "attack", "point", "el"]
