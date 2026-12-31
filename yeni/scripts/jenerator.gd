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
## Sabah öksürüp tutana dek geçen süre.
var _oksur := 0.0
var _duman := CPUParticles2D.new()


func kur(o: Oyun) -> void:
	oyun = o
	position.x = o.B.jenerator_x
	z_index = -5
	_cizim = Resim.dur("yapi/yer_jenerator")
	_cizim.position.y = 2
	add_child(_cizim)
	_isiklar.draw.connect(_ciz)
	o.manzara.isiksiz(_isiklar)
	_isiklar.z_as_relative = false
	_isiklar.z_index = 6                                    # gölgenin üstünde: kaç lamba kaldığı karanlıkta da okunur
	add_child(_isiklar)
	_duman.position = Vector2(-29, -92)
	_duman.z_index = -4
	_duman.amount = 7
	_duman.lifetime = 2.6
	_duman.direction = Vector2(0.25, -1)
	_duman.spread = 10.0
	_duman.gravity = Vector2(2, -4)
	_duman.initial_velocity_min = 9.0
	_duman.initial_velocity_max = 17.0
	_duman.scale_amount_min = 2.0
	_duman.scale_amount_max = 4.0
	_duman.color = Color(0.52, 0.56, 0.57, 0.3)
	_duman.emitting = false
	add_child(_duman)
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
	oyun.ses.cal(&"besle", position.x, 0.92 + 0.045 * isik)
	oyun.tesis.besle()
	oyun.kirinti(position + Vector2(LAMBA.x, LAMBA.y), [Color("ffe9a0"), Color("e08f42")], 4, 40.0, 1.0)
	oyun.olay.emit(&"odendi", &"JN")


func sabah() -> void:
	isik = 0
	_oksur = 1.3
	oyun.ses.cal(&"jen_oksur", position.x)


## Bugün daha yanacak lamba: her biri on saniyedir, geriye taban gündüz ve akşam kalana dek hepsi yanar.
func yanan() -> int:
	return clampi(ceili((oyun.gun_kalan() - oyun.A.alaca) / oyun.B.isik_saniye), 0, isik)


func calisir() -> bool:
	return not oyun.gece and not oyun.kapanista and not oyun.vitrin and not oyun.varis


func _process(dt: float) -> void:
	_sars = maxf(0.0, _sars - dt)
	_oksur = maxf(0.0, _oksur - dt)
	var tekler := _oksur > 0.0 and fmod(_oksur, 0.42) > 0.2
	_cizim.position.x = roundf(sin(oyun.gecen * 50.0) * (1.4 if _sars > 0.0 or tekler else 0.6)) if calisir() and (_oksur <= 0.0 or tekler) or _sars > 0.0 else 0.0
	_duman.emitting = calisir()
	if (calisir() and _oksur <= 0.3) != _ses.playing:
		if _ses.playing:
			_ses.stop()
			if oyun.gece and not oyun.vitrin:
				oyun.ses.cal(&"jen_sus", position.x)
		elif is_inside_tree():
			_ses.play()
	_isiklar.queue_redraw()


## Üç hal: boş yuva (daha ödenebilir), yanan, bugün yanıp bitmiş.
func _ciz() -> void:
	var y := yanan() if not oyun.gece else 0
	for i in oyun.B.isik_en_cok:
		var yer := LAMBA + Vector2(6.0 * (i % 4), 6.0 * int(i / 4.0))
		_isiklar.draw_rect(Rect2(yer - Vector2(1, 1), Vector2(5, 5)), Color("1c1f1e"))
		var renk := Color("46505280")
		if i < y:
			renk = Color("ffe2a0")
		elif i < isik and not oyun.gece:
			renk = Color("7a5a34")
		_isiklar.draw_rect(Rect2(yer, Vector2(3, 3)), renk)
		if i < y:
			_isiklar.draw_rect(Rect2(yer - Vector2(1, 1), Vector2(5, 5)), Color(1.0, 0.8, 0.45, 0.25))
