class_name Projektor
extends Node2D
## Projektörün kafası, kolu ve ışığı; ayağı `PR` yapısıdır, bu düğüm onun üstünde durur. Her gece kendiliğinden yanar.
## Yalnız bir yana bakar: lider kolun dibinde öde düğmesini basılı tutunca öbür yana döner, hurda istemez.
## Işığındaki zombi yavaşlar, İri normal hasar alır (`Oyun.isikta`).

const KAFA := Vector2(0, -110)
## Kurulurken kafa ayağın dibinde yatar; ayak bu orana gelince yukarı çekilir.
const KALDIR := 0.72
const KOL := Vector2(9, -30)
## Huzme yere buradan sonra tam değer (`huzme.png`).
const PARLAK := 370.0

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
var _kafa := Resim.dur("yapi/projektor_kafa", 3)         # yandan, üç çeyrek, bize dönük
var _cam := Resim.dur("yapi/projektor_cam", 3)
var _kol := Resim.dur("yapi/projektor_kol", 4)
var _huzme := Sprite2D.new()
## Yerdeki ışık: karargâhın kapısından ormanın ağzına.
var _yer := Node2D.new()
var _hale: Sprite2D
var _guc := 0.0
var _kirp := 0.0
## Jeneratörün uğultusu.
var _ses := AudioStreamPlayer2D.new()


func kur(o: Oyun, y: Yapi) -> void:
	oyun = o
	_yapi = y
	yan = o.yy
	position.x = y.position.x
	z_index = -3
	for s: Sprite2D in [_kafa, _kol]:
		add_child(s)
	_kafa.offset.y = 0.0
	_cam.offset.y = 0.0
	o.manzara.isiksiz(_cam)
	_kafa.add_child(_cam)
	_kol.offset.y = 0.0
	_kol.position = KOL
	_huzme.texture = preload("res://assets/efekt/huzme.png")
	_huzme.centered = false
	_huzme.offset.y = -122
	_yer.draw.connect(_yer_ciz)
	for s: Node2D in [_huzme, _yer]:                        # nokta ışık değil: kare süresi
		s.z_as_relative = false
		s.z_index = 3 if s == _yer else -1                  # huzme figürlerin ardında: siluet önünde okunur
		add_child(s)
	o.manzara.parlat(_yer)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/huzme.gdshader")
	m.set_shader_parameter("doku", preload("res://assets/efekt/toz_sis.png"))
	_huzme.material = m
	_hale = Sprite2D.new()
	_hale.texture = Resim.isik(45)
	_hale.modulate = Color("e8f0da")
	o.manzara.parlat(_hale)
	_kafa.add_child(_hale)
	_ses.stream = (load("res://assets/ses/jenerator.ogg") as AudioStreamOggVorbis).duplicate()
	(_ses.stream as AudioStreamOggVorbis).loop = true
	_ses.max_distance = 420.0
	_ses.attenuation = 1.8
	_ses.volume_db = -20.0
	add_child(_ses)
	odeme = Odeme.yap(&"kol", 0, -58, _cevrilir, func() -> void: cevir(-yan))
	odeme.mesgul = func() -> bool: return _donus > 0.0
	odeme.sure = o.A.kol_suresi
	odeme.menzil = o.A.kol_menzili
	add_child(odeme)
	_ciz()


func kurulu() -> bool:
	return _yapi.seviye > 0


## Yuva yokken tehlike tek yandandır: kol kapanır, ışık orada kalır. Dönerken kol liderin önünde kalır ama işlemez.
func _cevrilir() -> bool:
	return kurulu() and not oyun.yuva_yok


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
	return kurulu() and not (oyun.tesis != null and oyun.tesis.aydin()) and (_hep or oyun.gece or oyun.gun_kalan() < oyun.A.alaca * 0.8)


## Baktığı yan, karargâhın kapısından ormanın ağzına kadar: duvarı geçen de ışıktadır.
func aydinlatir(x: float) -> bool:
	return x * yan >= oyun.A.projektor_isik.x and (x - position.x) * yan <= oyun.A.projektor_isik.y and _donus <= 0.0 and yanar()


## Huzmenin yere değdiği parlak bölümde mi (yalnız görünüş); berisi loştur.
func huzmede(x: float) -> bool:
	return absf(x - position.x) >= PARLAK


## Yolcular giderken: yola döner, yanık kalır.
func yola_bak() -> void:
	_hep = true
	cevir(oyun.yy)


## İki yumuşak uç, arası düz: çizim iki yanda ayrı uzunluktadır, uzatılmaz.
func _yer_ciz() -> void:
	const UC := 64.0
	const LOS := 0.4
	var doku := preload("res://assets/efekt/isik_yer.png")
	var orta := doku.get_width() - 2.0 * UC
	var x := oyun.A.projektor_isik.x - position.x * yan - 16.0
	var son := oyun.A.projektor_isik.y + 24.0 - UC
	_parca_ciz(doku, x, 0.0, UC, LOS)
	x += UC
	while x < son:
		var en := minf(orta if x >= PARLAK else 16.0, son - x)     # loştan parlağa basamak basamak
		_parca_ciz(doku, x, UC, en, lerpf(LOS, 1.0, smoothstep(PARLAK - 130.0, PARLAK, x)))
		x += en
	_parca_ciz(doku, son, UC + orta, UC, 1.0)


func _parca_ciz(doku: Texture2D, x: float, bas: float, en: float, guc: float) -> void:
	_yer.draw_texture_rect_region(doku, Rect2(x, -8, en, doku.get_height()), Rect2(bas, 0, en, doku.get_height()), Color(1, 1, 1, guc))


func _physics_process(dt: float) -> void:
	_donus = maxf(0.0, _donus - dt)


func _process(dt: float) -> void:
	_kirp -= dt
	if yanar() != _yanik:
		_yanik = not _yanik
		if _yanik:                                          # öksürerek yanar
			_kirp = 0.9
			oyun.ses.cal(&"lamba", position.x)
			_ses.play()
		else:
			_ses.stop()
	_ciz()


func _ciz() -> void:
	var kaba := _yapi.kalan > 0.0
	visible = kurulu() or kaba
	if not visible:
		return
	_kol.visible = kurulu()
	_cam.visible = kurulu()
	_kafa.position = KAFA
	if not kurulu():                                        # kaba inşaat: önce ayak, sonra kafa
		var i := 1.0 - _yapi.kalan / oyun.B.is_yuku[&"PR"]
		var k := smoothstep(KALDIR, 0.97, i)
		_kafa.position = Vector2(-44.0 * oyun.yy, -13).lerp(KAFA, k) - Vector2(0, sin(k * PI) * 10.0)
		_kafa.rotation = -0.5 * oyun.yy * (1.0 - k)
		_kafa.frame = 0
		_kafa.scale.x = yan
		_huzme.visible = false
		_yer.visible = false
		_hale.modulate.a = 0.0
		return
	var p := 1.0 - _donus / oyun.A.projektor_donus
	var bakis := yan * lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, p))     # -1 batı .. 1 doğu; ortasında bize bakar
	var basili := odeme.tut / odeme.sure
	var selam := 0.0
	if odeme.gorunur and basili <= 0.0 and _donus <= 0.0:   # başını öbür yana hafifçe sallar: çevrilebilir
		selam = maxf(0.0, sin(oyun.gecen * 4.0)) * 0.12
	_kafa.scale.x = -1.0 if bakis < 0.0 else 1.0
	_kafa.frame = 0 if absf(bakis) > 0.72 else (1 if absf(bakis) > 0.26 else 2)
	_cam.frame = _kafa.frame
	_kafa.rotation = -yan * selam
	_kol.frame = int((basili + p * 2.0) * 4.0) % 4
	_kol.modulate = Color.WHITE.lerp(Color(1.7, 1.5, 1.4), 0.5 + 0.5 * sin(oyun.gecen * 5.0)) if odeme.gorunur and _donus <= 0.0 else Color.WHITE
	_guc = 0.0
	if _yanik and not oyun.bitti:
		_guc = lerpf(0.4, 1.0, oyun.manzara.karanlik) * oyun.manzara.yanik
		if _kirp > 0.0 and fmod(_kirp, 0.3) > 0.16:
			_guc *= 0.15
	_hale.modulate.a = _guc * 0.9
	_hale.position = Vector2([14.0, 8.0, 0.0][_kafa.frame], -2)
	_cam.modulate.a = clampf(_guc * 1.6, 0.0, 1.0)
	for s: Node2D in [_huzme, _yer]:
		s.visible = _guc > 0.0
		s.modulate = Color(1, 1, 1, _guc)
	_huzme.scale.x = bakis if absf(bakis) > 0.02 else 0.02
	_yer.visible = _yer.visible and _donus <= 0.0
	if _yer.scale.x != yan:
		_yer.scale.x = yan
		_yer.queue_redraw()
