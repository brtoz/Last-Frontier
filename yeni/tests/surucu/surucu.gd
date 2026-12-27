extends Node
## Oyuncu gibi oynayan sürücü: dünyaya bakar ama yalnız dokunarak oynar (yürüme parmağı ve öde parmağı).
## Kullanım: godot --headless --fixed-fps 60 --path yeni res://tests/surucu/surucu.tscn -- tip=iyi tohum=1
##   tip=iyi     haritayı bilir, koşar, sıraya göre harcar
##   tip=acemi   gördüğüne ve parası yettiğine rastgele harcar, bazen boş gezer, geç döner
##   tip=hic     hiçbir şey yapmaz (kaybetme yolu)
##   tip=merkez  eve yürür, hiç ödemez, kapıda durup ateş eder
##   tip=k1      yalnız karargâhı kurar, sonra kapıda durur
##   tip=izci    haritayı bilmez: 1. gün Ece'nin 24 px arkasında durur, yuva çıkınca öder, dibindeki hurdayı alır
##   iz=1        her kararı ve olayı yazar
##   foto=<klasör> her=<sn>   aralıklı ekran görüntüsü (başsız değilken)
## Çıkış kodu: 0 üç gün bitti, 1 karargâh yıkıldı, 2 takıldı.

const YURU := 0
const ODE := 1

var tip := "iyi"
var tohum := 1
var foto := ""
var her := 10.0
var iz := false
var ana: Ana
var zar := RandomNumberGenerator.new()

var _parmak := {}
var _yon := 0
var _kos_adim := 0
var _hedef := {}
var _dur := 0.0
var _basili := 0.0
var _odendi := false
var _doluyor := false
var _sure := 0.0
var _foto_t := 0.0
var _gorulen := {}
var _ilk := {}
var _gelir := 0
var _gider := {}
var _say := {}
var _en_az_can := 99
var _bos := 0.0
var _basladi := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		match p[0]:
			"tip": tip = p[1]
			"tohum": tohum = int(p[1])
			"foto": foto = p[1]
			"her": her = float(p[1])
			"iz": iz = p[1] == "1"
	zar.seed = tohum * 977 + 5
	Kayit.yol = "user://surucu_%s_%d.json" % [tip, tohum]
	Kayit.sil()
	ana = Ana.new()
	ana.tohum = tohum
	add_child(ana)
	await get_tree().create_timer(1.0).timeout
	_dugmeye_bas(&"yeni")
	await get_tree().create_timer(0.3).timeout
	if ana.oyun.vitrin:
		_bitir("TAKILDI: Yeni düğmesi açılmadı", 2)
		return
	ana.oyun.olay.connect(_olay)
	ana.oyun.kapandi.connect(func() -> void: _bitir("KAPANIŞ", 0))
	ana.oyun.kaybedildi.connect(func() -> void: _bitir("KAYBETTİ", 1))
	_basladi = true


# --- Parmaklar ---

func _dokun(parmak: int, yer: Vector2, basili: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = parmak
	e.position = get_window().get_final_transform() * yer
	e.pressed = basili
	Input.parse_input_event(e)
	if basili:
		_parmak[parmak] = yer
	else:
		_parmak.erase(parmak)


func _dugmeye_bas(ne: StringName) -> void:
	var d := ana.arayuz.secenek(ne)
	if d == null:
		return
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = get_window().get_final_transform() * (d.global_position + d.size * 0.5)
	for b: bool in [true, false]:
		m = m.duplicate()
		m.pressed = b
		Input.parse_input_event(m)
		await get_tree().process_frame


## Yürüme parmağı: yön değişince kaldırıp öbür yarıya basar; koşu için aynı yana iki kez dokunur.
func _yuru(yon: int, kos: bool) -> void:
	var g := ana.girdi
	var yari := get_viewport().get_visible_rect().size
	var yer := Vector2(yari.x * (0.5 + 0.3 * yon), yari.y * 0.6)
	if yon == 0:
		if _parmak.has(YURU):
			_dokun(YURU, _parmak[YURU], false)
		_yon = 0
		return
	if _yon != yon:
		if _parmak.has(YURU):
			_dokun(YURU, _parmak[YURU], false)
		_dokun(YURU, yer, true)
		_yon = yon
		_kos_adim = 0
		return
	if kos and not g.kos and ana.oyun.lider.soluk > 2.0:
		_kos_adim += 1
		if _kos_adim == 4:
			_dokun(YURU, yer, false)
		elif _kos_adim == 7:
			_dokun(YURU, yer, true)
		elif _kos_adim == 10:
			_dokun(YURU, yer, false)
		elif _kos_adim == 13:
			_dokun(YURU, yer, true)
			_kos_adim = -20
	elif not _parmak.has(YURU):                         # koşu dokunuşu yarıda kaldıysa parmağı geri koy
		_dokun(YURU, yer, true)
		_kos_adim = 0


func _git(x: float, kos := false) -> bool:
	var d := x - ana.oyun.lider.position.x
	if absf(d) < 7.0:
		_yuru(0, false)
		return true
	_yuru(1 if d > 0 else -1, kos and absf(d) > 60.0)
	return false


# --- Karar ---

func _physics_process(dt: float) -> void:
	if not _basladi or ana.oyun == null:
		return
	var o := ana.oyun
	_sure += dt
	_en_az_can = mini(_en_az_can, o.yapilar[&"K"].can)
	_fotograf(dt)
	if _sure > 1500.0:
		_bitir("TAKILDI", 2)
		return
	if not ana.girdi.acik or tip == "hic":
		_yuru(0, false)
		return
	for x: float in o.A.kamp.keys() + o.A.enkaz.keys() + o.A.sandik.keys():
		if absf(x - o.lider.position.x) < 330.0:
			_gorulen[x] = true
	if tip == "izci" and o.gun == 1 and o.gun_kalan() > o.A.alaca and _basili <= 0.0 and _dur <= 0.0:
		var h := o.lider.odeme_hedefi()
		if h != null and h.acik.call() and o.lider.canta >= h.bedel and absf(o.lider.position.x - o.ece.position.x) < 80.0:
			_yuru(0, false)
			_ode_bas()
		elif _gelirler().any(func(g: float) -> bool: return absf(g - o.lider.position.x) < 90.0):
			_git(_yakin(_gelirler()))
		else:
			_git(o.ece.position.x - 24.0 * signf(o.ece.position.x - o.lider.position.x))
		return
	if tip in ["merkez", "k1"] and _basili <= 0.0:
		var k := o.yapilar[&"K"]
		if _git(0.0) and tip == "k1" and k.seviye == 0 and k.kalan <= 0.0 and o.lider.canta >= 3 and o.lider.odeme_hedefi() != null:
			_ode_bas()
		return
	if not o.lider.ayakta():
		_hedef = {}
		_yuru(0, false)
		return
	if _basili > 0.0:
		_odemeyi_surdur(dt)
		return
	if _dur > 0.0:
		_dur -= dt
		_yuru(0, false)
		return
	var x := o.lider.position.x
	if not o.gece and o.lider.mermi > 0 and o.zombi_yakin(x, 150.0) != null:
		_yuru(0, false)
		return
	if o.gece or o.gun_kalan() < (5.0 if tip == "acemi" else 14.0) + maxf(0.0, absf(x) - 200.0) / o.A.yuru:
		_gece(dt)
		return
	if _hedef.is_empty() or (_hedef.ne == "al" and fmod(_sure, 1.5) < dt):
		_hedef = _sec()
		if _hedef.is_empty():
			_bos += dt
			_git(0.0)
			return
		if iz:
			print("%6.1f x=%d çanta=%d -> %s" % [_sure, o.lider.position.x, o.lider.canta, _hedef])
		if tip == "acemi":
			_dur = zar.randf_range(0.6, 3.0)
	if _git(_hedef.x, tip == "iyi"):
		if _hedef.ne == "ode":
			_ode_bas()
		_hedef = {}


func _ode_bas() -> void:
	_basili = 0.001
	_odendi = false
	_dokun(ODE, ana.girdi.ode_yeri, true)


func _odemeyi_surdur(dt: float) -> void:
	_basili += dt
	if _odendi or _basili > 3.5:
		_dokun(ODE, ana.girdi.ode_yeri, false)
		if not _odendi:
			_say["olmayan_odeme"] = _say.get("olmayan_odeme", 0) + 1
		_basili = 0.0
		_dur = 0.25


func _gece(_dt: float) -> void:
	var o := ana.oyun
	_hedef = {}
	var yakin: Zombi = null
	for z in o.zombiler:
		if not z.kaciyor and z.tur != &"bekci" and absf(z.position.x) < 700.0 and (yakin == null or absf(z.position.x) < absf(yakin.position.x)):
			yakin = z
	if yakin == null and o.gece:
		var s := _secenekler().filter(func(q: Dictionary) -> bool: return q.bedel <= o.lider.canta and absf(q.x) < 300.0)
		if not s.is_empty() and tip == "iyi":
			if _git(s[0].x):
				_ode_bas()
			return
	if o.lider.mermi < 1:
		_doluyor = true
	elif o.lider.mermi >= 17:
		_doluyor = false
	var hedef := 0.0
	if yakin != null and not _doluyor:
		var yan := 1 if yakin.position.x > 0 else -1
		var d := o.dis_duvar(yan)
		hedef = d.position.x - yan * 30.0 if d != null else yan * 40.0
		if tip == "acemi" and zar.randf() < 0.004:
			_dur = 2.0
	_git(hedef, true)


## Şu an ödenebilir şeyler (ekranda yuvası belirecek olanlar).
func _secenekler() -> Array:
	var o := ana.oyun
	var l := []
	for q in o.odemeler():
		if q.bedel > 0 and q.acik.call():
			l.append({ne = "ode", ad = q.ad, x = q.global_position.x, bedel = q.bedel})
	return l


func _gelirler() -> Array:
	var o := ana.oyun
	var l := []
	for h in o.hurdalar:
		if not h.ucuyor() and h.bekle <= 0.0:
			l.append(h.position.x)
	for k in o.kisiler:
		if k.cep > 0 and not k.icerde:
			l.append(k.position.x)
	for s in o.sandiklar:
		if s.hurda > 0:
			l.append(s.position.x)
	return l


func _yakin(l: Array) -> float:
	var x := ana.oyun.lider.position.x
	var iyi: float = l[0]
	for g: float in l:
		if absf(g - x) < absf(iyi - x):
			iyi = g
	return iyi


func _guvenli(x: float) -> bool:
	return absf(x) < 500.0 or (absf(x - ana.oyun.lider.position.x) + absf(x) - 250.0) / 100.0 < ana.oyun.gun_kalan() - 4.0


func _sec() -> Dictionary:
	var o := ana.oyun
	var s := _secenekler().filter(func(q: Dictionary) -> bool: return _guvenli(q.x))
	var g := _gelirler().filter(_guvenli)
	if tip == "acemi":
		return _sec_acemi(s, g)
	var cekic := o.rol_sayisi(Kisi.CEKIC) + o.yapilar[&"CT"].raf
	var silah := o.rol_sayisi(Kisi.SILAH) + o.yapilar[&"ST"].raf
	var sira: Array = ["K1", "CT"]
	if o.koylu_sayisi() < 3 and o.sandiklar[0].hurda > 0:
		sira.append("kisi")
	if cekic < 1:
		sira.append("cekic")
	sira.append_array(["enkaz", "DE", "kisi", "ST"] if o.gun == 1 else ["ST", "DE", "enkaz", "kisi"])
	if silah < 1:
		sira.append("silah")
	if o.gun == 1 and cekic < 2 and o.koylu_sayisi() >= 4:
		sira.append("cekic")
	sira.append_array(["K2", "DW"])
	if silah < 3:
		sira.append("silah")
	if cekic < 2:
		sira.append("cekic")
	sira.append_array(["KE", "silah", "AE1", "AE2", "XE", "DE2", "KW", "AW1", "AW2", "XW", "DW2"])
	for ad: String in sira:
		var a := s.filter(func(q: Dictionary) -> bool: return String(q.ad) == ad)
		if a.is_empty():
			continue
		a.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return absf(p.x - o.lider.position.x) < absf(q.x - o.lider.position.x))
		if o.lider.canta >= a[0].bedel:
			return a[0]
		if not g.is_empty():
			return {ne = "al", x = _yakin(g)}
		if ad not in ["K2", "XE", "KE"]:
			break
	return {ne = "al", x = _yakin(g)} if not g.is_empty() else {}


func _sec_acemi(s: Array, g: Array) -> Dictionary:
	var o := ana.oyun
	var x := o.lider.position.x
	s = s.filter(func(q: Dictionary) -> bool: return q.bedel <= o.lider.canta and (absf(q.x) < 500.0 or _gorulen.has(q.x) or absf(q.x - x) < 330.0))
	g = g.filter(func(q: float) -> bool: return absf(q - x) < 420.0 or absf(q) < 350.0)
	var z := zar.randf()
	if not g.is_empty() and z < 0.5:
		return {ne = "al", x = _yakin(g)}
	if not s.is_empty() and z < 0.88:
		return s[zar.randi() % s.size()]
	if o.gun_kalan() > 40.0:
		return {ne = "gez", x = [1100.0, -1550.0, -800.0, 1900.0, -2300.0, 600.0, -600.0][zar.randi() % 7]}
	return {}


# --- Rapor ---

func _olay(ad: StringName, ne: StringName) -> void:
	if iz and ad != &"hurda":
		print("%6.1f x=%d çanta=%d    %s %s" % [_sure, ana.oyun.lider.position.x, ana.oyun.lider.canta, ad, ne])
	match ad:
		&"hurda": _gelir += 1
		&"odendi":
			_odendi = true
			_gider[ne] = _gider.get(ne, 0) + ana.oyun.A.bedel[ne]
			_ilk_kez("ilk ödeme")
			if ne == &"kisi":
				_ilk_kez("ilk kişi")
		&"bitti":
			if ne in [&"DE", &"DW"]:
				_ilk_kez("ilk duvar")
		&"alet": _ilk_kez("ilk " + ne)
		&"gece", &"sabah": _rapor("GECE" if ad == &"gece" else "SABAH")
		_: _say[ad] = _say.get(ad, 0) + 1


func _ilk_kez(ad: String) -> void:
	if not _ilk.has(ad):
		_ilk[ad] = roundi(_sure)


func _rapor(an: String) -> void:
	var o := ana.oyun
	var y := []
	for ad in o.yapilar:
		if o.yapilar[ad].seviye > 0:
			y.append("%s%s" % [ad, o.yapilar[ad].seviye if ad == &"K" else ("(%d)" % o.yapilar[ad].can if o.yapilar[ad].duvar_mi() else "")])
	var gider := 0
	for v: int in _gider.values():
		gider += v
	print("%s %d | %4d sn | çanta %2d, cepte %d | toplanan %d, harcanan %d %s | kişi %d: çekiçli %d, silahlı %d, aletsiz %d, kampta %d | %s | karargâh en az %d | boş %d sn | %s" % [
		an, o.gun, roundi(_sure), o.lider.canta, o.kisiler.reduce(func(t: int, k: Kisi) -> int: return t + k.cep, 0), _gelir, gider, _gider,
		o.koylu_sayisi(), o.rol_sayisi(Kisi.CEKIC), o.rol_sayisi(Kisi.SILAH), o.rol_sayisi(Kisi.BOS), o.rol_sayisi(Kisi.BASIBOS), " ".join(y), _en_az_can, roundi(_bos), _say])
	_gelir = 0
	_gider = {}
	_say = {}
	_en_az_can = 99
	_bos = 0.0


func _bitir(son: String, kod: int) -> void:
	set_physics_process(false)
	_rapor("SON")
	print("SONUÇ %s tohum=%d: %s, %d sn, ilkler %s, sözler %s" % [tip, tohum, son, roundi(_sure), _ilk, ana.oyun.ece.soylenen])
	Kayit.sil()
	get_tree().quit(kod)


func _fotograf(dt: float) -> void:
	_foto_t -= dt
	if foto == "" or _foto_t > 0.0:
		return
	_foto_t = her
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [foto, tip, roundi(_sure)])
