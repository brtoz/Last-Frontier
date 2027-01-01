class_name Ece
extends Figur
## Telsizci Ece: ilk gün feneriyle önden yürür, gerekli yerde bekler. Oyunu durdurmaz, dövüşmez, vurulmaz.

## Ateşin yanındaki yeri (ateşe göre).
const OCAK := -51.0
## Çantada bu kadar hurda varken kampı hatırlatır.
const CAGRI_CANTA := 10

## Ön koltukta oturuyor.
var bindi := false
var sira := 0
## İlk gün götürdüğü yerler, sırayla (`Bolge.rehber`).
var adimlar: Array[StringName] = []
var soylenen: Array[StringName] = []
## Son sözün anı (`Oyun.gecen`).
var son_soz := -99.0
var _hedef_sira := -1
var _hedef_x := 0.0
var _bekledi := 0.0
## Sözsüz çağrı: neye götürdüğü (boşsa yok), nerede duracağı, o anki köylü sayısı ve her çağrının son günü.
var _cagri := &""
var _cagri_x := 0.0
var _cagri_kamp := 0.0
var _cagri_kisi := 0
var _cagri_gun := {}
var _fener: Sprite2D


func _ready() -> void:
	adimlar.assign(oyun.B.rehber.keys())
	adimlar.append(&"bitti")
	kur(oyun, &"kisi")
	cizim.sprite_frames = Resim.karakter("ece", Resim.ECE)
	cizim.play(&"idle")
	_fener = oyun.manzara.lamba(self, Vector2(6, -16), 58, Color("f5a942"), 1.0)


## Bölgenin bir sözü, bir kez. Bölgenin kişisine ait olanı o söyler; o bölgede yazılmamışsa sessiz geçilir.
func soyle(ad: StringName, kim: Node2D = null) -> void:
	if soylenen.has(ad) or not oyun.B.sozler.has(ad):
		return
	soylenen.append(ad)
	son_soz = oyun.gecen
	if kim is Yoldas and oyun.gorunur_mu(kim.position.x):   # kendi sözü: telsizsiz, kendi ağzından
		oyun.konus.emit(oyun.B.sozler[ad], kim, false)
		oyun.ses.cal(&"dialogue_open", kim.position.x, 1.15)
		return
	if kim is Yoldas:                                       # ekranda değil: telsizden
		kim = oyun.lider
	var y := oyun.yoldasi(oyun.B.yoldas)
	if oyun.B.yoldasin_sozleri.has(ad) and y != null and oyun.gorunur_mu(y.position.x):
		oyun.konus.emit(oyun.B.sozler[ad], y, false)
		oyun.ses.cal(&"dialogue_open", y.position.x, 1.15)
		return
	if kim == null and not oyun.gorunur_mu(position.x):     # uzaktaysa telsizden duyulur
		kim = oyun.lider
	oyun.konus.emit(oyun.B.sozler[ad], kim if kim != null else self, kim != null)
	oyun.ses.cal(&"dialogue_open", position.x)


func ocak() -> float:
	return oyun.B.ates_x + OCAK * oyun.yy


func adim_adi() -> StringName:
	return adimlar[sira]


func _tamam(ad: StringName) -> bool:
	var o := oyun
	match ad:
		&"iskele": return o.yapilar[&"K"].seviye > 0 or o.yapilar[&"K"].kalan > 0.0
		&"cekic_yeri": return o.yapilar[&"CT"].seviye > 0 or o.yapilar[&"CT"].kalan > 0.0 or (o.lider.canta < 2 and o.yapilar[&"K"].seviye > 0)
		&"kamp": return o.koylu_sayisi() > 2 or o.kampta(o.kamp_yeri(o.B.rehber[&"kamp"])[0]) == 0
		&"cekic": return o.rol_var(Kisi.CEKIC) or o.yapilar[&"CT"].raf > 0
		&"enkaz":                                         # sökülen hurda lidere geçene dek bekler, yoksa duvara parasız gidilir
			var sokuldu := o.enkazlar[0].katman < o.enkazlar[0].tam and not o.kisiler.any(func(k: Kisi) -> bool: return k.cep > 0)
			return sokuldu or ((o.enkazlar[0].kalan > 0.0 or o.enkazlar[0].katman < o.enkazlar[0].tam) and o.lider.canta >= o.B.bedel[&"DE"])
		&"yoldas": return o.yoldasi(o.B.yoldas) == null or o.B.bedel.has(&"KO") and (o.ece.soylenen.has(&"kapi") or o.komsu_gunu > 0) or o.yoldasi(o.B.yoldas).hal != Yoldas.KAPALI
		&"yapi": return o.B.ogretir.all(func(y: StringName) -> bool: return o.yapilar[y].seviye > 0 or o.yapilar[y].kalan > 0.0)
		&"jenerator": return o.jenerator.isik > o.B.isik_ilk or o.lider.canta == 0 and o.yapilar[&"K"].seviye > 0
		&"projektor": return not o.ogrenilen.has(&"PR") or o.yapilar[&"PR"].seviye > 0 or o.yapilar[&"PR"].kalan > 0.0
		&"duvar": return o.yapilar[&"DE"].seviye > 0 or o.yapilar[&"DE"].kalan > 0.0
	return false


## Ödenecek yerin öbür yanında durur: arkasından gelen lider yuvaların tam önünde kalır.
## Kampta sandıkla oturanın arasıdır: parasız gelen de önce sandığı açar.
func _hedef() -> float:
	if _hedef_sira != sira:
		_hedef_sira = sira
		var yer: float = oyun.B.rehber[adim_adi()]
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
	if bindi:
		position.x = oyun.arac.position.x + 20.0 * oyun.yy
		return
	if oyun.arac.kapida() and oyun.yuva_yok and not oyun.gece:  # gitme vakti: ön koltuğa oturur
		if git(oyun.arac.position.x + 20.0 * oyun.yy, 105.0, dt):
			bindi = true
			visible = false
			oyun.arac.one_bindi(self, 4)
			soyle(&"koltuk")
		else:
			oynat(&"walk")
		return
	if oyun.gece or oyun.gun_kalan() < oyun.A.alaca or oyun.akin_var():
		if oyun.gun == 1 and not oyun.gece:
			soyle(&"aksam")
		if git(34.0 if (oyun.gece or oyun.akin_var()) and oyun.yapilar[&"K"].seviye > 0 else ocak(), 105.0, dt):
			bak(1)
			oynat(&"idle" if oyun.gece or absf(position.x) < 60.0 else &"sit")
		else:
			oynat(&"walk")
		return
	if _cagir(l):
		_yol_goster(l, _cagri_x, dt)
		return
	if oyun.gun > 1 or adim_adi() == &"bitti":
		if git(ocak(), 80.0, dt):
			bak(1)
			oynat(&"sit")
		else:
			oynat(&"walk")
		return
	_yol_goster(l, _hedef(), dt)


## Sonraki günlerde para yetiyorsa her biri için günde bir kez, sözsüz oraya yürür: kampta bekleyen, baskına yetmeyen silah, direk, araç, pano.
## Seçim açılınca da, oyuncu kapıyı görene dek, kapıya: ikinci yerin varlığı direğe ödemeden önce bilinsin.
func _cagir(l: Lider) -> bool:
	if oyun.gun == 1 or oyun.baskin.surer():
		_cagri = &""
		return false
	match _cagri:
		&"kamp":
			if oyun.kampta(_cagri_kamp) == 0 or oyun.koylu_sayisi() > _cagri_kisi:
				_cagri = &""
		&"silah":
			if oyun.rol_sayisi(Kisi.SILAH) + oyun.yapilar[&"ST"].raf > _cagri_kisi or not oyun.yapi_acik(oyun.yapilar[&"ST"]):
				_cagri = &""
		&"direk":
			if oyun.yapilar[&"FI"].kalan > 0.0 or not oyun.yapi_acik(oyun.yapilar[&"FI"]):
				_cagri = &""
		&"arac":
			if not oyun.arac.odeme.acik.call():
				_cagri = &""
		&"pano":
			if oyun.tesis.siradaki() == null:
				_cagri = &""
		&"secim":
			if oyun.tesis.secilen != &"" or soylenen.has(&"kapida"):
				_cagri = &""
	if _cagri != &"" or absf(l.position.x) > 400.0:
		return _cagri != &""
	for ad: StringName in [&"secim", &"kamp", &"silah", &"direk", &"arac", &"pano"]:
		if _cagri_gun.get(ad, 0) == oyun.gun:
			continue
		var x := _cagri_yeri(ad, l)
		if x != 0.0:
			_cagri = ad
			_cagri_x = x
			_cagri_gun[ad] = oyun.gun
			_cagri_kisi = oyun.koylu_sayisi() if ad != &"silah" else oyun.rol_sayisi(Kisi.SILAH) + oyun.yapilar[&"ST"].raf
			_bekledi = 0.0
			break
	return _cagri != &""


## Şimdi oraya çağırmaya değer mi: değerse duracağı yer, değmezse 0.
func _cagri_yeri(ad: StringName, l: Lider) -> float:
	var kalan := oyun.gun_kalan()
	var eksik := oyun.baskin.fici_var() and oyun.rol_sayisi(Kisi.SILAH) + oyun.yapilar[&"ST"].raf < oyun.A.baskin_en_az
	match ad:
		&"kamp":
			var en := INF
			if l.canta >= (oyun.B.bedel[&"kisi"] + oyun.B.bedel[&"silah"] if eksik and oyun.rol_sayisi(Kisi.BOS) == 0 else CAGRI_CANTA) and kalan > 90.0 and oyun.koylu_sayisi() < oyun.A.nufus_hedef:
				for x: float in oyun.B.kamp.keys() + [oyun.B.kapi_dibi]:
					if oyun.kampta(x) > 0 and absf(x) < absf(en):
						en = x
						_cagri_kamp = x
			return 0.0 if is_inf(en) else en + 52.0 * signf(en)
		&"silah":
			var s := oyun.yapilar[&"ST"]
			return s.position.x - 26.0 * oyun.yy if eksik and kalan > 60.0 and oyun.yapi_acik(s) and l.canta >= oyun.B.bedel[&"silah"] else 0.0
		&"direk":
			var y: Yapi = oyun.yapilar.get(&"FI")
			if y == null:
				return 0.0
			return y.position.x + 26.0 * oyun.yy if y.kalan <= 0.0 and oyun.yapi_acik(y) and (l.canta >= y.odeme.bedel or oyun.arac.kapida()) else 0.0
		&"arac":
			if not oyun.arac.calisir() and kalan > 100.0 and oyun.arac.odeme.acik.call() and l.canta >= oyun.arac.odeme.bedel:
				return oyun.B.arac_x - 60.0 * oyun.yy
		&"pano":
			var p := oyun.tesis.siradaki() if oyun.tesis != null else null
			if p != null and l.canta >= p.odeme.bedel and kalan > 45.0 + absf(p.position.x) / 50.0:
				return p.position.x + 60.0 * signf(p.position.x)
		&"secim":
			var t := oyun.tesis
			if t != null and t.secim_acik() and t.secilen == &"" and oyun.sonlar.is_empty() and soylenen.has(&"guc") and not soylenen.has(&"kapida") and kalan > 45.0 + absf(oyun.B.son_kapi_x) / 50.0:
				return oyun.B.son_kapi_x - 76.0 * signf(oyun.B.son_kapi_x)
	return 0.0


## Hedefe önden yürür; lider geride kalırsa durup fenerini kaldırır, gelmezse ateşe döner.
func _yol_goster(l: Lider, hedef: float, dt: float) -> void:
	if adim_adi() == &"yoldas":
		soyle(&"yoldas")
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
		if _bekledi > 20.0 and absf(position.x - ocak()) > 200.0:
			git(ocak(), 80.0, dt)
			oynat(&"walk")
		else:
			bak(int(signf(l.position.x - position.x)))
			oynat(&"point")
		return
	_bekledi = 0.0
	if git(hedef, 78.0 if geride > 110.0 else 118.0, dt):
		return
	oynat(&"walk")
