class_name Ece
extends Figur
## Telsizci Ece: ilk gün feneriyle önden yürür, gerekli yerde bekler. Oyunu durdurmaz, dövüşmez, vurulmaz.

const ADIMLAR: Array[StringName] = [&"iskele", &"cekic_yeri", &"kamp", &"cekic", &"enkaz", &"duvar", &"bitti"]

## Ateş başındaki yeri.
const OCAK := -152.0
## Çantada bu kadar hurda varken kampı hatırlatır.
const CAGRI_CANTA := 10

const SOZ := {
	&"acilis": "Ateş yakmışlar. Gel.",
	&"iskele": "Üç parça yeter, bırak.",
	&"kamp": "Aç bunlar. Biri bile gelse yeter.",
	&"aksam": "Hava kararıyor. Ateşten ayrılma.",
	&"arac": "Bu yürürse buradan çıkarız.",
	&"kapanis": "Duydun mu? Yolun sonunda biri var.",
}

var sira := 0
var soylenen: Array[StringName] = []
var _hedef_sira := -1
var _hedef_x := 0.0
var _bekledi := 0.0
## Götürdüğü kamp (0 ise yok), son çağırdığı gün ve o anki köylü sayısı.
var _cagri := 0.0
var _cagri_gun := 0
var _cagri_kisi := 0
var _fener: Sprite2D


func _ready() -> void:
	kur(oyun, &"kisi")
	cizim.sprite_frames = Resim.karakter("ece", Resim.ECE)
	cizim.play(&"idle")
	_fener = oyun.manzara.lamba(self, Vector2(6, -16), 58, Color("f5a942"), 1.0)


func soyle(ad: StringName, kim: Node2D = null) -> void:
	if soylenen.has(ad):
		return
	soylenen.append(ad)
	if kim == null and not oyun.gorunur_mu(position.x):     # uzaktaysa telsizden duyulur
		kim = oyun.lider
	oyun.konus.emit(SOZ[ad], kim if kim != null else self, kim != null)
	oyun.ses.cal(&"dialogue_open", position.x)


func adim_adi() -> StringName:
	return ADIMLAR[sira]


func _tamam(ad: StringName) -> bool:
	var o := oyun
	match ad:
		&"iskele": return o.yapilar[&"K"].seviye > 0 or o.yapilar[&"K"].kalan > 0.0
		&"cekic_yeri": return o.yapilar[&"CT"].seviye > 0 or o.yapilar[&"CT"].kalan > 0.0 or (o.lider.canta < 2 and o.yapilar[&"K"].seviye > 0)
		&"kamp": return o.koylu_sayisi() > 2 or o.kampta(1100.0) == 0
		&"cekic": return o.rol_var(Kisi.CEKIC) or o.yapilar[&"CT"].raf > 0
		&"enkaz":                                         # sökülen hurda lidere geçene dek bekler, yoksa duvara parasız gidilir
			var sokuldu := o.enkazlar[0].katman < o.enkazlar[0].tam and not o.kisiler.any(func(k: Kisi) -> bool: return k.cep > 0)
			return sokuldu or ((o.enkazlar[0].kalan > 0.0 or o.enkazlar[0].katman < o.enkazlar[0].tam) and o.lider.canta >= o.A.bedel[&"DE"])
		&"duvar": return o.yapilar[&"DE"].seviye > 0 or o.yapilar[&"DE"].kalan > 0.0
	return false


## Ödenecek yerin öbür yanında durur: arkasından gelen lider yuvaların tam önünde kalır.
## Kampta sandıkla oturanın arasıdır: parasız gelen de önce sandığı açar.
func _hedef() -> float:
	if _hedef_sira != sira:
		_hedef_sira = sira
		var yer: float = {&"iskele": 0.0, &"cekic_yeri": 140.0, &"kamp": 1146.0, &"cekic": 140.0, &"enkaz": -800.0, &"duvar": 280.0}[adim_adi()]
		_hedef_x = yer + (26.0 if position.x < yer else -26.0)
	return _hedef_x


func adim(dt: float) -> void:
	var elde := cizim.animation == &"point"                # fener elle birlikte kalkar
	_fener.position = Vector2(cizim.position.x + yon * (18 if elde else 6), -38 if elde else -16)
	oyun.manzara.lamba_gucu(_fener, 0.3 if oyun.gece and absf(position.x) < 60.0 else 1.0)   # kapı ışığında yanıp beyazlamasın
	var l := oyun.lider
	if oyun.gun == 1 and not oyun.gece and oyun.gecen > 0.6:
		soyle(&"acilis")
	while adim_adi() != &"bitti" and _tamam(adim_adi()):
		sira += 1
		_bekledi = 0.0
	if oyun.gece or oyun.gun_kalan() < oyun.A.alaca:
		if oyun.gun == 1 and not oyun.gece:
			soyle(&"aksam")
		if git(34.0 if oyun.gece and oyun.yapilar[&"K"].seviye > 0 else OCAK, 105.0, dt):
			bak(1)
			oynat(&"idle" if oyun.gece else &"sit")
		else:
			oynat(&"walk")
		return
	if _kampa_cagir(l):
		_yol_goster(l, _cagri + (52.0 if _cagri > 0.0 else -52.0), dt)
		return
	if oyun.gun > 1 or adim_adi() == &"bitti":
		if git(OCAK, 80.0, dt):
			bak(1)
			oynat(&"sit")
		else:
			oynat(&"walk")
		return
	_yol_goster(l, _hedef(), dt)


## Sonraki günlerde çanta doluyken kampta bekleyen varsa günde bir kez sözsüz oraya yürür.
func _kampa_cagir(l: Lider) -> bool:
	if oyun.gun == 1:
		return false
	if _cagri != 0.0 and (oyun.kampta(_cagri) == 0 or oyun.koylu_sayisi() > _cagri_kisi):
		_cagri = 0.0
	elif _cagri_gun != oyun.gun and l.canta >= CAGRI_CANTA and absf(l.position.x) < 400.0 and oyun.gun_kalan() > 90.0 and oyun.koylu_sayisi() < oyun.A.nufus_hedef:
		for x: float in oyun.A.kamp:
			if oyun.kampta(x) > 0 and (_cagri == 0.0 or absf(x) < absf(_cagri)):
				_cagri = x
		_cagri_gun = oyun.gun
		_cagri_kisi = oyun.koylu_sayisi()
		_bekledi = 0.0
	return _cagri != 0.0


## Hedefe önden yürür; lider geride kalırsa durup fenerini kaldırır, gelmezse ateşe döner.
func _yol_goster(l: Lider, hedef: float, dt: float) -> void:
	var y := int(signf(hedef - position.x))
	var geride := (position.x - l.position.x) * y       # + : lider arkada
	if absf(hedef - position.x) < 1.0:
		bak(int(signf(l.position.x - position.x)))
		oynat(&"point" if absf(l.position.x - position.x) < 260.0 else &"idle")
		if adim_adi() == &"iskele" and absf(l.position.x) < 130.0:
			soyle(&"iskele")
		if adim_adi() == &"kamp" and absf(l.position.x - hedef) < 170.0:
			soyle(&"kamp")
		return
	if geride > 220.0:
		_bekledi += dt
		if _bekledi > 20.0 and absf(position.x - OCAK) > 200.0:
			git(OCAK, 80.0, dt)
			oynat(&"walk")
		else:
			bak(int(signf(l.position.x - position.x)))
			oynat(&"point")
		return
	_bekledi = 0.0
	if git(hedef, 78.0 if geride > 110.0 else 118.0, dt):
		return
	oynat(&"walk")
