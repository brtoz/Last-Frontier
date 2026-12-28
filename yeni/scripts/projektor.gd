class_name Projektor
extends Node2D
## Projektörün kafası, kolu ve ışığı; ayağı `PR` yapısıdır, bu düğüm onun üstünde durur. Her gece kendiliğinden yanar.
## Yalnız bir yana bakar: lider kolun dibinde öde düğmesini basılı tutunca öbür yana döner, hurda istemez.
## Işığındaki zombi yavaşlar, İri normal hasar alır (`Oyun.isikta`).

const KAFA := Vector2(0, -96)
const KOL := Vector2(9, -30)

var oyun: Oyun
## Baktığı yan; dönerken varacağı yan.
var yan := 1
var odeme: Odeme
## Dönüşün bitmesine kalan süre; bu sırada hiçbir yanı aydınlatmaz.
var _donus := 0.0
## Yola çıkılınca arkada yanık kalır.
var _hep := false
var _yapi: Yapi
var _yanik := false
var _kafa := Resim.dur("yapi/projektor_kafa")
var _kol := Resim.dur("yapi/projektor_kol", 4)
var _huzme := Sprite2D.new()
var _yer := Sprite2D.new()
var _hale: Sprite2D
var _guc := 0.0
var _kirp := 0.0


func kur(o: Oyun, y: Yapi) -> void:
	oyun = o
	_yapi = y
	yan = o.yy
	position.x = y.position.x
	z_index = -3
	for s: Sprite2D in [_kafa, _kol]:
		add_child(s)
	_kafa.offset.y = 0.0
	_kafa.position = KAFA
	_kol.offset.y = 0.0
	_kol.position = KOL
	_huzme.texture = preload("res://assets/efekt/huzme.png")
	_huzme.centered = false
	_huzme.offset.y = -106
	_yer.texture = preload("res://assets/efekt/isik_yer.png")
	_yer.centered = false
	_yer.offset = Vector2(o.A.projektor_isik.x - 20.0, -8)
	for s: Sprite2D in [_huzme, _yer]:                      # nokta ışık değil: kare süresi
		s.z_as_relative = false
		s.z_index = 3
		o.manzara.parlat(s)
		add_child(s)
	_hale = Sprite2D.new()
	_hale.texture = Resim.isik(45)
	_hale.modulate = Color("ffe9b0")
	o.manzara.parlat(_hale)
	_kafa.add_child(_hale)
	odeme = Odeme.yap(&"kol", 0, -58, _cevrilir, func() -> void: cevir(-yan))
	odeme.sure = o.A.kol_suresi
	odeme.menzil = o.A.kol_menzili
	add_child(odeme)
	_ciz()


func kurulu() -> bool:
	return _yapi.seviye > 0


## Yuva yokken tehlike tek yandandır: kol kapanır, ışık orada kalır.
func _cevrilir() -> bool:
	return kurulu() and _donus <= 0.0 and not oyun.yuva_yok


func cevir(nereye: int) -> void:
	if nereye == yan:
		return
	yan = nereye
	if not kurulu():
		return
	_donus = oyun.A.projektor_donus
	oyun.ses.cal(&"disli", position.x)
	oyun.olay.emit(&"cevrildi", &"dogu" if yan > 0 else &"bati")


func yanar() -> bool:
	return kurulu() and (_hep or oyun.gece or oyun.gun_kalan() < oyun.A.alaca * 0.8)


func aydinlatir(x: float) -> bool:
	var d := (x - position.x) * yan
	return d >= oyun.A.projektor_isik.x and d <= oyun.A.projektor_isik.y and _donus <= 0.0 and yanar()


## Yolcular giderken: yola döner, yanık kalır.
func yola_bak() -> void:
	_hep = true
	cevir(oyun.yy)


func _physics_process(dt: float) -> void:
	_donus = maxf(0.0, _donus - dt)


func _process(dt: float) -> void:
	_kirp -= dt
	if yanar() != _yanik:
		_yanik = not _yanik
		if _yanik:                                          # öksürerek yanar
			_kirp = 0.9
			oyun.ses.cal(&"lamba", position.x)
	_ciz()


func _ciz() -> void:
	visible = kurulu()
	if not visible:
		return
	var p := 1.0 - _donus / oyun.A.projektor_donus
	var bakis := yan * lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, p))     # -1 batı .. 1 doğu; ortasında bize bakar
	var basili := odeme.tut / odeme.sure
	var selam := 0.0
	if odeme.gorunur and basili <= 0.0:                     # başını öbür yana hafifçe sallar: çevrilebilir
		selam = maxf(0.0, sin(oyun.gecen * 4.0)) * 0.12
	_kafa.scale.x = signf(bakis) * maxf(0.35, absf(bakis)) if bakis != 0.0 else 0.35
	_kafa.rotation = -yan * selam
	_kol.frame = int((basili + p * 2.0) * 4.0) % 4
	_kol.modulate = Color.WHITE.lerp(Color(1.7, 1.5, 1.4), 0.5 + 0.5 * sin(oyun.gecen * 5.0)) if odeme.gorunur else Color.WHITE
	_guc = 0.0
	if _yanik and not oyun.bitti:
		_guc = lerpf(0.4, 1.0, oyun.manzara.karanlik) * oyun.manzara.yanik
		if _kirp > 0.0 and fmod(_kirp, 0.3) > 0.16:
			_guc *= 0.15
	_hale.modulate.a = _guc * 0.9
	_hale.position.x = 9.0
	for s: Sprite2D in [_huzme, _yer]:
		s.visible = _guc > 0.0
		s.scale.x = bakis if absf(bakis) > 0.02 else 0.02
		s.modulate = Color(1, 1, 1, _guc)
	_yer.visible = _yer.visible and _donus <= 0.0
