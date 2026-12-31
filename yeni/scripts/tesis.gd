class_name Tesis
extends Node2D
## Yer altı tesisi: tavan lambaları, sona giden panolar, iki son yer (yayın direği ve kapı) ve oralarda olanlar.
## Panoların üçü takılınca ertesi sabah iki yer birden açılır; birine ödenen ötekini kapatır.

const TAVAN := -294.0
const LAMBA_ARA := 300.0
## Lambalar akşam bu süre içinde uçlardan eve doğru söner.
const SONME := 30.0
## Denek 0'ın geleceği akşam onun yanındaki uzak lambalar bu kadar önce söner.
const ERKEN := 48.0
## Kapıya yürüyüşün hızı ve sırada bekleyenlerin arası.
const SIRA := 26.0
const KAPI_HIZ := 95.0

var oyun: Oyun
var panolar: Array[Pano] = []
## Üçüncü panonun takıldığı gün.
var takilan_gun := 0
var secilen := &""
var yayin: Odeme
var kapi: Odeme
## [lamba, ışık konisi, yanıyor mu]
var _lambalar: Array[Array] = []
var _direk: Sprite2D
var _kapi: Sprite2D
var _isiklar := Node2D.new()
var _direk_isik: Sprite2D
var _kapi_isik: Sprite2D
var _nabiz := -1.0
var _soz := 0.0
## Kapıdan girenler sırayla; lider en sondadır.
var _girenler: Array[Figur] = []
var _kapi_t := -1.0
var _kapandi := -1.0
var _denek: AnimatedSprite2D
## Yayın bitti: geçen süre, diz çöken Denek 0 ve yanına giden Leyla.
var _sabah := -1.0
var _coken: Zombi
var _leyla: Yoldas
var _sise := 0.0


func kur(o: Oyun) -> void:
	oyun = o
	var x := (ceilf(o.B.harita.x / LAMBA_ARA) - 0.5) * LAMBA_ARA
	while x < o.B.harita.y + LAMBA_ARA:
		var l := Resim.dur("dunya/yer_lamba", 2)
		l.position = Vector2(x, TAVAN + 34.0)
		l.z_index = -49
		add_child(l)
		var k := Sprite2D.new()
		k.texture = preload("res://assets/efekt/yer_koni.png")
		k.centered = false
		k.position = Vector2(x - k.texture.get_width() * 0.5, TAVAN + 32.0)
		k.z_index = -48
		o.manzara.parlat(k)
		add_child(k)
		_lambalar.append([l, k, false])
		x += LAMBA_ARA
	for i in o.B.pano.size():
		var p := Pano.new()
		p.kur(o, i)
		panolar.append(p)
		o.add_child(p)
	o._sus("dunya/yer_kulube", o.B.kulube_x, -7)
	_direk = o._sus("yapi/yayin", o.B.yayin_x, -9)
	_kapi = Resim.dur("dunya/yer_kapi", 2)
	_kapi.position = Vector2(o.B.son_kapi_x, 2)
	_kapi.z_index = -7
	add_child(_kapi)
	_direk_isik = o.manzara.lamba(self, Vector2(o.B.yayin_x, -60), 104, Color("f5c98a"), 0.0)
	_kapi_isik = o.manzara.lamba(self, Vector2(o.B.son_kapi_x, -50), 104, Color("f5d28a"), 0.0)
	for l: Sprite2D in [_direk_isik, _kapi_isik]:
		o.manzara.hep_yak(l)
	_isiklar.z_index = -3
	_isiklar.draw.connect(_ciz)
	o.manzara.isiksiz(_isiklar)
	add_child(_isiklar)
	yayin = _yer(&"YD", o.B.yayin_x, func() -> bool: return _acik() and kapi.dolu + kapi.yolda == 0, _yayin_odendi)
	kapi = _yer(&"KA", o.B.son_kapi_x, func() -> bool: return _acik() and yayin.dolu + yayin.yolda == 0, _kapi_odendi)


func _yer(ad: StringName, x: float, ne_zaman: Callable, sonra: Callable) -> Odeme:
	var o := Odeme.yap(ad, oyun.B.bedel[ad], -70, ne_zaman, sonra)
	o.position.x = x
	o.ara = oyun.A.secim_ara
	add_child(o)
	return o


# --- Panolar ---

func takilan() -> int:
	return panolar.filter(func(p: Pano) -> bool: return p.takili).size()


func takildi() -> void:
	if takilan() == panolar.size():
		takilan_gun = oyun.gun


## Şimdi ödenebilecek pano; yoksa null.
func siradaki() -> Pano:
	for p in panolar:
		if p._acik():
			return p
	return null


## Parası ödenmiş, takılmayı bekleyen pano.
func isi() -> Pano:
	for p in panolar:
		if p.kalan > 0.0:
			return p
	return null


func secim_acik() -> bool:
	return takilan_gun > 0 and oyun.gun > takilan_gun


func sabah() -> void:
	for p in panolar:
		p.tazele()
	if secim_acik() and oyun.gun == takilan_gun + 1:
		oyun.ses.cal(&"lamba", oyun.lider.position.x)
		oyun.olay.emit(&"secim_acik", &"")


# --- Lambalar ---

func _lamba_yanar(x: float) -> bool:
	if oyun.gece or oyun.vitrin or secilen == &"kapi" and _kapandi >= 0.0:
		return false
	if secilen == &"yayin":                                 # jeneratör artık yalnız direği kaldırıyor
		return false
	var uzak := absf(x) / oyun.B.harita.y
	var esik := 3.0 + (SONME - 3.0) * uzak
	if absf(x) > 1500.0 and oyun.denek_gecesi() and signf(x) == oyun.agir_yan():
		esik = ERKEN
	return oyun.gun_kalan() > esik and (oyun.varis or oyun.t > 2.5 * uzak)


func _lambalari_isle() -> void:
	for l in _lambalar:
		var x: float = l[0].position.x
		var y := _lamba_yanar(x)
		if y != l[2]:
			l[2] = y
			if absf(x - oyun.lider.position.x) < 700.0 and not oyun.vitrin:
				oyun.ses.cal(&"lamba", x, 1.1 if y else 0.8)
		l[0].frame = int(y)
		l[1].visible = y


# --- Seçim ---

func _acik() -> bool:
	return secim_acik() and secilen == &"" and not oyun.gece


func _yayin_odendi() -> void:
	oyun.secimi_kaydet(yayin.bedel)
	secilen = &"yayin"
	oyun.olay.emit(&"odendi", &"YD")
	oyun.t = maxf(oyun.t, oyun.gunduz() - oyun.B.secim_aksam)
	oyun.ses.cal(&"patlama", oyun.B.yayin_x, 1.7)
	oyun.ece.soyle(&"yayinda")
	oyun.kaydet.emit()


## Yayının sesi salonu doldurur: karanlıktakiler bir an durur.
func nabiz() -> void:
	_nabiz = 0.0
	oyun.donuk = oyun.B.nabiz_suresi
	oyun.sarsinti = 0.25
	oyun.ses.cal(&"ugultu", oyun.lider.position.x, 1.5)
	oyun.olay.emit(&"nabiz", &"")


func yayin_bitti() -> void:
	_sabah = 0.0
	oyun.donuk = 0.0
	var x := oyun.lider.position.x
	for z in oyun.zombiler:
		if _coken == null and z.tur == &"denek" and not z.kaciyor and absf(z.position.x - x) < 300.0:
			_coken = z
		else:
			z.kac()
	if _coken == null:                                      # uzaktaysa ya da çekilmişse sesin geldiği yere yürür
		_coken = oyun.zombi_yap(x + oyun.agir_yan() * 430.0, &"denek")
		_coken.can = 1
		_coken.cagir(x + oyun.agir_yan() * 170.0)
	else:
		_coken.diz_cok()
	_leyla = oyun.yoldasi(&"leyla")
	if _leyla != null:
		_leyla.set_physics_process(false)
		_leyla.visible = true
		_leyla.position.x = clampf(_leyla.position.x, x - 200.0, x + 200.0)
	oyun.ses.muzik("")
	oyun.ses.cal(&"dawn", oyun.lider.position.x)


## Kameranın baktığı yer: lider ile diz çökenin arası.
func bakis() -> float:
	return (oyun.lider.position.x + _coken.position.x) * 0.5 if _coken != null else oyun.lider.position.x


## Leyla şişeyle yanına gider; yara kapanır.
func _yayin_isle(dt: float) -> void:
	_sabah += dt
	if _leyla != null and _coken.diz and _sise == 0.0:
		var yer := _coken.position.x - 24.0 * signf(_coken.position.x - _leyla.position.x)
		_leyla.oynat(&"walk")
		if _leyla.git(yer, 80.0, dt):
			_leyla.bak(int(signf(_coken.position.x - yer)))
			_leyla.oynat(&"work")
			_sise = _sabah
			oyun.ses.cal(&"iyilesti", yer)
			_coken.iyiles()
	if _sabah > 15.0 or _sise > 0.0 and _sabah > _sise + 5.0:
		oyun.bolgeyi_bitir(&"yayin")


func _kapi_odendi() -> void:
	oyun.secimi_kaydet(kapi.bedel, true)
	secilen = &"kapi"
	oyun.olay.emit(&"odendi", &"KA")
	oyun.kaydet.emit()
	oyun.kapanista = true
	oyun.lider.hedef_birak()
	if oyun.girdi != null:
		oyun.girdi.acik = false
	for z in oyun.zombiler:
		z.kac()
	var x := oyun.B.son_kapi_x
	var y := signf(x)
	var selim := oyun.yoldasi(&"selim")
	if selim != null:                                       # kart onda: önden yürür
		_girenler.append(selim)
	for f in oyun.yoldaslar:
		if f != selim:
			_girenler.append(f)
	_girenler.append(oyun.ece)
	for k in oyun.kisiler:
		if k.rol != Kisi.BASIBOS:
			k._ayaga()
			_girenler.append(k)
	for i in _girenler.size():
		var f := _girenler[i]
		f.position.x = x - y * (300.0 + SIRA * i)
		f.visible = true
		f.kayma = 0.0
		f.cizim.position.x = 0.0
	_girenler.append(oyun.lider)
	for f in _girenler:
		f.set_physics_process(false)
		f.bak(int(y))
	oyun.lider.position.x = x - y * 46.0
	oyun.lider.oynat(&"idle")
	_kapi_t = 0.0
	oyun.ses.muzik("music_story", -10.0)


## Kart okunur, kapı açılır, herkes bir bir girer, lider son girer; kapı kapanır, Denek 0 önünde durur.
func _kapi_isle(dt: float) -> void:
	_kapi_t += dt
	var x := oyun.B.son_kapi_x
	var y := int(signf(x))
	if _kapandi >= 0.0:
		_kapandi += dt
		if _kapandi > 1.6 and _denek == null:
			_denek = AnimatedSprite2D.new()
			_denek.sprite_frames = Resim.karakter("denek", Resim.DENEK)
			_denek.offset.y = -48
			_denek.position = Vector2(x - y * 380.0, 0)
			_denek.flip_h = y < 0
			add_child(_denek)
			_denek.play(&"walk")
			oyun.ses.cal(&"agir_adim", _denek.position.x)
		elif _denek != null and _denek.animation == &"walk":
			var once := _denek.position.x
			_denek.position.x = move_toward(once, x - y * 40.0, 62.0 * dt)
			if int(once / 24.0) != int(_denek.position.x / 24.0):
				oyun.ses.cal(&"agir_adim", _denek.position.x, 0.95)
			if _denek.position.x == x - y * 40.0:           # sırtını kapıya verir: yine onu bekliyor
				_denek.flip_h = y > 0
				_denek.play(&"idle")
				_kapandi = 20.0
		elif _kapandi > 23.0:
			oyun.bolgeyi_bitir(&"kapi")
		return
	var acildi := _kapi.frame == 1
	var kalan := false
	for i in _girenler.size():
		var f := _girenler[i]
		if not f.visible:
			continue
		if f == oyun.lider:
			if kalan or not acildi:
				continue
		var son := x - y * (44.0 + SIRA * i) if not acildi and i < _girenler.size() - 1 else x
		if f.git(son, KAPI_HIZ, dt):
			f.oynat(&"point" if i == 0 and not acildi and f is Yoldas else &"idle")
			if acildi:
				f.visible = false
				oyun.ses.cal(&"step", x, 0.9)
		else:
			f.oynat(&"walk")
			if acildi:                                      # eşikte ışığa karışır
				f.modulate.a = clampf(absf(f.position.x - x) / 24.0, 0.0, 1.0)
		if f != oyun.lider:
			kalan = kalan or f.visible
	if not acildi and _kapi_t > 5.0:
		_kapi.frame = 1
		oyun.manzara.isiksiz(_kapi)
		oyun.manzara.lamba_gucu(_kapi_isik, 1.3)
		oyun.ses.cal(&"gecit", x)
		oyun.olay.emit(&"kapi_acildi", &"")
	if acildi and not oyun.lider.visible:
		_kapi.frame = 0
		_kapi.material = null
		oyun.manzara.lamba_gucu(_kapi_isik, 0.35)
		oyun.ses.cal(&"demir_kapi", x, 0.8)
		oyun.ses.ortam("")
		_kapandi = 0.0


# --- Her an ---

func _physics_process(dt: float) -> void:
	if oyun.vitrin or oyun.bitti:
		return
	if _kapi_t >= 0.0:
		_kapi_isle(dt)
		return
	if _sabah >= 0.0:
		_yayin_isle(dt)
		return
	_soz -= dt
	if _soz <= 0.0 and not oyun.varis:
		_soz = 0.4
		_soyle()


## Eşyanın önünde bir kez, tek cümle. Kaçırılırsa oyun yine ilerler.
func _soyle() -> void:
	var e := oyun.ece
	var x := oyun.lider.position.x
	if oyun.gece or secilen != &"" or oyun.gecen < e.son_soz + 4.0:
		return
	if panolar[0].takili and absf(x - panolar[0].position.x) < 170.0:
		e.soyle(&"makara", oyun.lider)
	if panolar[1].takili and absf(x - panolar[1].position.x) < 190.0:
		e.soyle(&"hucre", oyun.yoldasi(&"leyla"))
	if oyun.denek_gelis > 0 and absf(x - oyun.B.kulube_x) < 170.0:
		e.soyle(&"kulube", oyun.yoldasi(&"selim"))
	if not secim_acik():
		return
	if absf(x - panolar[-1].position.x) < 190.0 and not e.soylenen.has(&"dolap"):
		e.soyle(&"dolap", oyun.yoldasi(&"leyla"))
	elif e.soylenen.has(&"dolap") and not e.soylenen.has(&"guc"):
		e.soyle(&"guc", oyun.yoldasi(&"kemal"))
	elif absf(x - oyun.B.yayin_x) < 60.0:
		e.soyle(&"yayin")
	elif absf(x - oyun.B.son_kapi_x) < 200.0:
		e.soyle(&"kapida", oyun.yoldasi(&"selim"))


func _process(dt: float) -> void:
	_lambalari_isle()
	if _nabiz >= 0.0:
		_nabiz += dt
		if _nabiz > 1.6:
			_nabiz = -1.0
	var acik := secim_acik() and secilen == &""
	var titre := 0.75 + 0.25 * sin(oyun.gecen * 2.4)
	var d := 0.0
	var k := 0.0
	if acik:
		d = 0.0 if kapi.dolu + kapi.yolda > 0 else 0.5 * titre + 0.5 * _dolan(yayin)
		k = 0.0 if yayin.dolu + yayin.yolda > 0 else 0.5 * titre + 0.5 * _dolan(kapi)
	if secilen == &"yayin":
		d = 1.0
	oyun.manzara.lamba_gucu(_direk_isik, d)
	if _kapi_t < 0.0:
		oyun.manzara.lamba_gucu(_kapi_isik, k)
	_isiklar.queue_redraw()


func _dolan(o: Odeme) -> float:
	return float(o.dolu + o.yolda) / o.bedel


func _ciz() -> void:
	var n := takilan()
	var acik := secim_acik() and secilen == &""
	var d_acik := acik and kapi.dolu + kapi.yolda == 0 or secilen == &"yayin"
	var k_acik := acik and yayin.dolu + yayin.yolda == 0 or secilen == &"kapi"
	var x := oyun.B.yayin_x
	for v: Array in [[Vector2(x, -21), d_acik], [Vector2(oyun.B.son_kapi_x, -101), k_acik]]:
		for i in panolar.size():                            # her pano iki yerde birer ışık yakar
			var yer: Vector2 = v[0] + Vector2(11.0 * (i - (panolar.size() - 1) * 0.5), 0)
			var renk := Color("2a2e2c")
			if i < n:
				renk = Color("ffd98a") if v[1] or not secim_acik() else Color("6b5836")
			_isiklar.draw_rect(Rect2(yer - Vector2(3, 3), Vector2(6, 6)), Color("151817"))
			_isiklar.draw_rect(Rect2(yer - Vector2(2, 2), Vector2(4, 4)), renk)
	var yanan := 5 if secilen == &"yayin" else floori(_dolan(yayin) * 4.99)
	for i in 5:                                             # direk aşağıdan yukarı yanar
		var y := -58.0 - 56.0 * i
		if i < yanan:
			_isiklar.draw_rect(Rect2(x - 12, y + 3, 24, 2), Color("ffe9a0") if fmod(oyun.gecen + 0.12 * i, 0.9) > 0.25 else Color("f5c542"))
	if oyun.sonlar.has(&"yayin"):                           # görülen sonun yerinde küçük bir ışık kalır
		_isiklar.draw_rect(Rect2(x - 1, -41, 3, 3), Color("ffe9a0"))
	if oyun.sonlar.has(&"kapi"):
		_isiklar.draw_rect(Rect2(oyun.B.son_kapi_x + 74, -52, 3, 3), Color("ffe9a0"))
	if _nabiz >= 0.0:
		var guc := 1.0 - _nabiz / 1.6
		for v: Array in [[26.0, 0.10], [12.0, 0.14], [2.0, 0.35]]:   # sesin halkası direğin tepesinden yayılır
			_isiklar.draw_arc(Vector2(x, -170), 20.0 + 520.0 * _nabiz, 0.0, TAU, 64, Color(1.0, 0.91, 0.63, v[1] * guc), v[0])


# --- Kayıt ---

func kayit() -> Dictionary:
	return {pano = panolar.map(func(p: Pano) -> Array: return [p.takili, p.kalan]), gun = takilan_gun, secilen = String(secilen)}


func kayittan(d: Dictionary) -> void:
	var l: Array = d.get("pano", [])
	for i in mini(l.size(), panolar.size()):
		panolar[i].takili = l[i][0]
		panolar[i].kalan = l[i][1]
	takilan_gun = int(d.get("gun", 0))
	secilen = StringName(d.get("secilen", ""))
	if secilen == &"kapi":
		secilen = &""
	for p in panolar:
		p.tazele()
