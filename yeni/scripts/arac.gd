class_name Arac
extends IsYeri
## Bölgeden çıkaran minibüs: üç parça ödenip onarılır, batı kapısına gelir, hurda verilen kişiler biner,
## kontak ödenince yuvanın yerinde açılan yoldan gider.

const PARCA: Array[StringName] = [&"AR1", &"AR2", &"AR3"]
## Dört yan camın ortası (çizime göre) ve sürücü kabini.
const CAM: Array[float] = [-54.0, -36.0, -18.0, 0.0]

var asama := 0
## Koltuklardakilerin rolleri; kişi binince yerleşimden çıkar.
var yolcular: Array[StringName] = []
var gidiyor := false
var odeme: Odeme
## Son parçayı takan çekiçliler kapıya kadar araçla döner.
var _tasinan: Array[StringName] = []
var _hiz := 0.0
var _motor_t := 0.0
var _yol := 0.0
var _ic: Sprite2D
var _baslar: Array[Sprite2D] = []
var _govde: Sprite2D
var _far: Sprite2D
var _isik: Sprite2D
var _ses := AudioStreamPlayer2D.new()


func kur(o: Oyun) -> void:
	oyun = o
	kimlik = &"arac"
	position.x = o.B.arac_x
	z_index = -4
	_ic = _katman("dunya/arac_ic")
	o.manzara.isiksiz(_ic)
	for i in 6:                                             # dört yolcu, Ece, lider
		var b := Sprite2D.new()
		b.region_enabled = true
		b.region_rect = Rect2(26, 26, 17, 14)
		b.position = Vector2(CAM[i], -41) if i < 4 else [Vector2(24, -38), Vector2(17, -38)][i - 4]
		b.visible = false
		add_child(b)
		_baslar.append(b)
	_govde = _katman("dunya/arac", 5)
	_isik = _katman("dunya/arac_isik")
	o.manzara.isiksiz(_isik)
	_far = o.manzara.lamba(self, Vector2(64, -18), 84, Color("f5a942"), 1.2)
	_ses.stream = (load("res://assets/ses/motor.ogg") as AudioStreamOggVorbis).duplicate()
	(_ses.stream as AudioStreamOggVorbis).loop = true
	_ses.max_distance = 900.0
	_ses.attenuation = 1.6
	_ses.volume_db = -12.0
	_ses.position.y = -110
	add_child(_ses)
	odeme = Odeme.yap(&"AR1", 0, -92, _acik, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)
	tazele()


func _katman(yol: String, kare := 1) -> Sprite2D:
	var s := Resim.dur(yol, kare)
	s.position.y = 2
	add_child(s)
	return s


func calisir() -> bool:
	return asama >= PARCA.size()


func kapida() -> bool:
	return calisir() and not gidiyor and is_equal_approx(position.x, oyun.B.kapi_x)


func bos_koltuk() -> int:
	return oyun.A.koltuk - yolcular.size() - _yoldaki()


func _yoldaki() -> int:
	return oyun.kisiler.filter(func(k: Kisi) -> bool: return k.yolcu).size()


## Kişinin başında yolcu yuvası çıkar mı.
func yolcu_alir() -> bool:
	return kapida() and oyun.yuva_yok and not oyun.gece and oyun.gun_kalan() > oyun.A.alaca and bos_koltuk() > 0


func _acik() -> bool:
	if oyun.gece:
		return false
	if not calisir():
		return kalan <= 0.0 and oyun.seviye(&"K") >= 2 and oyun.rol_var(Kisi.CEKIC)
	return kapida() and oyun.yuva_yok and _yoldaki() == 0 and (not yolcular.is_empty() or oyun.koylu_sayisi() == 0)


func _odendi() -> void:
	if calisir():
		oyun.olay.emit(&"odendi", &"kontak")
		oyun.yola_cik()
		return
	kalan = oyun.B.is_yuku[PARCA[asama]]
	oyun.olay.emit(&"odendi", PARCA[asama])
	tazele()


func bitir(_kisi: Kisi) -> void:
	var ad := PARCA[asama]
	asama += 1
	oyun.toz(position.x + (45.0 if asama < 3 else 0.0))
	oyun.ses.cal(&"build_done", position.x)
	if calisir():
		for k: Kisi in oyun.kisiler.duplicate():
			if k.rol == Kisi.CEKIC and absf(k.position.x - position.x) < 80.0:
				_al(k, _tasinan)
		oyun.ses.cal(&"arac_kalkis", position.x)
	tazele()
	oyun.olay.emit(&"bitti", ad)


func _al(k: Kisi, nereye: Array[StringName]) -> void:
	oyun.dusur(k.position.x, k.cep, 0.0, -24.0)
	nereye.append(k.rol)
	oyun.kisiler.erase(k)
	k.queue_free()


func bin(k: Kisi) -> void:
	_al(k, yolcular)
	oyun.ses.cal(&"rescue", position.x)
	oyun.olay.emit(&"bindi", yolcular[-1])
	tazele()


func git() -> void:
	gidiyor = true
	z_index = 3
	_hiz = 0.0
	oyun.ses.cal(&"arac_kalkis", position.x)
	tazele()


## Kayıtta: yoldayken kapanırsa çekiçliler kapıda iner.
func tasinanlar() -> Array[StringName]:
	return _tasinan


func _physics_process(dt: float) -> void:
	if oyun.vitrin or oyun.bitti or not calisir():
		return
	if kapida():
		_motor(dt)
		return
	var hedef := oyun.B.cikis_x if gidiyor else oyun.B.kapi_x
	var tam := oyun.A.arac_hiz * (2.3 if gidiyor else 1.0)
	_hiz = move_toward(_hiz, minf(tam, sqrt(maxf(400.0, 160.0 * absf(hedef - position.x)))) if not gidiyor else tam, 70.0 * dt)
	position.x = move_toward(position.x, hedef, _hiz * dt)
	_yol += _hiz * dt
	_govde.frame = 3 + int(_yol / 7.0) % 2
	for s: Sprite2D in [_govde, _ic]:                       # kasa hafifçe yaylanır
		s.position.y = 1 if fmod(_yol, 46.0) < 9.0 else 2
	if kapida():
		for r in _tasinan:
			oyun._kisi_yap(position.x + 84.0, r)
		_tasinan.clear()
		oyun.olay.emit(&"kapida", &"")
		tazele()


## Çalışan motor sürüyü çeker: kapıda beklerken batıdan ara ara tek zombi gelir.
func _motor(dt: float) -> void:
	if not oyun.yuva_yok or oyun.gece or oyun.gun_kalan() < oyun.A.alaca:
		return
	_motor_t += dt
	if _motor_t >= oyun.B.motor_ara:
		_motor_t = 0.0
		oyun.zombi_yap(minf(-oyun.A.dogus, oyun.lider.position.x - oyun.A.liderden_uzak), &"yuruyen")


func tazele() -> void:
	_govde.frame = mini(asama, 3)
	_ic.visible = calisir()
	_isik.visible = calisir()
	_far.visible = calisir()
	if odeme.dolu + odeme.yolda == 0:
		odeme.ad = &"kontak" if calisir() else PARCA[asama]
		odeme.bedel = oyun.B.bedel[odeme.ad]
		odeme.position.x = 56.0 if calisir() else 0.0
	for i in 6:
		var ad := ""
		if i < 4:
			var l := yolcular + _tasinan
			if i < l.size():
				ad = Resim.ROL[l[i]]
		elif i == 4 and oyun.ece.bindi:
			ad = "ece"
		elif i == 5 and gidiyor:
			ad = "player"
		_baslar[i].visible = ad != ""
		if ad != "":
			_baslar[i].texture = load("res://assets/karakter/%s_idle.png" % ad)
	if calisir() and not oyun.vitrin and not _ses.playing:
		_ses.play.call_deferred()
