class_name Baskin
extends Node2D
## Yuvaya baskın: direğin dibindeki fıçı arabası ve onunla yürüyen takım. Düğüm arabanın yerindedir.
## Sıra: toplan, yürü, ağız (fitil ödenir), fitil, dönüş. Takım yarıdan aza düşerse, lider düşerse ya da
## araba yoldayken gece basarsa dönülür; fıçı ertesi sabah yine direğin dibindedir.

enum {YOK, TOPLAN, YURU, AGIZ, FITIL, DONUS}

var oyun: Oyun
var evre := YOK
var uyeler: Array[Kisi] = []
## Arabayı iten: çekiçli, yoksa bir silahlı (iterken ateş edemez).
var iten: Kisi
var odeme: Odeme
## Baskının yapıldığı son gün: günde bir kez.
var son_gun := 0
## Yuvanın ağzında ölen zombiler: o gecenin doğu dalgasından düşer.
var olen := 0
var _basta := 0
var _t := 0.0
var _bekle := 0.0
var _uyandi := false
var _cikacak := 0
var _cikan := 0
var _son_cikis := -99.0
var _basardi := false
var _araba := Resim.dur("dunya/fici_araba")
var _kivilcim: CPUParticles2D
var _direk: Yapi


func kur(o: Oyun) -> void:
	oyun = o
	_direk = o.yapilar[&"FI"]
	position.x = _direk.position.x
	z_index = 1
	_araba.position = Vector2(-2, 1)
	add_child(_araba)
	odeme = Odeme.yap(&"fitil", o.B.bedel[&"fitil"], -66, _yakilir, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)
	visible = false


func fici_var() -> bool:
	return _direk.seviye > 0 and not oyun.yuva_yok


func surer() -> bool:
	return evre != YOK


## Bayrak ödenebilir mi.
func hazir() -> bool:
	return fici_var() and evre == YOK and son_gun != oyun.gun and not oyun.gece and oyun.gun_kalan() >= oyun.A.baskin_kalan \
		and oyun.rol_sayisi(Kisi.SILAH) >= oyun.A.baskin_en_az and oyun.rol_var(Kisi.CEKIC)


## Kulesi olan yanın birinci silahlısı evde kalır; geriye az kişi kalıyorsa herkes gider.
func gidecekler() -> Array[Kisi]:
	var hepsi: Array[Kisi] = []
	hepsi.assign(oyun.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.SILAH and not k.yolcu))
	var giden: Array[Kisi] = []
	giden.assign(hepsi.filter(func(k: Kisi) -> bool: return oyun.seviye(&"KE" if k.yan > 0 else &"KW") == 0 or oyun.rol_sirasi(k) > 0))
	return giden if giden.size() >= oyun.A.baskin_en_az else hepsi


func basla() -> void:
	evre = TOPLAN
	son_gun = oyun.gun
	uyeler = gidecekler()
	_basta = uyeler.size()
	_t = 0.0
	_bekle = 0.0
	_uyandi = false
	_cikan = 0
	_basardi = false
	oyun.ses.cal(&"duduk", position.x)
	oyun.olay.emit(&"baskin", &"")


func uye_mi(k: Kisi) -> bool:
	return evre != YOK and (k == iten or uyeler.has(k))


## Liderin mermisi arabanın yanında da dolar.
func yakin(x: float) -> bool:
	return evre in [TOPLAN, YURU, AGIZ] and absf(x - position.x) < 60.0


func _physics_process(dt: float) -> void:
	visible = fici_var()
	if oyun.vitrin or oyun.bitti:
		return
	if fici_var():
		_direk._ana.frame = 0 if evre == YOK else 1 + int(oyun.gecen * 4.0) % 2
	elif _direk.seviye > 0:
		_direk._ana.frame = 0
	if evre == YOK:
		return
	_t += dt
	uyeler.assign(uyeler.filter(func(k: Variant) -> bool: return is_instance_valid(k) and oyun.kisiler.has(k) and k.rol == Kisi.SILAH))
	if evre in [TOPLAN, YURU, AGIZ]:
		if uyeler.size() * 2 < _basta or not oyun.lider.ayakta() or (oyun.gece and evre != AGIZ):
			_don()
	_iten_sec()
	_yuva_bosalt()
	match evre:
		TOPLAN:
			if _t > oyun.A.baskin_toplanma or uyeler.all(func(k: Kisi) -> bool: return absf(k.position.x - position.x) < 90.0):
				evre = YURU
		YURU: _yuru(dt)
		AGIZ:
			_lideri_bekle(dt, 600.0)
			_t = _t if oyun.lider.canta == 0 and _yakilir() else 0.0
			if _t > oyun.A.fitil_kendi:                     # liderin hurdası yok: bir silahlı kendisi yakar
				_yak()
		FITIL:
			if _t >= oyun.A.fitil_suresi:
				_patlat()
		DONUS:
			if uyeler.all(func(k: Kisi) -> bool: return absf(k.position.x) < 520.0):
				evre = YOK
				iten = null
				uyeler.clear()
				for z in oyun.zombiler:
					if z.yuvadan:
						z.kac()


func _yuru(dt: float) -> void:
	_lideri_bekle(dt, oyun.A.lider_geride)
	if evre != YURU:
		return
	var yol_acik := oyun.zombi_yakin(position.x, oyun.A.araba_engel) == null
	if yol_acik and _bekle <= 0.0 and iten != null and absf(iten.position.x - _iten_yeri()) < 12.0:
		position.x += oyun.A.araba_hizi * dt
	if not _uyandi and position.x > oyun.B.yuva_x - 60.0 - oyun.A.yuva_uyanma:
		_uyandi = true
		_cikacak = oyun.B.yuvadan(oyun.gun)
		oyun.yuva_uyandi()
	if position.x >= oyun.B.yuva_x - 70.0:
		evre = AGIZ
		_t = 0.0
		oyun.olay.emit(&"agizda", &"")


## Lider arkada kaldıysa takım durur ve bakar; gelmezse döner, bayrağın hurdası direğin dibinde bekler.
func _lideri_bekle(dt: float, uzak: float) -> void:
	if position.x - oyun.lider.position.x <= uzak:
		_bekle = 0.0
		return
	_bekle += dt
	if _bekle > oyun.A.lider_bekle:
		oyun.dusur(_direk.position.x, oyun.B.bedel[&"BA"], 0.0, -40.0)
		_don()


func _iten_sec() -> void:
	if evre == DONUS or evre == FITIL:
		return
	if iten != null and is_instance_valid(iten) and oyun.kisiler.has(iten) and not iten.icerde and iten.rol in [Kisi.CEKIC, Kisi.SILAH]:
		return
	iten = null
	var en := INF
	for k in oyun.kisiler:
		var m := absf(k.position.x - position.x)
		if k.rol == Kisi.CEKIC and not k.icerde and not k.yolcu and m < en and (m < 900.0 or evre == TOPLAN):
			en = m
			iten = k
	if iten == null and not uyeler.is_empty():
		iten = uyeler[0]


func _iten_yeri() -> float:
	return position.x - 24.0


## Yuva uyanınca ağızdan sırayla zombi çıkar; her üçüncüsü koşandır.
func _yuva_bosalt() -> void:
	if not _uyandi or evre not in [YURU, AGIZ] or _cikan >= _cikacak or oyun.gecen < _son_cikis + oyun.A.yuva_ara:
		return
	_son_cikis = oyun.gecen
	oyun.zombi_yap(oyun.B.yuva_x, &"kosan" if _cikan % 3 == 2 else &"yuruyen").yuvadan = true
	_cikan += 1


## Fitil ancak yuva boşalınca ödenir: ağızdaki çatışma atlanamaz.
func _yakilir() -> bool:
	return evre == AGIZ and _cikan >= _cikacak and oyun.zombi_yakin(position.x, oyun.A.fitil_engel) == null


func _odendi() -> void:
	oyun.olay.emit(&"odendi", &"fitil")
	_yak()


func _yak() -> void:
	evre = FITIL
	_t = 0.0
	iten = null
	var tw := create_tween().set_loops(int(oyun.A.fitil_suresi))
	tw.tween_callback(func() -> void: oyun.ses.cal(&"fitil", position.x))
	tw.tween_interval(1.0)
	_kivilcim = CPUParticles2D.new()
	_kivilcim.position = Vector2(9, -38)
	_kivilcim.amount = 16
	_kivilcim.lifetime = 0.5
	_kivilcim.direction = Vector2(0, -1)
	_kivilcim.spread = 60.0
	_kivilcim.gravity = Vector2(0, 160)
	_kivilcim.initial_velocity_min = 25.0
	_kivilcim.initial_velocity_max = 60.0
	_kivilcim.scale_amount_max = 2.0
	_kivilcim.color = Color("ffe9a0")
	oyun.manzara.isiksiz(_kivilcim)
	add_child(_kivilcim)
	oyun.olay.emit(&"fitil", &"")


func _patlat() -> void:
	_kivilcim.queue_free()
	_basardi = true
	evre = DONUS
	oyun.yuvayi_yik(position.x)


func _don() -> void:
	evre = DONUS
	iten = null
	oyun.olay.emit(&"baskin_dondu", &"")


func sabah() -> void:
	olen = 0
	if evre == YOK:
		position.x = _direk.position.x


## Takımdaki kişinin adımı; true ise kişi başka iş yapmaz.
func yonet(k: Kisi, dt: float) -> bool:
	if not uye_mi(k):
		return false
	if k != iten and evre != FITIL and (evre != DONUS or _basardi) and k.vur():
		return true
	match evre:
		DONUS:
			var telas := not _basardi or oyun.gece or oyun.akin_var()
			k.yola(150.0 * k.yan, dt, oyun.A.kacis_hiz if telas else oyun.A.koylu_hiz)
		FITIL:
			k.yola(oyun.B.yuva_x - 420.0 - 18.0 * uyeler.find(k), dt, oyun.A.kacis_hiz)
		_:
			var yer := _iten_yeri()
			if k != iten:
				var i := uyeler.find(k)
				yer = position.x + (34.0 + 20.0 * i if evre != AGIZ else -56.0 - 20.0 * i)   # ağızda arabanın arkasına geçerler
			if k.yola(yer, dt, oyun.A.baskin_hizi):
				k.bak(-1 if _bekle > 0.0 else 1)
	return true
