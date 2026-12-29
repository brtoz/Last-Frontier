class_name Sandik
extends Node2D
## Yolda unutulmuş sandık: lider yanına gelince kendiliğinden açılır; varışta araçla geçerken açılmaz.

var oyun: Oyun
var hurda := 0
var _cizim: Sprite2D


func kur(o: Oyun, x: float, kac: int) -> void:
	oyun = o
	position.x = x
	hurda = kac
	z_index = -3
	_cizim = Resim.dur("dunya/tahta")
	_cizim.vframes = 2
	_cizim.offset.y = -24
	add_child(_cizim)
	tazele()


func tazele() -> void:
	_cizim.frame = 0 if hurda > 0 else 1


func _physics_process(_dt: float) -> void:
	if hurda > 0 and not oyun.varis and oyun.lider.ayakta() and absf(oyun.lider.position.x - position.x) < 26.0:
		for i in hurda:
			oyun.dusur(position.x + oyun.zar.randf_range(-8, 8), 1, 0.08 * i, -24.0)
		hurda = 0
		tazele()
		oyun.ses.cal(&"cache_open", position.x)
		oyun.olay.emit(&"sandik", &"")
