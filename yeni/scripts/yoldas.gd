class_name Yoldas
extends Figur
## Bir bölgede bulunup sonra bizimle gelen kişi: Leyla, ileride Kemal ve Selim. Nüfusa sayılmaz, vurulmaz, koltuk tutmaz.
## Bulunduğu bölgede kilitli bir kapının ardındadır; çıkınca eve yürür ve bildiği yapıyı öğretir (`Bolge.ogretir`).

enum {KAPALI, YOLDA, EVDE}
## Görünüşü: çizim adı, kareleri ve renk payı. Leyla'nın kendi çizimi gelene dek Ece'ninki açılır.
const CIZIM := {&"leyla": ["ece", Resim.ECE, Color(1.25, 1.22, 1.2)]}
## Kampta yanında durduğu yapı; yazılmayan ateşin başındadır.
const YANI := {&"leyla": &"RE"}
## Sırayla söylenir; yalnız oyuncu yanındayken.
const TANISMA: Array[StringName] = [&"kapi", &"karyola", &"revir"]

var ad: StringName
var hal := EVDE
var bindi := false
## Bölgesindeki kapısı; bizimle gelende yoktur.
var odeme: Odeme
## Yoldaki durağını geçti.
var durdu := false
var _kapi: Sprite2D
var _bekle := 0.0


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
	o._sus("dunya/hst_sedye", o.B.yoldas_durak - 34.0, -6)
	o._sus("dunya/hst_sedye", o.B.yoldas_durak + 30.0, -6)
	_kapi = o._sus("dunya/hst_kapi", o.B.yoldas_x, -6)
	o.manzara.lamba(_kapi, Vector2(0, -62), 62, Color("f5b75a"), 0.9)
	odeme = Odeme.yap(&"LK", o.B.bedel[&"LK"], -122, func() -> bool: return hal == KAPALI and not o.gece, _odendi)
	odeme.position.x = o.B.yoldas_x
	o.add_child(odeme)
	_kapi_ciz()


func _kapi_ciz() -> void:
	visible = hal != KAPALI and not bindi
	if _kapi != null and hal != KAPALI:
		_kapi.texture = preload("res://assets/dunya/hst_kapi_acik.png")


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
	oyun.ses.cal(&"kapi", position.x)
	oyun.olay.emit(&"yoldas", ad)


## Evdeki yeri.
func evi() -> float:
	var y: StringName = YANI.get(ad, &"")
	if oyun.yapilar.has(y):
		var x := oyun.yapilar[y].position.x
		return x - 72.0 * signf(x)
	return oyun.B.ates_x - oyun.yy * (77.0 + 26.0 * oyun.yoldaslar.find(self))


func _lider_yakin(uzak: float) -> bool:
	return oyun.lider.ayakta() and absf(oyun.lider.position.x - position.x) < uzak


## Tanışma sözlerini arayla söyler; söylediyse true.
func _tanis(son: StringName) -> bool:
	for s in TANISMA:
		if oyun.B.sozler.has(s) and not oyun.ece.soylenen.has(s):
			if s == &"revir" and oyun.seviye(&"RE") > 0:    # yapılmışsa söylemeye gerek yok
				return false
			oyun.ece.soyle(s)
			_bekle = 4.2
			bak(signi(int(oyun.lider.position.x - position.x)))
			oynat(&"point" if s == &"karyola" else &"idle")
			return true
		if s == son:
			break
	return false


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
			if _lider_yakin(330.0) and _tanis(&"karyola"):
				return
		if _lider_yakin(240.0) and _tanis(&"karyola" if durdu else &"kapi"):
			return
		if git(evi(), 90.0, dt):
			hal = EVDE
			for y in oyun.B.ogretir:
				if not oyun.ogrenilen.has(y):
					oyun.ogrenilen.append(y)
		else:
			oynat(&"walk")
		return
	if not git(evi(), 80.0, dt):
		oynat(&"walk")
		return
	bak(-int(signf(position.x)) if absf(oyun.lider.position.x - position.x) > 200.0 else signi(int(oyun.lider.position.x - position.x)))
	oynat(&"idle")
	if _lider_yakin(150.0) and not oyun.gece and not _tanis(&"revir") and oyun.B.sozler.has(ad):
		oyun.ece.soyle(ad)                                  # sonraki bölgelerde ara sıra tek söz
