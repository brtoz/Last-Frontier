class_name Baskin
extends Node2D
## Yuvaya baskın: direğin dibindeki fıçı arabası ve onunla yürüyen takım. Düğüm arabanın yerindedir.
## Sıra: toplan, yürü, ağız (fitil ödenir), fitil, dönüş. Takım yarıdan aza düşerse, lider düşerse ya da
## araba yoldayken gece basarsa dönülür; fıçı ertesi sabah yine direğin dibindedir.

enum {YOK, TOPLAN, YURU, AGIZ, FITIL, DONUS}
## Sırada yürüyenlerin arası.
const ARALIK := 24.0
## Fitilin yolu: tapadan arabanın arkasına. Ucu buradan tapaya doğru yanar.
const FITIL_YOLU: Array[Vector2] = [Vector2(7, -38), Vector2(3, -41), Vector2(-3, -40), Vector2(-6, -34), Vector2(-7, -24), Vector2(-12, -14), Vector2(-20, -6), Vector2(-30, -2)]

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
var _araba := Resim.dur("dunya/fici_araba", 2)
## İkinci fıçı arabada (`Bolge.fici2_gunu`).
var _ikinci := false
var _kivilcim: CPUParticles2D
## Direğe çekilen bez: 0 aşağıda, 1 tepede. Yuva yok olunca orada kalır.
var _bayrak := Sprite2D.new()
var _cekili := 0.0
## Yürüyen takımın taşıdığı fenerler (birinci, üçüncü, beşinci silahlıda).
var _fenerler: Array[Sprite2D] = []
var _teker := 0.0
## Yanan fitil: fıçının tapasından geriye uzanan ip; kalan boyu yanarak kısalır.
var _fitil := Node2D.new()
var _fitil_isik: Sprite2D
var _direk: Yapi
## Direğin yanındaki üç tüfeklik askı: baskına kaç silahlı eksik, buradan görülür.
var _aski := Resim.dur("yapi/aski", 4)
var _asili: Sprite2D
## Araba bu adımda ilerledi: sıra da yürür.
var _yurur := false


func kur(o: Oyun) -> void:
	oyun = o
	_direk = o.yapilar.get(&"FI")
	if _direk == null:                                      # yuvası olmayan bölge: baskın yoktur
		_araba.free()
		_aski.free()
		_bayrak.free()
		_fitil.free()
		visible = false
		return
	position.x = _direk.position.x
	z_index = 1
	_araba.texture = load("res://assets/%s.png" % o.B.fici_cizim)
	_araba.position = Vector2(-2 * o.yy, 1)
	_araba.scale.x = o.yy                                   # yol batıya gidiyorsa araba da oraya bakar
	_fitil.scale.x = o.yy
	add_child(_araba)
	o.manzara.kasvette_yan(o.manzara.lamba(_araba, Vector2(-14, -30), 64, Color("f5a942"), 0.55))
	_asili = Resim.dur("dunya/fener")
	_asili.position = Vector2(-14, -26)
	o.manzara.isiksiz(_asili)
	_araba.add_child(_asili)
	_fitil.draw.connect(_fitil_ciz)
	add_child(_fitil)
	_fitil_isik = o.manzara.lamba(_fitil, Vector2.ZERO, 58, Color("ffcf6a"), 0.0)
	_bayrak.texture = load("res://assets/yapi/bayrak.png")
	_bayrak.hframes = 3
	_bayrak.centered = false
	_bayrak.position.x = 2
	_bayrak.visible = false
	_direk.add_child(_bayrak)
	_aski.position = Vector2(-17, -47)
	_direk.add_child(_aski)
	for i in 3:
		var f := Resim.dur("dunya/fener")
		f.z_index = 1
		f.visible = false
		o.manzara.isiksiz(f)
		o.manzara.kasvette_yan(o.manzara.lamba(f, Vector2(0, -4), 36, Color("f5a942"), 1.0))
		o.add_child(f)
		_fenerler.append(f)
	odeme = Odeme.yap(&"fitil", o.B.bedel[&"fitil"], -66, _yakilir, _odendi)
	odeme.z_as_relative = false
	odeme.menzil = o.A.fitil_menzili
	add_child(odeme)
	visible = false


func fici_var() -> bool:
	return _direk != null and _direk.seviye > 0 and not oyun.yuva_yok


func surer() -> bool:
	return evre != YOK


## Bugün baskına çıkılabilir mi: günde bir kez, akşama yetecek kadar vakit varken.
func vakit_var() -> bool:
	return son_gun != oyun.gun and not oyun.gece and oyun.gun_kalan() >= oyun.A.baskin_kalan


## Bayrak ödenebilir mi.
func hazir() -> bool:
	return fici_var() and _direk.seviye >= oyun.B.fici_sayisi() and evre == YOK and vakit_var() \
		and oyun.saglam_sayisi(Kisi.SILAH) >= oyun.A.baskin_en_az and oyun.rol_var(Kisi.CEKIC)


## Kulesi olan yanın birinci silahlısı evde kalır; geriye az kişi kalıyorsa herkes gider.
func gidecekler() -> Array[Kisi]:
	var hepsi: Array[Kisi] = []
	hepsi.assign(oyun.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.SILAH and not k.yolcu and not k.yarali))
	var giden: Array[Kisi] = []
	giden.assign(hepsi.filter(func(k: Kisi) -> bool: return oyun.seviye(&"KE" if k.yan == oyun.yy else &"KW") == 0 or oyun.rol_sirasi(k) > 0))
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
	oyun.ses.cal(&"bayrak", position.x)
	oyun.olay.emit(&"baskin", &"")


func uye_mi(k: Kisi) -> bool:
	return evre != YOK and (k == iten or uyeler.has(k))


## Liderin mermisi arabanın yanında da dolar.
func yakin(x: float) -> bool:
	return evre in [TOPLAN, YURU, AGIZ] and absf(x - position.x) < 60.0


func _physics_process(dt: float) -> void:
	if _direk == null:
		return
	visible = fici_var()
	if oyun.vitrin or oyun.bitti:
		return
	_bayrak_isle(dt)
	_fener_isle()
	_aski.visible = fici_var()
	if _direk.seviye > 1 and not _ikinci:
		_ikinci = true
		_araba.texture = load("res://assets/%s2.png" % oyun.B.fici_cizim)
	_aski.frame = mini(oyun.saglam_sayisi(Kisi.SILAH), 3) if evre in [YOK, DONUS] else 0
	_asili.modulate = Color.WHITE if evre != YOK or vakit_var() else Color(0.3, 0.27, 0.27)
	odeme.uzaktan = _yakilir() and absf(oyun.lider.position.x - position.x) < oyun.A.fitil_gorunur
	_yurur = false
	if evre == YOK:
		return
	_t += dt
	uyeler.assign(uyeler.filter(func(k: Variant) -> bool: return is_instance_valid(k) and oyun.kisiler.has(k) and k.rol == Kisi.SILAH and not k.yarali))
	if evre in [TOPLAN, YURU, AGIZ]:
		if uyeler.size() * 2 < _basta or not oyun.lider.ayakta() or (oyun.gece and evre != AGIZ):
			_don()
	_iten_sec()
	_yuva_bosalt()
	match evre:
		TOPLAN:
			if _t > oyun.A.baskin_toplanma or uyeler.all(func(k: Kisi) -> bool: return absf(k.position.x - _sira_yeri(k)) < 6.0):
				evre = YURU
		YURU: _yuru(dt)
		AGIZ:
			_lideri_bekle(dt, 600.0)
			_t = _t if _yakilir() else 0.0
			if _t > (oyun.A.fitil_kendi if oyun.lider.canta == 0 else oyun.A.fitil_sabir):  # lider yakmadı: takım kendisi yakar
				_yak()
		FITIL:
			_fitil.queue_redraw()
			_fitil_isik.position = _fitil_ucu()
			if _kivilcim != null:
				_kivilcim.position = _fitil_isik.position * _fitil.scale
			oyun.manzara.lamba_gucu(_fitil_isik, 0.8 + 0.5 * _t / oyun.A.fitil_suresi + 0.25 * sin(_t * 43.0))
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
	var esik := 60.0 + oyun.A.yuva_uyanma                   # yuva, lider arabanın yanına gelmeden uyandırılmaz
	_lideri_bekle(dt, oyun.A.lider_yakin if not _uyandi and _yuvaya() < esik else oyun.A.lider_geride)
	if evre != YURU:
		return
	var engel := oyun.A.araba_engel if not _uyandi else oyun.A.ates_engel
	var yol_acik := oyun.zombi_yakin(position.x, engel) == null and (_cikan >= _cikacak or not _uyandi or _yuvaya() > oyun.A.ates_hatti)
	if yol_acik and _bekle <= 0.0 and iten != null and absf(iten.position.x - _iten_yeri()) < 12.0:
		_yurur = true
		position.x += oyun.yy * oyun.A.araba_hizi * dt
		_yuvarla(oyun.A.araba_hizi * dt)
	if not _uyandi and _bekle <= 0.0 and _yuvaya() < esik - 2.0:
		_uyandi = true
		_cikacak = oyun.B.yuvadan(oyun.gun) + maxi(0, _basta - oyun.B.yuva_dalga_kisi) * oyun.B.yuva_dalga_kisi_artis
		oyun.yuva_uyandi()
	if _yuvaya() <= 70.0:
		evre = AGIZ
		_t = 0.0
		oyun.olay.emit(&"agizda", &"")


## Lider arkada kaldıysa takım durur ve bakar; çok geride kalıp gelmezse döner, bayrağın hurdası direğin dibinde bekler.
func _lideri_bekle(dt: float, uzak: float) -> void:
	var geride := (position.x - oyun.lider.position.x) * oyun.yy
	if geride <= uzak:
		_bekle = 0.0
		return
	_bekle += dt
	if geride <= oyun.A.lider_geride:
		_bekle = minf(_bekle, 1.0)
	if _bekle > oyun.A.lider_bekle:
		oyun.dusur(_direk.position.x, oyun.B.bedel[&"BA"], 0.0, -40.0)
		_don()


## Çekilince ipte yükselir; başarısız dönüşte iner. Bugün artık çıkılamıyorsa yarıda asılı kalır.
func _bayrak_isle(dt: float) -> void:
	var yer := 0.0
	if _direk.seviye > 0:
		if oyun.yuva_yok or evre in [TOPLAN, YURU, AGIZ, FITIL]:
			yer = 1.0
		elif not vakit_var():
			yer = 0.5
	_cekili = move_toward(_cekili, yer, dt / 1.1)
	_bayrak.visible = _cekili > 0.0
	_bayrak.position.y = roundf(lerpf(-44.0, -107.0, _cekili))
	_bayrak.frame = int(oyun.gecen * 5.0) % 3


## Kayıttan açılınca: yuva yoksa bez zaten tepededir.
func bayrak_koy() -> void:
	_cekili = 1.0 if oyun.yuva_yok else 0.0


func _fener_isle() -> void:
	for i in _fenerler.size():
		var f := _fenerler[i]
		f.visible = evre != YOK and i * 2 < uyeler.size() and is_instance_valid(uyeler[i * 2])
		if f.visible:                                       # belinde, adımla hafif sallanır
			var k := uyeler[i * 2]
			var salla := 1.0 if k.cizim.animation == &"walk" and k.cizim.frame % 3 == 0 else 0.0
			f.position = k.position + Vector2(k.cizim.position.x - k.yon * 9.0, -14.0 - salla)


## Araba ilerledikçe teker döner, kasa sekerek gider, ara ara gıcırdar.
func _yuvarla(yol: float) -> void:
	var once := _teker
	_teker += yol
	_araba.frame = int(_teker / 5.0) % 2
	_araba.position.y = 0.0 if fmod(_teker, 34.0) < 4.0 else 1.0
	if int(_teker / 78.0) != int(once / 78.0):
		oyun.ses.cal(&"gicir", position.x, oyun.zar.randf_range(0.9, 1.1))
	if int(_teker / 26.0) != int(once / 26.0):
		oyun.kirinti(Vector2(position.x + 8.0 * oyun.yy, -1), [Color("87664a"), Color("6b4e38")], 2, 24.0)


func _iten_sec() -> void:
	if evre == DONUS or evre == FITIL:
		return
	if iten != null and is_instance_valid(iten) and oyun.kisiler.has(iten) and not iten.icerde and not iten.yarali and iten.rol in [Kisi.CEKIC, Kisi.SILAH]:
		return
	iten = null
	var en := INF
	for k in oyun.kisiler:
		var m := absf(k.position.x - position.x)
		if k.rol == Kisi.CEKIC and not k.icerde and not k.yolcu and not k.yarali and m < en and (m < 900.0 or evre == TOPLAN):
			en = m
			iten = k
	if iten == null and not uyeler.is_empty():
		iten = uyeler[0]


func _iten_yeri() -> float:
	return position.x - 24.0 * oyun.yy


## Arabanın yuvaya kalan yolu.
func _yuvaya() -> float:
	return (oyun.B.yuva_x - position.x) * oyun.yy


## Yuva uyanınca ağızdan sırayla zombi çıkar; her üçüncüsü koşandır, sonuncusunu bölge belirler.
func _yuva_bosalt() -> void:
	if not _uyandi or evre not in [YURU, AGIZ] or _cikan >= _cikacak or oyun.gecen < _son_cikis + oyun.A.yuva_ara:
		return
	_son_cikis = oyun.gecen
	var son := oyun.B.yuva_son if _cikan == _cikacak - 1 else &""
	var z := oyun.zombi_yap(oyun.B.yuva_x, son if son != &"" else (&"kosan" if _cikan % 3 == 2 else &"yuruyen"))
	z.yuvadan = true
	z.belir()
	_cikan += 1
	oyun.yuva_gozu(1.0 - float(_cikan) / _cikacak)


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
	tw.tween_callback(func() -> void: oyun.ses.cal(&"fitil", position.x, 1.0 + 0.09 * _t))  # yaklaştıkça tizleşir
	tw.tween_interval(1.0)
	_kivilcim = CPUParticles2D.new()
	_kivilcim.position = FITIL_YOLU[-1] * _fitil.scale
	_kivilcim.amount = 22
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


## Fitilin yanmamış boyu, yolun parçası cinsinden.
func _fitil_boyu() -> float:
	return clampf(1.0 - _t / oyun.A.fitil_suresi, 0.0, 0.999) * (FITIL_YOLU.size() - 1)


func _fitil_ucu() -> Vector2:
	var u := _fitil_boyu()
	return FITIL_YOLU[int(u)].lerp(FITIL_YOLU[int(u) + 1], u - int(u))


func _fitil_ciz() -> void:
	if evre != FITIL:
		return
	var uc := _fitil_ucu()
	var tam := int(_fitil_boyu())
	for i in tam + 1:
		_fitil.draw_line(FITIL_YOLU[i], uc if i == tam else FITIL_YOLU[i + 1], Color("bab089"), 1.0)
	_fitil.draw_rect(Rect2(uc - Vector2(1, 1), Vector2(3, 3)), Color("ffe9a0"))


func _patlat() -> void:
	_kivilcim.queue_free()
	_fitil.queue_redraw()
	oyun.manzara.lamba_gucu(_fitil_isik, 0.0)
	_basardi = true
	evre = DONUS
	oyun.yuvayi_yik(position.x)


func _don() -> void:
	evre = DONUS
	iten = null
	oyun.yuva_yatisti()
	oyun.olay.emit(&"baskin_dondu", &"")


## Sabah araba direğin dibindedir; yuvanın önünde kalan aletleri de o getirir.
func sabah() -> void:
	olen = 0
	if _direk == null or evre not in [YOK, DONUS]:
		return
	position.x = _direk.position.x
	if not fici_var():
		return
	var i := 0
	for a in oyun.aletler:
		if (oyun.B.yuva_x - a.position.x) * oyun.yy < oyun.A.kovalama.y:
			a.position.x = position.x - (34.0 + 13.0 * i) * oyun.yy
			i += 1


## Sıradaki yeri. Yürürken arabanın önünde; yuva uyanınca yalnız öncü önde kalır, ötekiler ve lider arkadan
## aynı yere ateş eder. Zombi yaklaşınca ve ağızda öncü de geri çekilir. Kimse sırasını değiştirmez.
func _sira_yeri(k: Kisi) -> float:
	var i := uyeler.find(k)
	if not _uyandi:
		return position.x + (36.0 + ARALIK * i) * oyun.yy
	var oncu := evre != AGIZ and oyun.zombi_yakin(position.x + 30.0 * oyun.yy, oyun.A.oncu_cekilme) == null
	var arkada := uyeler.size() - 1 - i - int(oncu)
	return position.x + (30.0 if arkada < 0 else -48.0 - ARALIK * arkada) * oyun.yy


## Takımdaki kişinin adımı; true ise kişi başka iş yapmaz.
func yonet(k: Kisi, dt: float) -> bool:
	if not uye_mi(k):
		return false
	if evre == DONUS and _basardi and k.vur():
		return true
	match evre:
		DONUS:
			if _basardi and k.odeme.gorunur and oyun.arac.erken_yer():    # lider yer verecek: durup ona bakar
				k.bak(int(signf(oyun.lider.position.x - k.position.x)))
				k.oynat(&"idle")
				return true
			var telas := not _basardi or oyun.gece or oyun.akin_var()
			k.yola(150.0 * k.yan, dt, oyun.A.kacis_hiz if telas else oyun.A.koylu_hiz)
		FITIL:
			k.yola(oyun.B.yuva_x - (420.0 + ARALIK * uyeler.find(k)) * oyun.yy, dt, oyun.A.kacis_hiz)
		_:
			var yurur := not k.git(_iten_yeri() if k == iten else _sira_yeri(k), oyun.A.baskin_hizi, dt) or _yurur
			if k != iten and k.vur(yurur):                  # herkes sıradaki yerini korur: yürürken önüne, yerindeyken her yana ateş eder
				return true
			var bakar := _bekle > 0.0 or _yakilir()         # iş lidere kaldı: iten ona dönüp el eder
			if not yurur:
				k.bak(int(signf(oyun.lider.position.x - k.position.x)) if bakar else oyun.yy)
			k.oynat(&"walk" if yurur else (&"el" if bakar and k == iten else &"idle"))
	return true
