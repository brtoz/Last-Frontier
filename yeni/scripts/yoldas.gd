class_name Yoldas
extends Figur
## Bir bölgede bulunup sonra bizimle gelen kişi: Leyla, Kemal, Selim. Nüfusa sayılmaz, vurulmaz, koltuk tutmaz.
## Bulunduğu bölgede kilitli bir kapının ardındadır; çıkınca eve yürür ve bildiği yapıyı öğretir (`Bolge.ogretir`).
## Selim başkadır (`bedel.KO`): kapısı açılmaz, adamlarını bir geceliğine hurdaya verir. Yuva patlayınca akşam kendisi gelir,
## adamları artık parasızdır; ertesi gün aracın kartını getirir (`Bolge.kart`).

enum {KAPALI, YOLDA, EVDE}
## Görünüşü: çizim adı, kareleri ve renk payı.
static var CIZIM := {&"leyla": ["leyla", Resim.LEYLA, Color.WHITE], &"kemal": ["kemal", Resim.KEMAL, Color.WHITE],
	&"selim": ["selim", Resim.SELIM, Color.WHITE]}
## Kampta yanında durduğu yapı ve ondan uzaklığı; yazılmayan ateşin başındadır.
const YANI := {&"leyla": [&"RE", 72.0], &"kemal": [&"PR", 40.0], &"selim": [&"ST", -30.0]}
## Kapıda, yoldaki durağında ve evde (öğrettiği yapı için). Sırayla söylenir; yalnız oyuncu yanındayken.
const TANISMA: Array[StringName] = [&"kapi", &"durak", &"yapi"]
## Sonraki bölgelerde kendi sözleri: `Bolge.sozler` içinde `leyla`, `leyla2`, `leyla3`... Günde en çok biri.
const SOZ_ARASI := 25.0

var ad: StringName
var hal := EVDE
var bindi := false
## Bölgesindeki kapısı; bizimle gelende yoktur.
var odeme: Odeme
## Yoldaki durağını geçti.
var durdu := false
var _kapi: Sprite2D
var _isik: Sprite2D
## Kapısı bir süreliğine aralık.
var _aralik: Tween
var _bekle := 0.0
var _soz_gunu := 0
## Lider yanında ne kadardır duruyor: söz hemen değil, bir süre sonra gelir.
var _yaninda := 0.0


func dogur(o: Oyun, kim: StringName, nasil: int, x: float) -> void:
	ad = kim
	hal = nasil
	kur(o, &"kisi")
	cizim.sprite_frames = Resim.karakter(CIZIM[ad][0], CIZIM[ad][1])
	cizim.modulate = CIZIM[ad][2]
	cizim.play(&"idle")
	position.x = x
	if o.B.yoldas != ad:
		return
	for kayma in o.B.durak_sus:
		o._sus(o.B.durak_sus[kayma], o.B.yoldas_durak + kayma, -5)
	if o.B.kapi_cizim != "":
		_kapi = o._sus(o.B.kapi_cizim, o.B.yoldas_x, -6)
		_kapi.offset.x = o.B.kapi_kayma
		_isik = Resim.dur(o.B.kapi_cizim + "_isik")
		_isik.offset.x = o.B.kapi_kayma
		o.manzara.isiksiz(_isik)
		_kapi.add_child(_isik)
		o.manzara.lamba(_kapi, Vector2(0, -66), 62, Color("f5b75a"), 0.9)
	if o.B.kapi_baca != Vector2.ZERO:
		_baca_kur()
	if o.B.uzak_pencere.has_area():
		o.manzara.uzak_isik_kur(o.B.uzak_pencere)
	if komsulu():
		odeme = Odeme.yap(&"KO", o.B.bedel[&"KO"], -122, _komsu_acik, _komsu_odendi)
	else:
		odeme = Odeme.yap(&"LK", o.B.bedel[&"LK"], -122, func() -> bool: return hal == KAPALI and not o.gece, _odendi)
	odeme.position.x = o.B.yoldas_x
	o.add_child(odeme)
	_kapi_ciz()


func _kapi_ciz() -> void:
	visible = hal != KAPALI and not bindi
	if hal == KAPALI or oyun.B.yoldas != ad:
		return
	oyun.manzara.uzak_isik = false
	if _kapi != null:
		_kapi.texture = load("res://assets/%s_acik.png" % oyun.B.kapi_cizim)
		_isik.visible = false


## Bu bölgenin kişisi kapısını açmaz, adam verir.
func komsulu() -> bool:
	return oyun.B.yoldas == ad and oyun.B.bedel.has(&"KO")


## Günde bir kez, eve yetişecek kadar vakit varken.
func _komsu_acik() -> bool:
	return hal == KAPALI and not oyun.gece and not oyun.yuva_yok and oyun.komsu_gunu != oyun.gun and oyun.gun_kalan() > oyun.A.komsu_son


func _komsu_odendi() -> void:
	oyun.olay.emit(&"odendi", &"KO")
	kapi_arala(3.0)
	oyun.komsu_gel()


## Kapı bir süre açık kalır: adamları çıkarken ve sabah dönerken.
func kapi_arala(sure: float) -> void:
	if hal != KAPALI or _kapi == null:
		return
	if _aralik == null or not _aralik.is_valid():
		oyun.ses.cal(&"demir_kapi", oyun.B.yoldas_x, 1.15)
		_kapi.texture = load("res://assets/%s_acik.png" % oyun.B.kapi_cizim)
	else:
		_aralik.kill()
	_aralik = create_tween()
	_aralik.tween_callback(func() -> void:
		if hal == KAPALI:
			_kapi.texture = load("res://assets/%s.png" % oyun.B.kapi_cizim)
			oyun.ses.cal(&"demir_kapi", oyun.B.yoldas_x, 0.95)).set_delay(sure)


## Bacası tüter: orada insan var. Tozlu turuncu, rüzgârla doğuya yatar; Selim gelse de halkı oradadır.
func _baca_kur() -> void:
	var d := CPUParticles2D.new()
	d.position = oyun.B.kapi_baca
	d.texture = preload("res://assets/efekt/duman.png")
	var m := CanvasItemMaterial.new()
	m.particles_animation = true
	m.particles_anim_h_frames = 3
	m.particles_anim_v_frames = 1
	d.material = m
	d.show_behind_parent = true
	d.amount = 16
	d.lifetime = 8.0
	d.preprocess = 8.0
	d.anim_offset_max = 1.0
	d.direction = Vector2(0.6, -1)
	d.spread = 7.0
	d.gravity = Vector2(4.5, 1.6)
	d.initial_velocity_min = 15.0
	d.initial_velocity_max = 20.0
	d.scale_amount_min = 0.5
	d.scale_amount_max = 0.7
	var boy := Curve.new()
	boy.add_point(Vector2(0.0, 0.3))
	boy.add_point(Vector2(1.0, 1.0))
	d.scale_amount_curve = boy
	var g := Gradient.new()
	g.set_color(0, Color(0.52, 0.36, 0.27, 0.75))
	g.set_color(1, Color(0.72, 0.55, 0.42, 0.0))
	d.color_ramp = g
	_kapi.add_child(d)


## Yuva patladı: akşam (gece patladıysa hemen) kendisi gelir, adamları her akşam parasız durur.
func _komsu_isle() -> void:
	if not oyun.yuva_yok or oyun.arac.gidiyor or not (oyun.gece or oyun.gun_kalan() < oyun.A.komsu_aksam):
		return
	if hal == KAPALI:
		if not oyun.ece.soylenen.has(&"kapi"):              # o söz artık geçersiz
			oyun.ece.soylenen.append(&"kapi")
		cik()
	if oyun.komsu_gunu != oyun.gun:
		oyun.komsu_gel()


## Ertesi gün kartı araca götürür; lider yanında olmasa da. Sözünü lider gelince söyler, sonra biner; lider o gün gelmezse akşam
## evine döner, sabah yine bekler. true: başka iş yapmaz.
func _kart_getir(dt: float) -> bool:
	var arac := oyun.arac
	if not (oyun.B.kart and komsulu() and oyun.yuva_yok) or oyun.gece or (not arac.kart and oyun.gun_kalan() < oyun.A.komsu_aksam):
		return false
	if arac.kart and (oyun.ece.soylenen.has(&"kart2") or oyun.gun_kalan() < oyun.A.alaca):
		return false
	if not git(arac.position.x + 40.0 * oyun.yy, 90.0, dt):
		oynat(&"walk")
		return true
	if not arac.kart:
		arac.kart_tak()
	kayma = 16.0 * oyun.yy                                 # aracın önünde bekleyenlerin üstüne binmesin
	bak(signi(int(oyun.lider.position.x - position.x)))
	oynat(&"idle" if arac.kart_camda() else &"point")       # sözü bitene dek kart elinde, uzatır
	if _lider_yakin(260.0):
		if not oyun.ece.soylenen.has(&"kart"):
			oyun.ece.soyle(&"kart", self)
			_bekle = 4.2
		else:
			oyun.ece.soyle(&"kart2", self)
			_bekle = 3.6
	return true


## Fıçıların altından çıkan damgayı Leyla tanır: lider oradayken yanına yürür. true: başka iş yapmaz.
func _damga(dt: float) -> bool:
	if ad != &"leyla" or oyun.gece or not oyun.B.sozler.has(&"damga") or oyun.ece.soylenen.has(&"damga"):
		return false
	var e := oyun.enkazlar[0]
	if e.katman == e.tam or absf(oyun.lider.position.x - e.position.x) > 220.0 or oyun.gun_kalan() < 50.0 or oyun.baskin.surer():
		return false
	if git(e.position.x - 44.0 * oyun.yy, 105.0, dt):
		oyun.ece.soyle(&"damga", self)
		_bekle = 4.0
	else:
		oynat(&"walk")
	return true


func _odendi() -> void:
	oyun.olay.emit(&"odendi", &"LK")
	cik()


## Kapı açıldı ya da beklemekten yoruldu: eve yürür.
func cik() -> void:
	if hal != KAPALI:
		return
	hal = YOLDA
	position.x = oyun.B.yoldas_x
	_bekle = 0.8
	_kapi_ciz()
	oyun.ses.cal(&"demir_kapi", position.x)
	oyun.arac.tazele()
	oyun.olay.emit(&"yoldas", ad)


## Evdeki yeri.
func evi() -> float:
	if oyun.B.yoldas_yeri.has(ad):
		return oyun.B.yoldas_yeri[ad]
	var y: Array = YANI.get(ad, [&"", 0.0])
	if oyun.yapilar.has(y[0]):
		var x := oyun.yapilar[y[0]].position.x
		return x - y[1] * signf(x)
	return oyun.B.ates_x - oyun.yy * (77.0 + 26.0 * oyun.yoldaslar.find(self))


## Başında duracağı yatan: [yeri, bakacağı yön]; kimse yatmıyorsa boş.
func _hasta() -> Array:
	if ad != &"leyla" or oyun.seviye(&"RE") == 0:
		return []
	for k in oyun.kisiler:
		if k._yatiyor:
			return [k.position.x + (-36.0 if k.yatak == 0 else 38.0), 1 if k.yatak == 0 else -1]
	return []


func _lider_yakin(uzak: float) -> bool:
	return oyun.lider.ayakta() and absf(oyun.lider.position.x - position.x) < uzak


## Kendi bölgesinde tanışma sözlerini arayla söyler; söylediyse true.
func _tanis(son: StringName) -> bool:
	if oyun.B.yoldas != ad:
		return false
	for s in TANISMA:
		if oyun.B.sozler.has(s) and not oyun.ece.soylenen.has(s):
			if s == &"yapi" and oyun.B.ogretir.all(func(y: StringName) -> bool: return oyun.seviye(y) > 0):   # yapılmışsa söylemeye gerek yok
				return false
			if s == &"kapi" and oyun.seviye(&"K") < 2 and oyun.B.sozler.has(&"kapi_erken"):   # kamyona henüz ödenmiyor: önce eve yöneltir
				oyun.ece.soyle(&"kapi_erken")
				oyun.ece.soylenen.append(s)
			else:
				oyun.ece.soyle(s)
			_bekle = 4.2
			bak(signi(int(oyun.lider.position.x - position.x)))
			oynat(&"point" if s == &"durak" else &"idle")
			return true
		if s == son:
			break
	return false


## Bizimle geldiği bölgelerde ara sıra, lider yanında oyalanırken kendi ağzından tek söz.
func _kendi_sozu(dt: float) -> void:
	if oyun.B.yoldas == ad or oyun.gece or _soz_gunu == oyun.gun or not _lider_yakin(150.0):
		_yaninda = 0.0
		return
	_yaninda += dt
	if _yaninda < 3.0 or oyun.gecen < oyun.ece.son_soz + SOZ_ARASI:
		return
	var i := 1
	var s := ad
	while oyun.B.sozler.has(s) and oyun.ece.soylenen.has(s):
		i += 1
		s = StringName("%s%d" % [ad, i])
	if oyun.B.sozler.has(s):
		_soz_gunu = oyun.gun
		oyun.ece.soyle(s, self)


## Aracın ustası: baskında arabanın yanında yürür, parası ödenmiş parça varsa gündüz gidip takar, akşama döner.
func _usta(dt: float) -> bool:
	var arac := oyun.arac
	if arac.usta_surer:                                     # kamyonu kapıya getiriyor
		visible = false
		position.x = arac.position.x + 11.0 * oyun.yy
		return true
	visible = true
	var hedef := 0.0
	var hiz := 90.0
	var b := oyun.baskin
	var yer: IsYeri = arac
	var p := oyun.tesis.isi() if oyun.tesis != null else null
	if oyun.B.kapi_isigi > 0.0 and b.evre in [Baskin.TOPLAN, Baskin.YURU, Baskin.AGIZ]:
		hedef = b.position.x - 74.0 * oyun.yy
	elif oyun.B.kapi_isigi > 0.0 and b.evre == Baskin.FITIL:
		hedef = oyun.B.yuva_x - 470.0 * oyun.yy
		hiz = oyun.A.kacis_hiz
	elif arac.kalan > 0.0 and not oyun.gece and not b.surer() and oyun.gun_kalan() > oyun.A.isaret_ani + (absf(arac.position.x) + absf(position.x - arac.is_x())) / hiz:   # akşam işaretine yetişir
		hedef = arac.is_x()
	elif p != null and not oyun.gece and oyun.gun_kalan() > oyun.A.isaret_ani + (absf(p.position.x) + absf(position.x - p.position.x)) / hiz:
		yer = p
		hedef = p.position.x - 20.0 * signf(p.position.x)
	else:
		return false
	if not git(hedef, hiz, dt):
		oynat(&"walk")
	elif b.surer():
		bak(oyun.yy)
		oynat(&"idle")
	else:
		bak(int(signf(p.position.x)) if yer == p else oyun.yy if arac.asama < 2 else -oyun.yy)
		oynat(&"work")
		if int(oyun.gecen / 0.75) != int((oyun.gecen - dt) / 0.75):
			oyun.ses.cal(&"cekic_a", position.x)
			oyun.vurus_izi(yer, position.x + 14.0 * yon)
			yer.vuruldu()
		yer.calis(dt, null)
	return true


## Kapalı kapının ardında çalışır: aralıktan kaynak ışığı çakar, arada iki çekiç duyulur.
func _icerde_calis(dt: float) -> void:
	var a := fmod(oyun.gecen, 5.2)
	_isik.modulate.a = (1.0 if fmod(a * 11.0, 1.0) < 0.55 else 0.35) if a < 1.9 and fmod(a, 0.8) < 0.6 else 0.5
	for vurus: float in [3.0, 3.5]:
		if a >= vurus and a - dt < vurus:
			oyun.ses.cal(&"cekic_a", position.x, 0.8)


func adim(dt: float) -> void:
	_bekle -= dt
	if komsulu():
		_komsu_isle()
		if hal == KAPALI and not oyun.gece and not oyun.varis and _lider_yakin(170.0):   # sürgülü gözün ardından; varışta önünden geçerken susar
			if not oyun.ece.soylenen.has(&"kapi"):
				oyun.ses.cal(&"surgu", position.x)
			oyun.ece.soyle(&"kapi")
	if hal == KAPALI:
		if oyun.B.kapi_calisan and oyun.B.yoldas == ad:
			_icerde_calis(dt)
		return
	var arac := oyun.arac
	if bindi:
		position.x = arac.position.x + 11.0 * oyun.yy
		return
	if hal == EVDE and _bekle <= 0.0 and _kart_getir(dt):
		return
	if arac.kapida() and oyun.yuva_yok and not oyun.gece and (not komsulu() or _bekle <= 0.0 and (not oyun.B.kart or oyun.ece.soylenen.has(&"kart2"))):   # kartın sözü bitmeden binmez
		if git(arac.position.x + 20.0 * oyun.yy, 105.0, dt):
			bindi = true
			visible = false
			arac.one_bindi(self, 6)
		else:
			oynat(&"walk")
		return
	if _bekle > 0.0:
		return
	if hal == YOLDA:
		if komsulu():
			durdu = true
		if not durdu and (position.x - oyun.B.yoldas_durak) * signf(oyun.B.yoldas_x - oyun.B.yoldas_durak) <= 0.0:
			durdu = true
			if _lider_yakin(330.0) and _tanis(&"durak"):
				return
		if _lider_yakin(240.0) and _tanis(&"durak" if durdu else &"kapi"):
			return
		if git(evi(), 90.0, dt):
			hal = EVDE
			for y in oyun.B.ogretir:
				if not oyun.ogrenilen.has(y):
					oyun.ogrenilen.append(y)
		else:
			oynat(&"walk")
		return
	if _damga(dt):
		return
	if komsulu() and _lider_yakin(200.0) and (oyun.gece or oyun.gun_kalan() < oyun.A.komsu_aksam):
		oyun.ece.soyle(&"parasiz", self)
	if oyun.B.usta == ad and _usta(dt):
		return
	if ad == &"kemal" and oyun.isaret_vakti() and absf(position.x - evi()) < 1.0:   # ağır yanı o da duyar
		bak(oyun.agir_yan())
		oynat(&"point")
		return
	var iri := oyun.iri_yani() if ad == &"kemal" else 0
	if iri != 0 and absf(position.x - evi()) < 1.0:         # karanlıktan geliyor: seslenir, ışık dönene dek gösterir
		oyun.ece.soyle(&"iri" if oyun.seviye(&"PR") > 0 else &"isiksiz")
		if oyun.seviye(&"PR") > 0 and oyun.zombiler.any(func(z: Zombi) -> bool: return z.tur == &"denek" and not z.kaciyor and z.yan == iri):
			oyun.ece.soyle(&"denek", self)
		bak(iri)
		oynat(&"point")
		return
	var hasta := _hasta()
	if not git(hasta[0] if not hasta.is_empty() else evi(), 80.0, dt):
		oynat(&"walk")
		return
	if not hasta.is_empty() and not _lider_yakin(60.0):     # yatağın başında diz çöker
		bak(hasta[1])
		oynat(&"work")
		return
	bak(-int(signf(position.x)) if absf(oyun.lider.position.x - position.x) > 200.0 else signi(int(oyun.lider.position.x - position.x)))
	oynat(&"idle")
	if _lider_yakin(150.0) and not oyun.gece and _tanis(&"yapi"):
		return
	_kendi_sozu(dt)
