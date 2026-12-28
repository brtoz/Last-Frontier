class_name Yoldas
extends Figur
## Bir bölgede bulunup sonra bizimle gelen kişi: Leyla, ileride Kemal ve Selim. Nüfusa sayılmaz, vurulmaz, koltuk tutmaz.
## Bulunduğu bölgede kilitli bir kapının ardındadır; çıkınca eve yürür ve bildiği yapıyı öğretir (`Bolge.ogretir`).

enum {KAPALI, YOLDA, EVDE}
## Görünüşü: çizim adı, kareleri ve renk payı.
static var CIZIM := {&"leyla": ["leyla", Resim.LEYLA, Color.WHITE]}
## Kampta yanında durduğu yapı; yazılmayan ateşin başındadır.
const YANI := {&"leyla": &"RE"}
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
	if o.B.uzak_pencere.has_area():
		o.manzara.uzak_isik_kur(o.B.uzak_pencere)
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
	oyun.olay.emit(&"yoldas", ad)


## Evdeki yeri.
func evi() -> float:
	var y: StringName = YANI.get(ad, &"")
	if oyun.yapilar.has(y):
		var x := oyun.yapilar[y].position.x
		return x - 72.0 * signf(x)
	return oyun.B.ates_x - oyun.yy * (77.0 + 26.0 * oyun.yoldaslar.find(self))


## Başında duracağı yatan: [yeri, bakacağı yön]; kimse yatmıyorsa boş.
func _hasta() -> Array:
	if YANI.get(ad, &"") != &"RE" or oyun.seviye(&"RE") == 0:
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


func adim(dt: float) -> void:
	_bekle -= dt
	if hal == KAPALI:
		return
	var arac := oyun.arac
	if bindi:
		position.x = arac.position.x + 11.0 * oyun.yy
		return
	if arac.kapida() and oyun.yuva_yok and not oyun.gece:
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
