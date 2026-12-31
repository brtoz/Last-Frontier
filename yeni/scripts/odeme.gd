class_name Odeme
extends Node2D
## Ödenecek yer. Lider yaklaşınca üstünde bedeli kadar boş yuva belirir; hurdalar uçup yuvalara oturur.

const BOS := preload("res://assets/arayuz/yuva.png")
const DOLU := preload("res://assets/arayuz/hurda.png")
const ARA := 18.0
const SATIR := 5

var ad: StringName
var bedel: int
## Yuvalara oturan ve yolda olan hurda.
var dolu := 0
var yolda := 0
## Ödenebilir mi; dolunca ne olur.
var acik: Callable
var tamam: Callable
## 0 değilse kendi ödeme uzaklığı ve hurdalarının arası.
var menzil := 0.0
var ara := 0.0
## Dolunca basılı tutmak sürer: sıradaki hurda kendiliğinden girer (jeneratör).
var surer := false
## 0 değilse hurda istemez: düğme bu kadar basılı tutulunca olur. `tut` tutulan süredir.
var sure := 0.0
var tut := 0.0
## Doğruyken yer liderin önünde kalır ama basış işlemez (hurdasız iş sürerken).
var mesgul := func() -> bool: return false
## Ödenecek kadar yakın değilken de görünsün.
var uzaktan := false:
	set(v):
		if v and not uzaktan and not gorunur:
			_belir = 0.0
		uzaktan = v
## Kişinin çizimi kalabalıkta kayınca yuvası da kayar.
var kayma := 0.0
var gorunur := false:
	set(v):
		if v and not gorunur and not uzaktan:
			_belir = 0.0
		gorunur = v
## Göründüğünden beri geçen süre: yuvalar sırayla belirir.
var _belir := 0.0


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
	var satir := i / SATIR
	var bu_satirda := mini(bedel - satir * SATIR, SATIR)
	return Vector2(roundf(kayma) + (i % SATIR - (bu_satirda - 1) * 0.5) * ARA, -satir * ARA)


func otur() -> void:
	yolda -= 1
	dolu += 1
	queue_redraw()
	if dolu >= bedel:
		dolu = 0
		tamam.call()


func _physics_process(dt: float) -> void:
	if not (gorunur or uzaktan):
		if modulate.a > 0.0:
			modulate.a = move_toward(modulate.a, 0.0, dt * 6.0)
	else:
		modulate.a = move_toward(modulate.a, 1.0, dt * 6.0)
		_belir += dt
		queue_redraw()


func _draw() -> void:
	for i in bedel:
		var gec := clampf((_belir - i * 0.05) / 0.16, 0.0, 1.0)
		if gec <= 0.0:
			continue
		var p := (_yer(i) - Vector2(8, 8 - 6.0 * (1.0 - gec))).round()
		if i < dolu:
			draw_texture_rect_region(BOS, Rect2(p, Vector2(16, 16)), Rect2(16, 0, 16, 16))
			draw_texture_rect_region(DOLU, Rect2(p + Vector2(2, 2), Vector2(12, 12)), Rect2(12 * (i % 3), 0, 12, 12))
		else:                                               # sıradaki yuva yavaşça yanıp söner
			var sirada := i == dolu + yolda and fmod(_belir, 1.1) > 0.75
			draw_texture_rect_region(BOS, Rect2(p, Vector2(16, 16)), Rect2(16 if sirada else 0, 0, 16, 16))
