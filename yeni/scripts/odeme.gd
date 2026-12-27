class_name Odeme
extends Node2D
## Ödenecek yer. Lider yaklaşınca üstünde bedeli kadar boş yuva belirir; hurdalar uçup yuvalara oturur.

const BOS := preload("res://assets/arayuz/yuva.png")
const DOLU := preload("res://assets/arayuz/hurda.png")
const ARA := 15.0

var ad: StringName
var bedel: int
## Yuvalara oturan ve yolda olan hurda.
var dolu := 0
var yolda := 0
## Ödenebilir mi; dolunca ne olur.
var acik: Callable
var tamam: Callable
var gorunur := false


static func yap(kimlik: StringName, kac: int, y: float, ne_zaman: Callable, sonra: Callable) -> Odeme:
	var o := Odeme.new()
	o.ad = kimlik
	o.bedel = kac
	o.position.y = y
	o.acik = ne_zaman
	o.tamam = sonra
	o.z_index = 30
	o.modulate.a = 0.0
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	o.material = m
	return o


func yuva_yeri(i: int) -> Vector2:
	return global_position + _yer(i)


func _yer(i: int) -> Vector2:
	var satir := i / 5
	var bu_satirda := mini(bedel - satir * 5, 5)
	return Vector2((i % 5 - (bu_satirda - 1) * 0.5) * ARA, -satir * ARA)


func otur() -> void:
	yolda -= 1
	dolu += 1
	queue_redraw()
	if dolu >= bedel:
		dolu = 0
		tamam.call()


func _physics_process(dt: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if gorunur else 0.0, dt * 6.0)
	if gorunur:
		queue_redraw()


func _draw() -> void:
	for i in bedel:
		var p := (_yer(i) - Vector2(6, 6)).round()
		draw_texture(BOS, p)
		if i < dolu:
			draw_texture_rect_region(DOLU, Rect2(p + Vector2(1, 1), Vector2(10, 10)), Rect2(10 * (i % 3), 0, 10, 10))
