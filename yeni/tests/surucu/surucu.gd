extends Node
## Oyuncu gibi oynayan sürücü: dünyaya bakar ama yalnız dokunarak oynar (yürüme parmağı ve öde parmağı).
## Kullanım: godot --headless --fixed-fps 60 --path yeni res://tests/surucu/surucu.tscn -- tip=iyi tohum=1
##   tip=iyi     haritayı bilir, koşar, sıraya göre harcar
##   tip=acemi   gördüğüne ve parası yettiğine rastgele harcar, bazen boş gezer, geç döner; 2. günden sonra Ece'nin çağrılarının yarısına uyar
##   tip=hic     hiçbir şey yapmaz (kaybetme yolu)
##   tip=merkez  eve yürür, hiç ödemez, kapıda durup ateş eder
##   tip=k1      yalnız karargâhı kurar, sonra kapıda durur
##   tip=izci    haritayı bilmez: 1. gün Ece'nin 24 px arkasında durur, yuva çıkınca öder, dibindeki hurdayı alır
##   bolge=2     önceki bölgelerden gelmiş gibi bu bölgeden başlar; giris=silah,cekic gelenler, canta=10
##   son=1       bu bölgenin sonunda durur (yazılmazsa yapılmış son bölgeye kadar oynar)
##   gun=14      bölgenin bu gününün sabahında durur
##   isik=0      projektörü hiç kurmaz (etkisini eşli ölçmek için)
##   kapak=0     boru kapağını hiç takmaz; komsu=0 komşuyu hiç tutmaz, komsu=1 her gün tutar (yazılmazsa tipine göre)
##   lamba=0     jeneratöre hiç ödemez; kapanis=yayin|kapi oyunun sonunu seçer (yazılmazsa tipine göre); oteki=1 bitince "Devam" der, öteki sonu da oynar
##   yeniden=5   dönüş anı olan kayıptan (1. bölgede 4. günden sonra, 5. bölgede son gecede) "Yeniden" deyip en çok bu kadar kez sürer; gördüğü yerleri unutmaz
##   sinirsiz=1  test paketindeki gibi çanta hep doludur
##   iz=1        her kararı ve olayı yazar
##   foto=<klasör> her=<sn>   aralıklı ekran görüntüsü (başsız değilken)
## Bölgeleri sonuna kadar oynar: yerleşim, baskın, araç, yolcular, kontak.
## Çıkış kodu: 0 yola çıktı ve kapanış göründü, 1 karargâh yıkıldı, 2 takıldı, 3 `gun` (14) gün içinde bitiremedi.

const YURU := 0
const ODE := 1

var tip := "iyi"
var tohum := 1
var foto := ""
var her := 10.0
var iz := false
var son_gun := 14
var bolge := 1
var son_bolge := 99
var giris: PackedStringArray = []
var canta := 0
var isik := true
var kapak := true
var komsu := 2
var lamba := true
var kapanis := &""
var oteki := false
## Kalan ve kullanılan yeniden denemeler.
var yeniden := 0
var _deneme := 0
## Jeneratörde yakılacak lamba sayısı.
var _lamba_hedef := 0
var _parmak_siniri := 3.5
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
## Bu bölgenin başladığı an.
var _bas := 0.0
## Son yeniden denemenin başladığı an.
var _deneme_bas := 0.0
var _foto_t := 0.0
var _gorulen := {}
var _ilk := {}
var _gelir := 0
var _gider := {}
var _say := {}
var _en_az_can := 99
var _bos := 0.0
var _basladi := false
var _baskin := 0
var _uydu := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		match p[0]:
			"tip": tip = p[1]
			"sinirsiz": Lider.sinirsiz = p[1] == "1"
			"tohum": tohum = int(p[1])
			"foto": foto = p[1]
			"her": her = float(p[1])
			"gun": son_gun = int(p[1])
			"bolge": bolge = int(p[1])
			"son": son_bolge = int(p[1])
			"giris": giris = p[1].split(",", false)
			"canta": canta = int(p[1])
			"isik": isik = p[1] != "0"
			"kapak": kapak = p[1] != "0"
			"komsu": komsu = int(p[1])
			"lamba": lamba = p[1] != "0"
			"kapanis": kapanis = StringName(p[1])
			"yeniden": yeniden = int(p[1])
			"oteki": oteki = p[1] == "1"
			"iz": iz = p[1] == "1"
	zar.seed = tohum * 977 + 5
	if kapanis == &"":
		kapanis = &"kapi" if tip == "izci" or tip == "acemi" and tohum % 2 == 0 else &"yayin"
	Kayit.yol = "user://surucu_%s_%d_%d_%s%d%s.json" % [tip, tohum, bolge, "".join(giris), canta, kapanis]
	Kayit.sil()
	if bolge > 1:
		var g := {yolcular = Array(giris), canta = canta, gun = 6, gecen = 1400.0, gelenler = [], ogrenilen = []}
		for i in range(1, bolge):                           # önceki bölgelerde bulunanlar ve öğrenilenler
			var b: Bolge = load(Bolge.YOL % i)
			if b.yoldas != &"":
				g.gelenler.append(String(b.yoldas))
			g.ogrenilen.append_array(b.ogretir.map(func(a: StringName) -> String: return a))
		Kayit.yaz({surum = Kayit.SURUM, bolge = bolge, giris = g})
	ana = Ana.new()
	ana.tohum = tohum
	add_child(ana)
	await get_tree().create_timer(1.0).timeout
	_dugmeye_bas(&"yeni" if bolge == 1 else &"devam")
	await get_tree().create_timer(0.3).timeout
	if ana.oyun.vitrin:
		_bitir("TAKILDI: düğme açılmadı", 2)
		return
	_baglan()


func _baglan() -> void:
	ana.oyun.olay.connect(_olay)
	ana.oyun.kapandi.connect(_gitti)
	ana.oyun.kaybedildi.connect(_kaybetti)
	_basladi = true


## Kaybeden varıştan başlayacaksa koşu biter; dönüş anı varsa düğmeden sürer. Dünyanın zarı her denemede başkadır.
func _kaybetti() -> void:
	var d := ana.oyun.kayip_durumu()
	if yeniden <= 0 or d.has("giris"):
		_bitir("KAYBETTİ", 1)
		return
	yeniden -= 1
	_deneme += 1
	_basladi = false
	_yuru(0, false)
	if _basili > 0.0:
		_dokun(ODE, ana.girdi.ode_yeri, false)
	var kim := {}
	for k: Array in d.kisiler:
		kim[k[1]] = kim.get(k[1], 0) + 1
	print("KAYIP %s tohum=%d bölge %d: %d. kayıp, gün %d, son gece %s; dönüş gün %d, çanta %d, karargâh %s, kişiler %s" % [tip, tohum, ana.oyun.B.no, _deneme, ana.oyun.gun, ana.oyun.son_gece, d.gun, d.lider.canta, d.yapilar["K"], kim])
	var eski := ana.oyun
	var donulen := int(d.gun)
	ana.tohum = tohum + 1000 * _deneme
	while ana.arayuz.secenek(&"devam") == null:
		await get_tree().process_frame
	_dugmeye_bas(&"devam")
	await get_tree().create_timer(1.2).timeout
	if ana.oyun == eski or ana.oyun.gun != donulen or ana.oyun.gece or ana.oyun.varis:
		_bitir("TAKILDI: dönüş anına dönülmedi", 2)
		return
	_deneme_bas = _sure
	_hedef = {}
	_uydu = {}
	_basili = 0.0
	_dur = 0.0
	_baglan()


## Araç yolun ucuna vardı: giriş kaydı yerinde mi; ardından sonraki bölge ya da kapanış sahnesi açıldı mı.
func _gitti(ne: StringName) -> void:
	_basladi = false
	_yuru(0, false)
	_rapor("SON")
	if ne != &"yol":
		_oyun_bitti(ne)
		return
	var g := ana.oyun.giris
	var no := ana.oyun.B.no
	var gun := ana.oyun.gun
	var soz := ana.oyun.ece.soylenen
	await get_tree().create_timer(2.0).timeout
	var d := Kayit.oku()
	var tamam: bool = d.get("bolge") == no + 1.0 and (d.giris.yolcular as Array).size() == (g.yolcular as Array).size()
	var surer := Bolge.var_mi(no + 1)
	if surer:
		tamam = tamam and ana.oyun.B.no == no + 1 and ana.oyun.geldi.get("canta") == float(g.canta)
	else:
		tamam = tamam and ana.oyun.mola.get("canta") == float(g.canta) and ana.arayuz.secenek(&"yeni") != null
	print("SONUÇ %s tohum=%d bölge %d: %s, gün %d, %d sn, yolcular %s, çanta %d, gelenler %s, öğrenilen %s, baskın %d, ilkler %s, sözler %s" % [tip, tohum, no, "GİTTİ" if tamam else "KAPANIŞ EKSİK",
		gun, roundi(_sure - _bas), g.yolcular, g.canta, g.gelenler, g.ogrenilen, _baskin, _ilk, soz])
	if not tamam or not surer or no >= son_bolge:
		_kapat(0 if tamam else 2)
		return
	_yeniden()


## Oyun bitti: kapanış ve emeği geçenler göründü mü, kayıt seçimden hemen önceye döndü mü; istenirse "Devam" ile öteki son.
func _oyun_bitti(ne: StringName) -> void:
	var o := ana.oyun
	var kim := [o.koylu_sayisi(), o.yoldaslar.size()]
	var gun := o.gun
	var soz := o.ece.soylenen
	var gelis := o.denek_gelis
	var bedel := o.B.bedel[&"KA"]
	var eski := o.get_instance_id()
	var son := 0.0
	while ana.oyun.get_instance_id() == eski or ana.arayuz.secenek(&"devam") == null:
		await get_tree().process_frame
		son += 1.0
		if son > 60.0 * 40.0:
			break
	var d := Kayit.oku()
	var tamam: bool = ana.oyun.mola.get("son") == String(ne) and ana.arayuz.secenek(&"devam") != null and d.get("bolge") == 5.0 \
		and (d.get("sonlar", []) as Array).has(String(ne)) and d.has("lider") and d.lider.canta >= bedel and d.tesis.secilen == ""
	print("SONUÇ %s tohum=%d bölge 5: %s, gün %d, %d sn, son %s, kişi %s, Denek %d geliş, ilkler %s, sözler %s" % [tip, tohum, "BİTTİ" if tamam else "KAPANIŞ EKSİK", gun, roundi(_sure - _bas), ne, kim, gelis, _ilk, soz])
	if not tamam or not oteki:
		_kapat(0 if tamam else 2)
		return
	oteki = false
	kapanis = &"kapi" if ne == &"yayin" else &"yayin"
	_dugmeye_bas(&"devam")
	await get_tree().create_timer(1.0).timeout
	if ana.oyun.vitrin or not ana.oyun.tesis.secim_acik() or not ana.oyun.sonlar.has(ne):
		_bitir("TAKILDI: öteki sona dönülmedi", 2)
		return
	_yeniden()


func _yeniden() -> void:
	_bas = _sure
	_hedef = {}
	_gorulen = {}
	_ilk = {}
	_uydu = {}
	_baskin = 0
	_basili = 0.0
	_dur = 0.0
	_baglan()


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
	if o.gun > son_gun:
		_bitir("BİTİREMEDİ", 3)
		return
	if _sure - maxf(_bas, _deneme_bas) > 4000.0:
		_bitir("TAKILDI", 2)
		return
	if not ana.girdi.acik or tip == "hic" or o.varis:
		_yuru(0, false)
		return
	if Engine.get_physics_frames() % 6 == 0:
		for x: float in o.B.kamp.keys() + o.B.enkaz.keys() + o.B.sandik.keys() + o.B.pano + [o.B.arac_x, o.B.yayin_x, o.B.son_kapi_x] + ([o.B.yoldas_x] if o.B.yoldas != &"" else []):
			if absf(x - o.lider.position.x) < 330.0:
				_gorulen[x] = true
	if tip == "izci" and o.B.no == 1 and o.gun == 1 and o.gun_kalan() > o.A.alaca and _basili <= 0.0 and _dur <= 0.0:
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
	if o.baskin.evre in [Baskin.TOPLAN, Baskin.YURU, Baskin.AGIZ, Baskin.FITIL]:
		_baskinda()
		return
	var x := o.lider.position.x
	if not o.gece and o.lider.mermi > 0 and o.zombi_yakin(x, 150.0) != null:
		_yuru(0, false)
		return
	if _isigi_cevir():
		return
	if o.gece or o.akin_var() or o.gun_kalan() < (5.0 if tip == "acemi" else 14.0) + maxf(0.0, absf(x) - 200.0) / o.A.yuru:
		_gece(dt)
		return
	if _hedef.is_empty() or ((_hedef.ne == "al" or _hedef.get("ad") == &"yolcu") and fmod(_sure, 1.5) < dt):
		_hedef = _sec()
		if _hedef.is_empty():
			_bos += dt
			_git(0.0)
			return
		if iz:
			print("%6.1f x=%d çanta=%d -> %s" % [_sure, o.lider.position.x, o.lider.canta, _hedef])
		if tip == "acemi":
			_dur = zar.randf_range(0.6, 3.0)
	if _hedef.get("ad") == &"yolcu" and o.lider.odeme_hedefi() != null and o.lider.odeme_hedefi().ad == &"yolcu":
		_yuru(0, false)                                     # yürüyen kişiye yetişti
		_ode_bas()
		_hedef = {}
	elif _git(_hedef.x, tip == "iyi"):
		if _hedef.ne == "ode":
			_ode_bas()
		_hedef = {}


## Projektörü ağır yana, gece de yürüyen İri'ye çevirir. İşareti iyi oyuncu hep, izci %80, acemi yarı yarıya fark eder.
func _isigi_cevir() -> bool:
	var o := ana.oyun
	var p := o.projektor
	if p == null or not p.kurulu() or o.yuva_yok or not (o.gece or o.isaret_vakti()):
		return false
	var yan := 0
	var ne := ""
	if o.gece:
		var en := 1000.0
		for z in o.zombiler:
			if z.buyuk() and not z.kaciyor and absf(z.position.x) < en:
				en = absf(z.position.x)
				yan = z.yan
				ne = "iri%d_%d" % [o.gun, z.yan]
	else:
		yan = o.agir_yan()
		ne = "yan%d" % o.gun
	if yan == 0 or yan == p.yan:
		return false
	if not _uydu.has(ne):
		_uydu[ne] = zar.randf() < {"iyi": 1.0, "izci": 0.8}.get(tip, 0.5)
	if not _uydu[ne]:
		return false
	_hedef = {}
	if _git(p.position.x, tip == "iyi") and o.lider.odeme_hedefi() == p.odeme:
		_ode_bas()
	return true


func _ode_bas() -> void:
	_basili = 0.001
	_odendi = false
	var h := ana.oyun.lider.odeme_hedefi()
	_parmak_siniri = 3.5 if h == null else 3.5 + h.bedel * h.ara
	if ana.oyun.jenerator != null:                          # basılı tuttukça sürer: iyi oyuncu akşama kadar yeteni atar, acemi birkaç tane
		_lamba_hedef = ana.oyun.jenerator.isik + zar.randi_range(1, 4) if tip == "acemi" else ana.oyun.B.isik_en_cok
	_dokun(ODE, ana.girdi.ode_yeri, true)


func _odemeyi_surdur(dt: float) -> void:
	_basili += dt
	if _odendi or _basili > _parmak_siniri:
		_dokun(ODE, ana.girdi.ode_yeri, false)
		if not _odendi:
			_say["olmayan_odeme"] = _say.get("olmayan_odeme", 0) + 1
		_basili = 0.0
		_dur = 0.25


## Baskında: arabanın yanında yürür, zombi yaklaşınca durup ateş eder, dibine girerse çekilir, ağız boşalınca fitili öder.
func _baskinda() -> void:
	var o := ana.oyun
	var b := o.baskin
	var x := o.lider.position.x
	_hedef = {}
	if b.evre == Baskin.FITIL:
		_git(o.B.yuva_x - 400.0 * o.yy, tip != "izci")
		return
	var z := o.zombi_yakin(x, 150.0)
	if z != null and z.position.x * o.yy > minf(1500.0, absf(o.B.yuva_x) - 650.0):
		if absf(z.position.x - x) < (20.0 if tip == "acemi" else 42.0):
			_git(x - 60.0 * o.yy, true)
			return
		if o.lider.mermi > 0:
			_yuru(0, false)
			return
	if b.evre == Baskin.AGIZ and absf(b.position.x - x) < 30.0 and o.lider.odeme_hedefi() == b.odeme and o.lider.canta > 0:
		_yuru(0, false)
		_ode_bas()
		return
	_git(b.position.x - 12.0 * o.yy, tip == "iyi")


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
		if q.bedel > 0 and q.acik.call() and (isik or q.ad != &"PR") and (kapak or not q.ad.begins_with("KP")) and (komsu != 0 or q.ad != &"KO") and (lamba or q.ad != &"JN") \
			and q.ad != (&"YD" if kapanis == &"kapi" else &"KA"):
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
	if tip == "izci":
		s = s.filter(func(q: Dictionary) -> bool: return _biliyor(q.x))
		g = g.filter(_biliyor)
	if tip == "acemi":
		return _sec_acemi(s, g)
	var cekic := o.rol_sayisi(Kisi.CEKIC) + o.yapilar[&"CT"].raf
	var silah := o.rol_sayisi(Kisi.SILAH) + o.yapilar[&"ST"].raf
	var sira: Array = ["K1", "CT"]
	if o.B.no == 1 and o.koylu_sayisi() < 3 and o.sandiklar[0].hurda > 0:
		sira.append("kisi")
	if cekic < 1:
		sira.append("cekic")
	if o.B.no > 1:
		sira.append_array(["LK", "DE"])
	sira.append_array(["enkaz", "DE", "kisi", "ST"] if o.gun == 1 else ["ST", "DE", "enkaz", "kisi"])
	if silah < 1:
		sira.append("silah")
	if o.gun == 1 and cekic < 2 and o.koylu_sayisi() >= 4:
		sira.append("cekic")
	sira.append_array(["PR", "K2", "DW"])
	if silah < 3:
		sira.append("silah")
	if cekic < 2:
		sira.append("cekic")
	if o.B.no >= 4 and silah >= 1:                          # evin içi duvardan sonra gelir
		sira.insert(sira.find("PR"), "KP1")
		sira.insert(sira.find("PR"), "KP2")
	sira.append("RE")
	if not o.arac.erken_yer() and not o.arac.calisir() and o.arac.kalan > 0.0 and o.arac.asama < 2 and absf(o.lider.position.x - o.B.arac_x) < 400.0 \
		and o.lider.canta >= o.B.bedel[Arac.PARCA[o.arac.asama + 1]] and _guvenli(o.B.arac_x - 200.0):
		return {ne = "gez", x = o.B.arac_x + 40.0}          # sonraki parçanın parası varsa başında bekler
	if _komsu_tut(silah) and s.any(func(q: Dictionary) -> bool: return q.ad == &"KO"):
		return s.filter(func(q: Dictionary) -> bool: return q.ad == &"KO")[0]
	if o.yuva_yok and (o.arac.kapida() or o.arac.evde() and o.arac.asama + int(o.arac.kalan > 0.0) >= 3 or o.arac.odenen >= 3):
		return _yolcu_sec(s, g)
	if o.yuva_yok and o.arac.evde():
		sira = ["cekic", "AR1", "AR2", "AR3"] if cekic < 1 else ["AR1", "AR2", "AR3"]
	elif o.yuva_yok and o.arac.ustali():
		sira = ["AR1", "AR2", "AR3"]
	elif o.yuva_yok:
		sira.append_array(["AR1", "AR2", "AR3", "kisi", "silah", "KW", "AW1", "AW2", "XW", "DW2"])
	else:
		if o.gun >= 3:
			sira.append_array(["FI", "FI2"])
			if o.baskin.gidecekler().size() >= 4 or o.gun >= 5:
				sira.append("BA")
			sira.append("silah")
		sira.append_array(["KE", "silah", "AE1", "AE2", "XE", "DE2", "KW", "AW1", "AW2", "XW", "DW2"])
		if o.gun >= 4:
			sira.append_array(["AR1", "AR2", "AR3"])
	if o.tesis != null:
		if silah >= 2:
			for i in 3:
				sira.insert(sira.find("RE"), "SG%d" % (i + 1))
		if o.tesis.secim_acik() and tip == "izci" and kapanis == &"kapi" and not _biliyor(o.B.son_kapi_x) and o.lider.canta >= o.B.bedel[&"KA"] and _guvenli(o.B.son_kapi_x):
			return {ne = "gez", x = o.B.son_kapi_x}          # Kemal söyledi, yeri belli değil: aramaya gider
		if o.tesis.secim_acik():
			sira = ["K1", "DE", "DW", "K2", "YD", "KA"] if kapanis == &"kapi" or silah >= 5 or o.gun > o.tesis.takilan_gun + 2 else ["K1", "DE", "DW", "K2", "PR", "kisi", "silah", "DE2", "DW2", "KE", "YD"]
		if o.jenerator.isik < o.B.isik_en_cok and o.lider.canta >= 5 and absf(o.lider.position.x) < 600.0 and s.any(func(q: Dictionary) -> bool: return q.ad == &"JN") \
			and (o.gun_kalan() < 60.0 or o.jenerator.isik < 4 and o.lider.canta >= 9):
			return s.filter(func(q: Dictionary) -> bool: return q.ad == &"JN")[0]
	for ad: String in sira:
		var a := s.filter(func(q: Dictionary) -> bool: return String(q.ad) == ad)
		if a.is_empty():
			continue
		a.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return absf(p.x - o.lider.position.x) < absf(q.x - o.lider.position.x))
		if o.lider.canta >= a[0].bedel + int(ad == "BA"):   # fitile bir hurda kalsın
			return a[0]
		if not g.is_empty():
			return {ne = "al", x = _yakin(g)}
		if ad not in ["K2", "XE", "KE"]:
			break
	if g.is_empty() and tip == "izci" and o.B.no > 1:
		return _kesfet()
	return {ne = "al", x = _yakin(g)} if not g.is_empty() else {}


## Akşama doğru komşuya gidilsin mi: silahlısı az olan 2. günden, ötekiler 3. günden sonra tutar.
func _komsu_tut(silah: int) -> bool:
	var o := ana.oyun
	if komsu == 0 or not o.B.bedel.has(&"KO") or o.lider.canta < o.B.bedel[&"KO"] or (komsu == 2 and o.gun < (2 if silah < 5 else 3)):
		return false
	var y := o.yoldasi(o.B.yoldas)
	var yol := (absf(o.lider.position.x - y.position.x) + absf(y.position.x) - 200.0) / o.A.yuru
	return y.odeme.acik.call() and _guvenli(y.position.x) and o.gun_kalan() < yol + 50.0


## Haritayı bilmeyen, yalnız gördüğünü ve evin çevresini bilir.
func _biliyor(x: float) -> bool:
	return ana.oyun.B.no == 1 or absf(x) < 650.0 or absf(x - ana.oyun.lider.position.x) < 330.0 \
		or _gorulen.keys().any(func(g: float) -> bool: return absf(g - x) < 170.0)


## Yapacak iş kalmadı: ilk gün Ece'nin peşinden, sonra görmediği en yakın yere.
func _kesfet() -> Dictionary:
	var o := ana.oyun
	if o.gun == 1 and o.ece.adim_adi() != &"bitti" and absf(o.ece.position.x) > 200.0 and absf(o.ece.position.x - o.lider.position.x) > 60.0:
		return {ne = "gez", x = o.ece.position.x - 24.0 * signf(o.ece.position.x)}
	var l: Array = (o.B.kamp.keys() + o.B.enkaz.keys() + o.B.sandik.keys() + o.B.pano).filter(func(x: float) -> bool: return not _gorulen.has(x) and _guvenli(x))
	return {ne = "gez", x = _yakin(l)} if not l.is_empty() else {}


## Araç kapıda: önce silahlılar ve bir çekiçli, sonra kim varsa; dolunca kontak.
func _yolcu_sec(s: Array, g: Array) -> Dictionary:
	var o := ana.oyun
	if o.lider.canta < 3:
		return {ne = "al", x = _yakin(g)} if not g.is_empty() else {}
	for ad: StringName in [&"yolcu", &"kontak"]:
		var a := s.filter(func(q: Dictionary) -> bool: return q.ad == ad)
		if not a.is_empty():
			a.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return absf(p.x - o.lider.position.x) < absf(q.x - o.lider.position.x))
			return a[0]
	return {ne = "gez", x = o.B.kapi_x + 60.0}


func _sec_acemi(s: Array, g: Array) -> Dictionary:
	var o := ana.oyun
	var x := o.lider.position.x
	s = s.filter(func(q: Dictionary) -> bool: return q.bedel <= o.lider.canta and (absf(q.x) < 620.0 or _gorulen.has(q.x) or q.ad in [&"kontak", &"yolcu"] or absf(q.x - x) < 330.0))
	g = g.filter(func(q: float) -> bool: return absf(q - x) < 420.0 or absf(q) < 350.0)
	var cagri := o.ece._cagri + str(o.gun)                  # Ece'nin her çağrısına yarı yarıya uyar
	if o.ece._cagri != &"" and not _uydu.has(cagri):
		_uydu[cagri] = zar.randf() < 0.5
	if _uydu.get(cagri, false):
		var a := s.filter(func(q: Dictionary) -> bool: return absf(q.x - o.ece._cagri_x) < 90.0)
		_uydu[cagri] = absf(o.ece._cagri_x - x) > 60.0
		return {ne = "gez", x = o.ece._cagri_x - 24.0 * signf(o.ece._cagri_x)} if a.is_empty() else a[0]
	if o.lider.canta >= o.A.canta:
		g = []                                              # dolu çantayla hurda peşine düşmez
	if o.arac.kapida() and o.yuva_yok and zar.randf() < 0.7:  # araç kapıda: çoğu kez onunla ilgilenir
		var a := s.filter(func(q: Dictionary) -> bool: return q.ad in [&"yolcu", &"kontak"])
		if not a.is_empty():
			return a[zar.randi() % a.size()]
	var z := zar.randf()
	if not g.is_empty() and z < 0.5:
		return {ne = "al", x = _yakin(g)}
	if not s.is_empty() and z < 0.88:
		return s[zar.randi() % s.size()]
	if komsu == 1 and _komsu_tut(0):
		return s.filter(func(q: Dictionary) -> bool: return q.ad == &"KO")[0] if s.any(func(q: Dictionary) -> bool: return q.ad == &"KO") else {ne = "gez", x = o.B.yoldas_x}
	if o.gun_kalan() > 40.0:
		var yerler: Array = [1100.0, -1550.0, -800.0, 1900.0, -2300.0, 600.0, -600.0]
		if o.B.no > 1:
			yerler = o.B.kamp.keys() + o.B.enkaz.keys() + [o.B.yoldas_x, 600.0, -600.0]
		if o.tesis != null:
			yerler = o.B.kamp.keys() + o.B.enkaz.keys() + o.B.pano + [o.B.kulube_x, 600.0, -600.0]
		return {ne = "gez", x = yerler[zar.randi() % yerler.size()]}
	return {}


# --- Rapor ---

func _olay(ad: StringName, ne: StringName) -> void:
	if iz and ad != &"hurda":
		print("%6.1f x=%d çanta=%d    %s %s" % [_sure, ana.oyun.lider.position.x, ana.oyun.lider.canta, ad, ne])
	match ad:
		&"hurda": _gelir += 1
		&"odendi":
			_odendi = ne != &"JN" or ana.oyun.jenerator.isik >= _lamba_hedef or ana.oyun.lider.canta <= (0 if tip == "acemi" else 3)
			_basili = 0.001 if _basili > 0.0 else 0.0
			_gider[ne] = _gider.get(ne, 0) + ana.oyun.B.bedel[ne]
			_ilk_kez("ilk ödeme")
			if ne == &"kisi":
				_ilk_kez("ilk kişi")
		&"bitti":
			if ne in [&"SG1", &"SG2", &"SG3"]:
				_ilk_kez(String(ne))
			if ne in [&"DE", &"DW"]:
				_ilk_kez("ilk duvar")
		&"cevrildi":
			_odendi = true
			_say[ad] = _say.get(ad, 0) + 1
		&"baskin":
			_baskin += 1
			_ilk_kez("ilk baskın")
		&"patladi", &"kapida", &"bindi", &"yaralandi", &"tukuruk", &"yoldas", &"komsu", &"borudan", &"kapak_acildi", &"denek", &"secim_acik":
			_say[ad] = _say.get(ad, 0) + 1
			_ilk_kez(String(ad))
		&"alet": _ilk_kez("ilk " + ne)
		&"gece", &"sabah": _rapor("GECE" if ad == &"gece" else "SABAH")
		_: _say[ad] = _say.get(ad, 0) + 1


func _ilk_kez(ad: String) -> void:
	if not _ilk.has(ad):
		_ilk[ad] = roundi(_sure - _bas)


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
	print("SONUÇ %s tohum=%d bölge %d: %s, gün %d, %d sn, ilkler %s, sözler %s" % [tip, tohum, ana.oyun.B.no, son, ana.oyun.gun, roundi(_sure - _bas), _ilk, ana.oyun.ece.soylenen])
	_kapat(kod)


## Oyunu silip sesin bitmesini bekler: motorun çalma listesinde açık ses kalmasın.
func _kapat(kod: int) -> void:
	Kayit.sil()
	ana.queue_free()
	for i in 4:
		await get_tree().process_frame
		if i == 1:
			OS.delay_msec(100)
	get_tree().quit(kod)


func _fotograf(dt: float) -> void:
	_foto_t -= dt
	if foto == "" or _foto_t > 0.0:
		return
	_foto_t = her
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [foto, tip, roundi(_sure)])
