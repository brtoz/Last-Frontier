class_name Jenerator
extends Node2D
## Yer altında gündüzü veren makine (`Bolge.isik_*`). Atılan her hurda bir lambasını yakar, gündüzü biraz uzatır; hepsi yanınca kapanır.
## Hiç atılmasa da kısa bir gündüz olur. Lambalar her sabah söner, hesap yeniden başlar.

## Lambaların çizimdeki yeri: iki sıra, dörder.
const LAMBA := Vector2(22, -58)

var oyun: Oyun
## Bugün yanan lamba.
var isik := 0
var odeme: Odeme
var _cizim: Sprite2D
var _isiklar := Node2D.new()
var _ses := AudioStreamPlayer2D.new()
var _sars := 0.0


func kur(o: Oyun) -> void:
	oyun = o
	position.x = o.B.jenerator_x
	z_index = -5
	_cizim = Resim.dur("yapi/yer_jenerator")
	_cizim.position.y = 2
	add_child(_cizim)
	_isiklar.draw.connect(_ciz)
	o.manzara.isiksiz(_isiklar)
	add_child(_isiklar)
	_ses.stream = (load("res://assets/ses/jenerator.ogg") as AudioStreamOggVorbis).duplicate()
	(_ses.stream as AudioStreamOggVorbis).loop = true
	_ses.max_distance = 420.0
	_ses.attenuation = 1.8
	_ses.volume_db = -18.0
	add_child(_ses)
	odeme = Odeme.yap(&"JN", o.B.bedel[&"JN"], -104, _acik, _odendi)
	odeme.z_as_relative = false
	odeme.surer = true
	odeme.ara = o.A.lamba_ara
	add_child(odeme)


func _acik() -> bool:
	return not oyun.gece and isik < oyun.B.isik_en_cok and oyun.seviye(&"K") > 0 and (oyun.tesis == null or oyun.tesis.secilen == &"")


func _odendi() -> void:
	isik += 1
	_sars = 0.25
	oyun.ses.cal(&"lamba", position.x, 0.95 + 0.05 * isik)
	oyun.kirinti(position + Vector2(LAMBA.x, LAMBA.y), [Color("ffe9a0"), Color("e08f42")], 4, 40.0, 1.0)
	oyun.olay.emit(&"odendi", &"JN")


func sabah() -> void:
	isik = 0


func calisir() -> bool:
	return not oyun.gece and not oyun.kapanista and not oyun.vitrin and not oyun.varis


func _process(dt: float) -> void:
	_sars = maxf(0.0, _sars - dt)
	_cizim.position.x = roundf(sin(oyun.gecen * 50.0) * 0.6) if calisir() or _sars > 0.0 else 0.0
	if calisir() != _ses.playing:
		if _ses.playing:
			_ses.stop()
		elif is_inside_tree():
			_ses.play()
	_isiklar.queue_redraw()


func _ciz() -> void:
	for i in oyun.B.isik_en_cok:
		var yer := LAMBA + Vector2(6.0 * (i % 4), 6.0 * int(i / 4.0))
		_isiklar.draw_rect(Rect2(yer - Vector2(1, 1), Vector2(5, 5)), Color("1c1f1e"))
		_isiklar.draw_rect(Rect2(yer, Vector2(3, 3)), Color("ffd98a") if i < isik and not oyun.gece else Color("4a4f4b"))
