extends Node
## Oyunun belli anlarını kurup ekran görüntüsü alır; görünüşe bakmak ve kare süresini ölçmek içindir.
## Kullanım (pencereli): godot --path yeni res://tests/foto/foto.tscn -- cikti=<klasör> [sahne=ad,ad] [olc=1]

var cikti := "user://"
var secili: PackedStringArray = []
var olc := false
var ana: Ana
var o: Oyun


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		match p[0]:
			"cikti": cikti = p[1]
			"sahne": secili = p[1].split(",")
			"olc": olc = true
	Kayit.yol = "user://foto.json"
	Kayit.sil()
	ana = Ana.new()
	ana.tohum = 3
	add_child(ana)
	if _var("00_acilis"):
		await _bekle(1.2)
		await _cek("00_acilis")
	var i := 0
	for m in get_method_list():
		var ad: String = m.name
		if ad.begins_with("s_"):
			i += 1
			var tam := "%02d_%s" % [i, ad.trim_prefix("s_")]
			if _var(tam):
				_yeni()
				await call(ad)
				await _cek(tam)
	Kayit.sil()
	get_tree().quit()


func _var(ad: String) -> bool:
	return secili.is_empty() or Array(secili).any(func(s: String) -> bool: return ad.contains(s))


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _yeni(bolge := 1) -> void:
	if bolge > 1:
		Kayit.yaz({surum = Kayit.SURUM, bolge = bolge, giris = {yolcular = ["silah"] if bolge > 2 else [], canta = 6.0, gelenler = ["leyla", "kemal", "selim"].slice(0, bolge - 2) if bolge > 2 else [], ogrenilen = ["RE", "PR", "KP1"].slice(0, bolge - 2) if bolge > 2 else []}})
	ana.basla(bolge > 1)
	o = ana.oyun
	ana.arayuz._perde.visible = false


func _cek(ad: String) -> void:
	ana.arayuz._perde.visible = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [cikti, ad])
	if olc:
		var en := INF                                       # üç ölçümün en iyisi: başka yük karışmasın
		for k in 3:
			var t := Time.get_ticks_usec()
			for i in 40:
				await RenderingServer.frame_post_draw
			en = minf(en, (Time.get_ticks_usec() - t) / 40000.0)
		print("%s: kare %.1f ms, çizim çağrısı %d" % [ad, en, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _lider(x: float, canta: int, yon := 1) -> void:
	o.lider.position.x = x
	o.lider.canta = canta
	o.lider.bak(yon)
	o.kamera_atla()


func _kur(adlar: Array) -> void:
	for ad: StringName in adlar:
		var y := o.yapilar[ad]
		y.seviye += 1
		if y.duvar_mi():
			y.can = o.A.duvar_can[ad]
	for y: Yapi in o.yapilar.values():
		y.tazele()


func _kisi(rol: StringName, x: float, yan := 1) -> void:
	o._kisi_yap(x, rol).yan = yan


func _ece(x: float, sira: int) -> void:
	o.ece.position.x = x
	o.ece.sira = sira
	o.ece.soylenen.append(&"acilis")


## Günün saatine atlar (gün 2: 0 sabah .. 1 akşam).
func _saat(g: int, oran: float) -> void:
	o.gun = g
	o._gezen = 9
	o.t = o.B.gun_uzunlugu(g) * oran


func _gece(g: int, sn: float) -> void:
	o.gun = g
	o._gece_basla()
	o.t = sn
	while o._dalga < o._dalga_listesi.size() and float(o._dalga_listesi[o._dalga][0]) < sn:
		o._dalga += 1


func _ode(basili: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = get_window().get_final_transform() * ana.girdi.ode_yeri
	e.pressed = basili
	Input.parse_input_event(e)


# --- Sahneler ---

func s_yol() -> void:
	await _bekle(1.6)


func s_sabah_kamp() -> void:
	_lider(-150, 4)
	_ece(26, 0)
	await _bekle(0.8)


func s_ilk_odeme() -> void:
	_lider(0, 5)
	_ece(26, 0)
	await _bekle(0.5)
	_ode(true)
	await _bekle(0.5)


func s_ilk_kisi() -> void:
	_kur([&"K", &"CT"])
	_lider(1095, 3)
	_ece(1172, 2)
	_saat(1, 0.3)
	await _bekle(0.9)


func s_kulube() -> void:
	_kur([&"K", &"CT", &"ST"])
	_kisi(Kisi.CEKIC, 100)
	_lider(60, 6)
	_ece(-128, 6)
	_saat(1, 0.5)
	await _bekle(2.5)


func s_insaat() -> void:
	_kur([&"K", &"CT", &"ST"])
	_kisi(Kisi.CEKIC, 262)
	_kisi(Kisi.CEKIC, 296)
	o.yapilar[&"DE"].kalan = 8.0
	_lider(215, 6)
	_ece(-128, 6)
	_saat(1, 0.6)
	await _bekle(1.3)


func s_karargah() -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KE"])
	for i in 4:
		_kisi([Kisi.CEKIC, Kisi.SILAH, Kisi.CEKIC, Kisi.SILAH][i], 40.0 * i)
	_lider(30, 12)
	_ece(-128, 6)
	_saat(2, 0.35)
	await _bekle(3.0)


func s_dis_duvar() -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KE", &"AE1", &"AE2", &"XE"])
	for i in 3:
		_kisi(Kisi.SILAH, 380.0 + 20.0 * i)
	_lider(390, 12)
	_ece(-128, 6)
	_saat(3, 0.5)
	await _bekle(2.0)


func s_bosluk() -> void:
	_lider(-1180, 6)
	_ece(-128, 6)
	_saat(2, 0.3)
	await _bekle(1.0)


func s_araba() -> void:
	_kur([&"K", &"CT"])
	_kisi(Kisi.CEKIC, -780)
	_lider(-815, 6)
	_ece(-826, 4)
	_saat(1, 0.45)
	await _bekle(0.6)


func s_yuva() -> void:
	_lider(2540, 6)
	o.lider.mermi = 0
	_ece(-128, 6)
	_saat(2, 0.4)
	o.zombi_yap(2640, &"bekci")
	o.zombi_yap(2690, &"bekci").sira = 1
	await _bekle(0.5)


func s_bati_ucu() -> void:
	_lider(-2500, 6, -1)
	_saat(2, 0.55)
	await _bekle(1.6)


func s_dogu_ucu() -> void:
	_lider(2860, 6)
	o.lider.mermi = 0
	_saat(2, 0.55)
	for z: Zombi in o.zombiler.duplicate():
		o.zombiler.erase(z)
		z.queue_free()
	await _bekle(1.6)


func s_agac_kes() -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DE"])
	_kisi(Kisi.CEKIC, 100)
	_lider(380, 6)
	_saat(2, 0.4)
	await _bekle(1.0)


func s_uzak_aksam() -> void:
	_lider(-1500, 6)
	_ece(-152, 6)
	_saat(1, 0.87)
	await _bekle(1.5)


func s_arac() -> void:
	_lider(-2250, 6, -1)
	_ece(-128, 6)
	_saat(2, 0.55)
	await _bekle(1.6)


func s_aksam() -> void:
	_kur([&"K", &"CT", &"ST", &"DE"])
	_kisi(Kisi.CEKIC, 100)
	_kisi(Kisi.SILAH, 250)
	_lider(110, 6)
	_ece(-128, 6)
	_saat(1, 0.94)
	await _bekle(2.0)


func s_gece() -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KE"])
	for i in 3:
		_kisi(Kisi.SILAH, 235.0 - 20.0 * i)
	_lider(190, 9)
	_gece(3, 20.0)
	for i in 4:
		o.zombi_yap(300.0 + 55.0 * i, &"yuruyen" if i != 2 else &"kosan")
	await _bekle(2.4)


func s_gece_orman() -> void:
	_lider(-700, 9)
	_kur([&"K"])
	_gece(2, 2.0)
	o.zombi_yap(-500, &"yuruyen")
	await _bekle(1.5)


func s_dusme() -> void:
	_kur([&"K", &"CT"])
	_lider(330, 0)
	o.lider.mermi = 0
	_gece(2, 20.0)
	o.zombi_yap(345, &"yuruyen")
	await _bekle(1.6)


func s_gun_dogumu() -> void:
	_kur([&"K", &"CT", &"ST", &"DE"])
	_kisi(Kisi.CEKIC, 100)
	_lider(-20, 9)
	_ece(-128, 6)
	_gece(1, 74.0)
	await _bekle(4.5)


## Baskın sahnelerinin takımı: beş silahlı, bir çekiçli, araba `x`te.
func _baskin(x: float) -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"FI"])
	for k: Kisi in o.kisiler.duplicate():
		o.kisiler.erase(k)
		k.queue_free()
	for z: Zombi in o.zombiler.duplicate():
		o.zombiler.erase(z)
		z.queue_free()
	for i in 5:
		_kisi(Kisi.SILAH, x + 34.0 + 20.0 * i)
	_kisi(Kisi.CEKIC, x - 24.0)
	_saat(4, 0.25)
	_ece(-128, 6)
	if x > 100.0:
		o.baskin.basla()
		o.baskin.evre = Baskin.YURU
		o.baskin.position.x = x
	_lider(x - 60.0, 8)


func s_toplanma() -> void:
	_baskin(84.0)
	for i in 5:
		o.kisiler[i].position.x = [200.0, 250.0, 60.0, 30.0, -40.0][i]
	_lider(60, 8)
	o.baskin.basla()
	await _bekle(0.7)
	await _cek("toplanma_a")
	await _bekle(1.8)


func s_direk() -> void:
	_baskin(84.0)
	await _bekle(1.0)


func s_baskin_yuruyus() -> void:
	_baskin(1500.0)
	await _bekle(1.6)


func s_baskin_pus() -> void:
	_baskin(2080.0)
	await _bekle(1.6)


func s_baskin_agiz() -> void:
	_baskin(2170.0)
	o.lider.position.x = 2220.0
	await _bekle(2.6)
	await _cek("baskin_uyanis")
	o.lider.position.x = 2330.0
	await _bekle(3.6)
	await _cek("baskin_catisma")
	await _bekle(4.0)


func s_patlama() -> void:
	_baskin(2630.0)
	o.lider.position.x = 2600.0
	o.manzara.agir = 1.0
	for i in 5:
		o.kisiler[i].position.x = 2560.0 - 24.0 * i
	o.kamera_atla()
	o.baskin.evre = Baskin.FITIL
	o.baskin._yak()
	await _bekle(1.2)
	await _cek("patlama_1_fitil")
	o.lider.position.x = 2430.0
	o.lider.bak(-1)
	await _bekle(3.2)
	await _cek("patlama_2_kacis")
	var ad := ["3_an", "4_top", "5_kararma", "6_duman", "7_duman"]
	await o.olay
	if olc:                                                 # ağır an kısa: kareler tek tek ölçülür
		var sureler: Array[float] = []
		var t := Time.get_ticks_usec()
		for i in 60:
			await RenderingServer.frame_post_draw
			sureler.append((Time.get_ticks_usec() - t) / 1000.0)
			t = Time.get_ticks_usec()
		print("patlama anı: ilk kare %.1f ms, sonraki en ağır %.1f ms, ortalama %.1f ms" % [sureler[0], sureler.slice(1).max(), sureler.reduce(func(a: float, b: float) -> float: return a + b) / 60.0])
	for i in 5:
		await _bekle([0.16, 0.2, 0.35, 1.2, 1.6][i])
		await _cek("patlama_" + ad[i])
	await _bekle(5.0)


func s_yol_acik() -> void:
	_baskin(84.0)
	o.yuvayi_yik(2640.0)
	_lider(2560, 8)
	await _bekle(5.0)


func _onarim(asama: int) -> void:
	_kur([&"K", &"K", &"CT"])
	o.ece.soylenen.append_array([&"arac", &"telsiz"])
	o.arac.asama = asama
	o.arac.kalan = 9.0
	o.arac.tazele()
	_lider(-2430, 12, 1)
	_saat(4, 0.4)
	for i in 2:
		_kisi(Kisi.CEKIC, -2230.0 + 20.0 * i)
	await _bekle(1.6)


func s_onarim_teker() -> void:
	await _onarim(0)


func s_onarim_motor() -> void:
	await _onarim(1)


func s_onarim_cam() -> void:
	await _onarim(2)
	await _cek("onarim_cam_a")
	o.arac.kalan = 0.1
	await _bekle(1.1)


func s_arac_yarim() -> void:
	_kur([&"K", &"K", &"CT"])
	o.arac.asama = 1
	o.arac.tazele()
	_lider(-2320, 12, -1)
	_saat(4, 0.4)
	_kisi(Kisi.CEKIC, -2260)
	await _bekle(1.0)


func _kapida() -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KW", &"AW1", &"AW2", &"XW"])
	o.yuva_yok = true
	o.arac.asama = 3
	o.arac.position.x = o.B.kapi_x
	o.arac.tazele()
	_saat(6, 0.4)


func s_binme() -> void:
	_kapida()
	o.arac.yolcular.assign([Kisi.CEKIC, Kisi.SILAH])
	o.arac.tazele()
	_kisi(Kisi.SILAH, -480, -1)
	_kisi(Kisi.BOS, -430, -1)
	_ece(-600, 6)
	_lider(-490, 8, -1)
	await _bekle(0.8)


func s_biniyor() -> void:
	_kapida()
	o.arac.yolcular.assign([Kisi.CEKIC, Kisi.SILAH])
	o.arac.tazele()
	_ece(-622, 6)
	o.ece.soylenen.append_array([&"koltuk", &"telsiz"])
	_kisi(Kisi.SILAH, -626, -1)
	o.kisiler[-1].yolcu = true
	_lider(-520, 8, -1)
	await _bekle(0.32)
	await _cek("biniyor_a")
	await _bekle(0.8)


func s_kalabalik() -> void:
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"FI"])
	for i in 8:
		_kisi([Kisi.CEKIC, Kisi.SILAH, Kisi.BOS, Kisi.BOS, Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH, Kisi.BOS][i], 60.0)
	_lider(66, 12)
	_ece(-128, 6)
	_saat(4, 0.35)
	o.ece.soylenen.append(&"direk")
	await _bekle(7.0)


func s_gidis() -> void:
	_kapida()
	for i in 4:
		_kisi([Kisi.SILAH, Kisi.BOS, Kisi.CEKIC, Kisi.SILAH][i], 60.0 + 45.0 * i)
	o.arac.yolcular.assign([Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH, Kisi.BOS])
	o.ece.bindi = true
	o.ece.visible = false
	_lider(-560, 8)
	o.yola_cik()
	await _bekle(0.7)
	await _cek("gidis_kontak")
	await _bekle(6.0)


func s_far_gece() -> void:
	_kapida()
	o.arac.position.x = -1500.0
	o.arac._tasinan.append(Kisi.CEKIC)
	o.arac._far_yak(true)
	_lider(-1560, 8)
	_gece(4, 1.0)
	await _bekle(1.6)


func s_mola() -> void:
	ana._mola({yolcular = ["cekic", "silah", "silah", "bos"], canta = 9.0}, 1)
	o = ana.oyun
	ana.arayuz._perde.visible = false
	await _bekle(1.5)


func s_duraklat() -> void:
	_lider(-300, 9)
	await _bekle(0.5)
	ana._duraklat()
	await _bekle(0.8)


func s_kayip() -> void:
	_kur([&"K"])
	_lider(80, 2)
	_gece(2, 20.0)
	o.yapilar[&"K"].can = 1
	o.yapilar[&"K"].vurul()
	await _bekle(4.0)


## İki silahlı var, üçüncünün yeri boş: bayrak yuvası çıkmaz.
func s_aski() -> void:
	_baskin(84.0)
	for k: Kisi in o.kisiler.slice(0, 3):
		o.kisiler.erase(k)
		k.queue_free()
	_lider(60, 12)
	o.ece.soylenen.append(&"direk")
	await _bekle(1.4)
	await _cek("aski_eksik")
	for i in 3:
		_kisi(Kisi.SILAH, 200.0 + 20.0 * i)
	await _bekle(1.2)


func s_bez_yarida() -> void:
	_baskin(84.0)
	_saat(4, 0.6)
	_lider(60, 12)
	o.ece.soylenen.append(&"direk")
	await _bekle(2.0)


## Yuva uyanmadan önce takım lideri bekler.
func s_lider_beklenir() -> void:
	_baskin(2190.0)
	_lider(2010.0, 8)
	await _bekle(2.4)


## Yuva boşaldı: fitilin yuvası uzaktan görünür, iten el eder.
func s_fitil_bekler() -> void:
	_baskin(2630.0)
	o.lider.position.x = 2600.0
	await _bekle(0.3)
	o.baskin._cikan = 99
	o.lider.position.x = 2380.0
	o.manzara.agir = 1.0
	o.kamera_atla()
	await _bekle(3.6)


func s_arabada_gece() -> void:
	_kur([&"K", &"K", &"CT"])
	o.ece.soylenen.append_array([&"arac", &"telsiz"])
	o.arac.asama = 2
	o.arac.kalan = 9.0
	o.arac.tazele()
	_kisi(Kisi.CEKIC, -2270.0)
	_lider(-2390, 12, 1)
	_gece(4, 1.0)
	await _bekle(2.0)


func s_kontak_isinir() -> void:
	_kapida()
	o.arac.yolcular.assign([Kisi.CEKIC, Kisi.SILAH])
	o.arac.tazele()
	_kisi(Kisi.SILAH, -480, -1)
	_kisi(Kisi.BOS, -440, -1)
	_ece(-600, 6)
	o.ece.soylenen.append_array([&"koltuk", &"telsiz"])
	_lider(o.B.kapi_x + 34.0, 8, -1)
	await _bekle(0.8)
	_ode(true)
	await _bekle(1.25)
	await _cek("kontak_a")
	_ode(false)


# --- 2. bölge ---

func _b2() -> void:
	_yeni(2)
	o.arac.atla()
	await _bekle(0.3)
	for k: Kisi in o.kisiler.duplicate():
		if k.rol != Kisi.BASIBOS:
			o.kisiler.erase(k)
			k.queue_free()
	o.ece.soylenen.append_array([&"acilis", &"yoldas"])


func _b2_kamp() -> void:
	await _b2()
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"RE"])
	var l := o.yoldasi(&"leyla")
	l.hal = Yoldas.EVDE
	l.visible = true
	l.position.x = 260.0
	l._kapi_ciz()
	o.ogrenilen.assign([&"RE"])
	for s in Yoldas.TANISMA:
		o.ece.soylenen.append(s)
	_ece(140, 3)


func s_b2_varis() -> void:
	_yeni(2)
	await _bekle(4.6)
	await _cek("b2_varis_yol")
	await _bekle(1.4)
	await _cek("b2_varis_duman")
	await _bekle(2.0)


func s_b2_kapi() -> void:
	await _b2()
	_lider(-1510, 6)
	_saat(1, 0.3)
	await _bekle(0.9)
	await _cek("b2_kapi_kapali")
	o.yoldasi(&"leyla").cik()
	await _bekle(2.2)


func s_b2_karyola() -> void:
	await _b2()
	_lider(-1280, 6, -1)
	_saat(1, 0.35)
	var l := o.yoldasi(&"leyla")
	o.ece.soylenen.append(&"kapi")
	l.cik()
	l.position.x = -1355.0
	await _bekle(1.6)


func s_b2_revir() -> void:
	await _b2_kamp()
	for i in 2:
		_kisi(Kisi.SILAH, 300.0 + 20.0 * i)
		o.kisiler[-1].vurul()
	_kisi(Kisi.CEKIC, 180)
	_lider(230, 8)
	_saat(3, 0.4)
	await _bekle(3.0)


func s_b2_kamp() -> void:
	await _b2_kamp()
	for i in 3:
		_kisi([Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH][i], 40.0 * i)
	_lider(30, 8, -1)
	_saat(3, 0.4)
	await _bekle(2.0)


func s_b2_tukuren() -> void:
	await _b2_kamp()
	for i in 3:
		_kisi(Kisi.SILAH, -235.0 + 22.0 * i)
	_lider(-190, 8, -1)
	o.lider.mermi = 0
	_gece(3, 30.0)
	o.zombi_yap(-392.0, &"tukuren")
	o.zombiler[-1].can = 99
	o.zombi_yap(-520.0, &"yuruyen")
	for k in o.kisiler:
		k.set_physics_process(false)
	await _bekle(0.7)
	await _cek("b2_tukuren_basi")
	await _bekle(0.65)
	await _cek("b2_tukuren_hazir")
	await _bekle(0.75)
	await _cek("b2_tukuren_ucus")
	for i in 40:
		await _bekle(0.05)
		if o.get_children().any(func(n: Node) -> bool: return n is Sprite2D and (n as Sprite2D).texture != null and (n as Sprite2D).texture.resource_path.ends_with("leke.png")):
			break
	await _bekle(0.08)


func s_b2_aku() -> void:
	await _b2_kamp()
	_saat(4, 0.4)
	o.yuvayi_yik(o.B.yuva_x)
	o.arac.aku_x = -760.0
	o.arac._aku_koy()
	_kisi(Kisi.CEKIC, -770)
	_lider(-700, 8, -1)
	await _bekle(1.6)


func s_b2_yuva() -> void:
	await _b2()
	_lider(-1900, 6, -1)
	o.lider.mermi = 0
	_saat(2, 0.4)
	await _bekle(1.2)
	await _cek("b2_yuva_uzak")
	for z: Zombi in o.zombiler.duplicate():
		o.zombiler.erase(z)
		z.queue_free()
	_lider(-2060, 6, -1)
	await _bekle(1.0)
	await _cek("b2_yuva_agiz")
	o.yuvayi_yik(o.B.yuva_x)
	await _bekle(12.0)


func s_b2_arac() -> void:
	await _b2_kamp()
	_saat(4, 0.4)
	o.yuvayi_yik(o.B.yuva_x)
	o.arac.asama = 3
	o.arac.aku = Arac.TAKILI
	o.arac.yolcular.assign([Kisi.CEKIC, Kisi.SILAH])
	o.arac.tazele()
	o.arac._aku_koy()
	o.arac._far_yak(true)
	_kisi(Kisi.SILAH, 500)
	_kisi(Kisi.BOS, 470)
	_ece(596, 3)
	o.arac.aku = Arac.YOLDA                                 # iki kişiye yer verildi, akü bekleniyor
	for k: Kisi in o.kisiler.slice(-2):
		k.yolcu = true
	await _bekle(0.5)
	await _cek("b2_yer_verildi")
	for k: Kisi in o.kisiler.slice(-2):
		k.yolcu = false
	o.arac.aku = Arac.TAKILI
	_lider(520, 8)
	await _bekle(1.2)


func s_b2_gidis() -> void:
	await s_b2_arac()
	o.arac.yolcular.append(Kisi.SILAH)
	o.ece.bindi = true
	o.ece.visible = false
	o.yoldasi(&"leyla").bindi = true
	o.yoldasi(&"leyla").visible = false
	o.yola_cik()
	await _bekle(5.0)


func s_b2_mola() -> void:
	ana._mola({yolcular = ["cekic", "silah", "silah", "bos"], canta = 9.0, gelenler = ["leyla"]}, 2)
	o = ana.oyun
	ana.arayuz._perde.visible = false
	await _bekle(1.5)


## Aynı kamp günün üç ışığında.
func s_b2_isik() -> void:
	await _b2_kamp()
	for i in 3:
		_kisi([Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH][i], 120.0 + 40.0 * i)
	_lider(160, 8)
	_saat(2, 0.05)
	await _bekle(1.2)
	await _cek("b2_isik_sabah")
	_saat(2, 0.93)
	await _bekle(1.2)
	await _cek("b2_isik_aksam")
	_gece(2, 12.0)
	await _bekle(1.4)


func s_b2_insaat() -> void:
	await _b2()
	_kur([&"K", &"CT", &"ST"])
	o.yoldasi(&"leyla").cik()
	o.yoldasi(&"leyla").hal = Yoldas.EVDE
	o.ogrenilen.assign([&"RE"])
	o.ece.soylenen.append_array(Yoldas.TANISMA)
	_kisi(Kisi.CEKIC, 330)
	_lider(220, 6)
	_saat(2, 0.4)
	for y: Yapi in o.yapilar.values():
		y.tazele()
	var re := o.yapilar[&"RE"]
	re.kalan = o.B.is_yuku[&"RE"] * 0.8
	await _bekle(1.0)
	await _cek("b2_insaat_basi")
	re.kalan = o.B.is_yuku[&"RE"] * 0.25
	await _bekle(0.6)


## Yaralılar sabah yatakta doğrulur, sonra aletleriyle kalkar; Leyla başlarındadır.
func s_b2_sabah() -> void:
	await _b2_kamp()
	for i in 2:
		_kisi([Kisi.CEKIC, Kisi.SILAH][i], 320.0 + 20.0 * i)
		o.kisiler[-1].vurul()
	_lider(210, 8)
	_gece(2, 20.0)
	await _bekle(5.0)
	await _cek("b2_revir_gece")
	o.t = o.B.gece_uzunlugu(2) - 1.0
	for i in 200:
		await _bekle(0.05)
		if not o.kisiler[-1].yarali:
			break
	await _bekle(0.6)
	await _cek("b2_dogrulma")
	await _bekle(2.6)


func s_b2_hastane_gece() -> void:
	await _b2()
	_lider(-1410, 6, -1)
	_gece(1, 14.0)
	await _bekle(1.5)


# --- 3. bölge ---

func _b3() -> void:
	_yeni(3)
	o.arac.atla()
	await _bekle(0.3)
	for k: Kisi in o.kisiler.duplicate():
		if k.rol != Kisi.BASIBOS:
			o.kisiler.erase(k)
			k.queue_free()
	o.arac._tasinan.clear()
	o.ece.soylenen.append_array([&"yoldas"])


func _b3_kamp() -> void:
	await _b3()
	_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"RE", &"PR"])
	var l := o.yoldasi(&"kemal")
	l.cik()
	l.hal = Yoldas.EVDE
	l.position.x = l.evi()
	o.yoldasi(&"leyla").position.x = o.yoldasi(&"leyla").evi()
	o.ogrenilen.append(&"PR")
	for s in Yoldas.TANISMA:
		o.ece.soylenen.append(s)
	o.ece.soylenen.append(&"leyla")
	_ece(-135, 3)


func s_b3_varis() -> void:
	_yeni(3)
	await _bekle(5.0)
	await _cek("b3_varis_yol")
	await _bekle(3.4)
	await _cek("b3_varis_patlak")
	await _bekle(2.6)


func s_b3_hangar() -> void:
	await _b3()
	_lider(-2230, 6, -1)
	_saat(1, 0.3)
	await _bekle(0.9)
	await _cek("b3_hangar_kapali")
	o.yoldasi(&"kemal").cik()
	await _bekle(2.2)
	await _cek("b3_hangar_acik")
	var l := o.yoldasi(&"kemal")
	l.position.x = -830.0
	_lider(-770, 6, -1)
	await _bekle(1.4)


func s_b3_kamp() -> void:
	await _b3()
	_lider(40, 6, -1)
	_saat(1, 0.4)
	await _bekle(0.8)
	await _cek("b3_bos_kamp")
	_kur([&"K"])
	_lider(60, 6, -1)
	await _bekle(0.8)
	await _cek("b3_kulube")
	await _b3_kamp()
	for i in 3:
		_kisi([Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH][i], 40.0 * i)
	_saat(3, 0.4)
	_lider(-10, 8, -1)
	await _bekle(1.6)


func s_b3_projektor() -> void:
	await _b3_kamp()
	_kisi(Kisi.SILAH, 200)
	_saat(3, 0.9)
	_lider(-112, 0)
	await _bekle(1.0)
	await _cek("b3_kol")
	_ode(true)
	await _bekle(1.35)
	await _cek("b3_donuyor")
	_ode(false)
	await _bekle(2.0)
	_gece(3, 5.0)
	await _bekle(1.5)
	await _cek("b3_isik_bati")
	o.projektor.cevir(1)
	await _bekle(2.0)
	_lider(330, 6)
	await _bekle(1.0)


func s_b3_iri() -> void:
	await _b3_kamp()
	for i in 3:
		_kisi(Kisi.SILAH, 235.0 + 22.0 * i)
	_lider(330, 8)
	o.lider.mermi = 0
	_gece(3, 60.0)
	for k in o.kisiler:
		k.set_physics_process(false)
	o.zombi_yap(560.0, &"iri")
	o.zombi_yap(600.0, &"yuruyen")
	o.zombi_yap(520.0, &"yuruyen")
	await _bekle(1.2)
	await _cek("b3_iri_isikta")
	o.projektor.cevir(-1)
	await _bekle(2.5)
	o.zombiler[-3].vuruldu(null)
	await _bekle(0.05)
	await _cek("b3_iri_karanlikta")
	o.zombiler[-3].position.x = 316.0
	_lider(260, 8)
	await _bekle(1.1)


## Duvarı geçip kapıya dayanan İri, iki yanda da ışıkta; önce karanlıkta ve Kemal gösterirken.
func s_b3_iri_kapida() -> void:
	await _b3_kamp()
	_lider(-112, 8)
	o.lider.mermi = 0
	_gece(3, 60.0)
	for ad: StringName in [&"DE", &"DW"]:
		o.yapilar[ad].seviye = 0
		o.yapilar[ad].tazele()
	for yan: int in [1, -1]:
		o.projektor.yan = -yan
		o.zombi_yap(yan * 95.0, &"iri")
		await _bekle(1.6)
		await _cek("b3_kapida_karanlik_%s" % ("dogu" if yan > 0 else "bati"))
		o.projektor.cevir(yan)
		await _bekle(3.4)
		await _cek("b3_kapida_isikta_%s" % ("dogu" if yan > 0 else "bati"))
		o.zombiler[-1].queue_free()
		o.zombiler.pop_back()
	await _bekle(0.2)


func s_b3_isaret() -> void:
	await _b3_kamp()
	_gece(4, 1.0)
	o.gece = false
	o._agir = [0, false, 0]
	o.t = o.B.gun_uzunlugu(4) - 25.0
	_lider(-60, 8, -1)
	await _bekle(4.0)


func s_b3_sokum() -> void:
	await _b3()
	_lider(-900, 6, -1)
	_saat(1, 0.3)
	o.enkazlar[0].katman = 2
	o.enkazlar[0].tazele()
	await _bekle(0.8)
	await _cek("b3_eski_arac")
	o.enkazlar[0].katman = 0
	o.enkazlar[0].tazele()
	await _bekle(0.3)
	await _cek("b3_eski_arac_iskelet")
	_lider(1040, 6)
	await _bekle(0.8)


func s_b3_yuva() -> void:
	await _b3_kamp()
	for z: Zombi in o.zombiler.duplicate():
		o.zombiler.erase(z)
		z.queue_free()
	_lider(1500, 6)
	_saat(4, 0.3)
	await _bekle(1.2)
	await _cek("b3_yuva")
	for ad: StringName in [&"FI", &"FI"]:
		_kur([ad])
	for i in 4:
		_kisi(Kisi.SILAH, 1190.0 + 20.0 * i)
	_kisi(Kisi.CEKIC, 1156)
	o.baskin.basla()
	o.baskin.evre = Baskin.YURU
	o.baskin.position.x = 1180.0
	o.yoldasi(&"kemal").position.x = 1110.0
	o.lider.position.x = 1160.0
	await _bekle(3.0)
	await _cek("b3_baskin_isik")
	o.lider.position.x = 1330.0
	await _bekle(4.0)
	await _cek("b3_baskin_catisma")
	for z: Zombi in o.zombiler.duplicate():
		o.zombiler.erase(z)
		z.queue_free()
	o.yuvayi_yik(1630.0)
	_lider(1500, 6)
	await _bekle(12.0)


func s_b3_arac() -> void:
	await _b3_kamp()
	_saat(5, 0.3)
	o.yuvayi_yik(o.B.yuva_x)
	o.ece.soylenen.append(&"yol")
	o.arac.odenen = 1
	o.arac.siradaki()
	var l := o.yoldasi(&"kemal")
	l.position.x = o.arac.is_x()
	_lider(-2010, 9, -1)
	await _bekle(1.6)
	await _cek("b3_onarim")
	o.arac.asama = 3
	o.arac.odenen = 3
	o.arac.kalan = 0.0
	o.arac.position.x = o.B.kapi_x
	o.arac.yolcular.assign([Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH])
	o.arac.tazele()
	_kisi(Kisi.SILAH, -560)
	_lider(-640, 8, -1)
	await _bekle(3.0)


func s_b3_gidis() -> void:
	await s_b3_arac()
	for y in o.yoldaslar:
		y.bindi = true
		y.visible = false
	o.ece.bindi = true
	o.ece.visible = false
	o.yola_cik()
	await _bekle(6.5)
	await _cek("b3_gidis_kamp")
	await _bekle(9.0)


func s_b3_mola() -> void:
	ana._mola({yolcular = ["cekic", "silah", "silah", "bos"], canta = 9.0, gelenler = ["leyla", "kemal"]}, 3)
	o = ana.oyun
	ana.arayuz._perde.visible = false
	await _bekle(1.5)


## Kaba inşaat, sonra gündüz iki yana bakışı.
func s_b3_kaba() -> void:
	await _b3_kamp()
	var y := o.yapilar[&"PR"]
	y.seviye = 0
	_kisi(Kisi.CEKIC, -130)
	o.ece.position.x = -330.0
	_saat(2, 0.35)
	_lider(-200, 6)
	for a: Array in [["1", 0.35], ["2", 0.6], ["3", 0.85]]:
		y.kalan = o.B.is_yuku[&"PR"] * (1.0 - float(a[1]))
		y.tazele()
		await _bekle(0.5)
		await _cek("b3_kaba_" + a[0])
	y.kalan = 0.0
	y.seviye = 1
	y.tazele()
	_lider(-250, 6)
	await _bekle(0.6)
	await _cek("b3_gunduz_dogu")
	o.projektor.cevir(-1)
	for i in 3:
		await _bekle(o.A.projektor_donus / 4.0)
		await _cek("b3_donus_%d" % (i + 1))
	await _bekle(1.5)


## İri duvarda, karanlıkta: mermi sekmesi, kalkan yumruk, vuruş; sonra ışıkta.
func s_b3_iri_duvar() -> void:
	await _b3_kamp()
	_lider(240, 8)
	o.lider.mermi = 0
	_gece(3, 60.0)
	o.projektor.cevir(-1)
	o.yapilar[&"DE"].can = 40
	o.zombi_yap(400.0, &"iri")
	var z := o.zombiler[-1]
	z.can = 60
	await _bekle(1.8)
	z.vuruldu(null)
	await _bekle(0.09)
	await _cek("b3_iri_sekme")
	while not z._kalkti:
		await get_tree().physics_frame
	await _bekle(0.2)
	await _cek("b3_iri_kalkis")
	await _bekle(0.18)
	await _cek("b3_iri_vurus")
	o.projektor.cevir(1)
	await _bekle(2.6)


## Kayıptan varışa: karargâh yıkılır, "Yeniden", yol.
func s_b3_kayip() -> void:
	await _b3_kamp()
	_lider(80, 2)
	_gece(3, 40.0)
	o.yapilar[&"K"].can = 1
	o.yapilar[&"K"].vurul()
	await _bekle(1.2)
	await _cek("b3_kayip_1")
	await _bekle(2.4)
	await _cek("b3_kayip_2")
	ana._secildi(&"devam")
	await _bekle(0.45)
	await _cek("b3_kayip_3")
	await _bekle(1.2)
	o = ana.oyun
	await _cek("b3_kayip_4")
	await _bekle(3.0)


## Aynı kadro ve aynı yer, üç bölgede: kare süresi karşılaştırması (`olc=1`).
func s_olcu() -> void:
	for b in 4:
		if b == 1:
			await _b2()
		elif b == 2:
			await _b3()
		elif b == 3:
			await _b4([])
		_kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW"])
		for k: Kisi in o.kisiler.duplicate():
			o.kisiler.erase(k)
			k.queue_free()
		for i in 3:
			_kisi([Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH][i], 60.0 + 40.0 * i)
		_lider(30, 8)
		_ece(60, 6 if b == 0 else mini(3, o.ece.adimlar.size() - 1))
		_saat(2, 0.4)
		await _bekle(1.5)
		await _cek("olcu_%d_gunduz" % (b + 1))
		_gece(2, 12.0)
		await _bekle(1.5)
		await _cek("olcu_%d_gece" % (b + 1))
		if b == 2:                                          # bölgenin en ağır hâli: huzme ve iki İri ekranda
			_kur([&"PR"])
			for x: float in [420.0, 480.0]:
				o.zombi_yap(x, &"iri")
			_lider(180, 8)
			await _bekle(1.5)
			await _cek("olcu_3_projektor")
		elif b == 3:                                        # dört yenilik bir arada
			_kur([&"PR"])                                    # önce 3. bölgenin ağır hâliyle aynı takım
			for x: float in [420.0, 480.0]:
				o.zombi_yap(x, &"iri")
			_lider(180, 8)
			await _bekle(1.5)
			await _cek("olcu_4_projektor")
			_kur([&"RE", &"KP2"])
			o.komsu_gel()
			for i in 3:
				o.komsular[i].position.x = 300.0 - 24.0 * i
			o.borular[1]._zorlayan = [[&"yuruyen", 30, 0.6, false]]
			await _bekle(1.5)
			await _cek("olcu_4_hepsi")


# --- 4. bölge ---

func s_b4_varis() -> void:
	_yeni(4)
	await _bekle(0.3)
	o.arac.position.x = o.B.arac_x + 330.0
	await _bekle(1.2)


func _b4(yapilar: Array, gun := 3) -> void:
	_yeni(4)
	await _bekle(0.2)
	o.ece.soylenen.append_array([&"acilis", &"vardik"])
	o.arac.atla()
	await _bekle(1.6)
	o.gun = gun
	for a: StringName in yapilar:
		var y := o.yapilar[a]
		y.seviye += 1
		if y.duvar_mi() or y is Boru:
			y.can = y.en_cok_can()
	for y: Yapi in o.yapilar.values():
		y.tazele()


func s_b4_kamyon() -> void:
	await _b4([], 1)
	_lider(560.0, 8, -1)
	await _bekle(1.0)


func s_b4_selim() -> void:
	await _b4([&"K"], 2)
	_lider(1230.0, 12)
	await _bekle(1.6)


func s_b4_agiz() -> void:
	await _b4([&"K", &"CT", &"ST", &"DE", &"DW"], 2)
	o._kisi_yap(-120.0, Kisi.CEKIC)
	_lider(-230.0, 9, -1)
	await _bekle(1.5)


func s_b4_ev() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KE", &"KP1", &"KP2", &"PR", &"RE"], 3)
	_lider(200.0, 9)
	o.komsu_gel()
	for i in 3:
		o.komsular[i].position.x = o.B.komsu_x + 24.0 * i
	await _bekle(1.0)


## Doğu ucu: ince ağız, revirin içinde Leyla, dışarıda bekleyen komşular.
func s_b4_dogu() -> void:
	await s_b4_ev()
	_lider(570.0, 9)
	await _bekle(7.0)                                       # gelenler yerlerine otursun


func s_b4_boru_gece() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KP2", &"PR"], 3)
	_lider(-150.0, 9, -1)
	o._gece_basla()
	o.t = 16.0
	o.borular[0]._sira = [[1.0, &"yuruyen", false], [1.8, &"yuruyen", false]]
	await _bekle(3.4)


func s_b4_kapak_gevsek() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"KP1", &"KP2", &"PR"], 3)
	o.borular[0].can = 0
	o.borular[1].can = 6
	for b in o.borular:
		b.tazele()
	_lider(60.0, 9)
	await _bekle(0.6)


func s_b4_kapak_acik() -> void:
	await s_b4_kapak_gevsek()
	_lider(-180.0, 0, -1)
	await _bekle(0.6)


func s_b4_ficilar() -> void:
	await _b4([&"K", &"CT"], 2)
	o.enkazlar[0].katman -= 1
	o.enkazlar[0].tazele()
	_lider(-900.0, 9, -1)
	o.yoldasi(&"leyla").position.x = -860.0
	await _bekle(2.0)


func s_b4_yuva() -> void:
	await _b4([&"K", &"K", &"CT", &"ST"], 4)
	_lider(-1950.0, 9, -1)
	await _bekle(1.0)


func s_b4_yuva_acik() -> void:
	await _b4([&"K", &"K", &"CT", &"ST"], 4)
	_lider(-1700.0, 9, -1)
	o.yuvayi_yik(o.B.yuva_x + 60.0)
	await _bekle(6.0)
	_lider(-2000.0, 9, -1)
	await _bekle(1.0)


func s_b4_alev() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"KP2"], 4)
	_lider(100.0, 9)
	o.yuvayi_yik(o.B.yuva_x + 60.0)
	for i in 4:
		await _bekle(1.0 if i == 0 else 0.15)
		await _cek("b4_alev_%d" % i)


func s_b4_kart() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW"], 5)
	o.arac.asama = 3
	o.arac.odenen = 3
	o.yuvayi_yik(o.B.yuva_x)
	var s := o.yoldasi(&"selim")
	s.cik()
	s.hal = Yoldas.EVDE
	s.position.x = 560.0
	_lider(500.0, 6)
	await _bekle(3.4)


func s_b4_mola() -> void:
	ana._mola({yolcular = ["silah", "silah", "cekic", "bos"], canta = 12, gelenler = ["leyla", "kemal", "selim"]}, 4)
	o = ana.oyun
	await _bekle(1.0)


## Adamlar kapıdan çıkarken, sabah dönerken (el sallayan ve kapıya giren).
func s_b4_komsu_cikis() -> void:
	await _b4([&"K", &"CT", &"ST", &"DE", &"DW"], 2)
	_lider(1180.0, 12)
	o.yoldasi(&"selim")._komsu_odendi()
	await _bekle(0.75)


func s_b4_komsu_veda() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"DE", &"DW", &"PR"], 3)
	_lider(430.0, 6)
	o.komsu_gel()
	o.komsu_gunu = 3
	for i in 3:
		o.komsular[i].position.x = 470.0 - 24.0 * i
	await _bekle(0.3)
	o.komsu_gunu = 2
	await _bekle(0.5)


func s_b4_komsu_donus() -> void:
	await _b4([&"K", &"CT", &"ST"], 3)
	_lider(1150.0, 6)
	o.komsu_gel()
	for i in 3:
		o.komsular[i].position.x = 1235.0 - 24.0 * i
	o.komsu_gunu = 2
	await _bekle(0.35)


## Dört yenilik bir arada: revirde yatan, projektör batıya bakar, komşular doğuda, bir kapak zorlanıyor.
func _b4_hepsi() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"DE", &"DW", &"KE", &"KP1", &"KP2", &"PR", &"RE"], 4)
	for v: Array in [[Kisi.CEKIC, 60.0, 1], [Kisi.SILAH, -370.0, -1], [Kisi.SILAH, 470.0, 1], [Kisi.SILAH, 455.0, 1]]:
		_kisi(v[0], v[1], v[2])
	_ece(20, o.ece.adimlar.size() - 1)
	o.komsu_gel()
	for i in 3:
		o.komsular[i].position.x = 420.0 - 24.0 * i
	_gece(4, 30.0)
	o.komsu_yan = 1
	o.projektor.cevir(-1)


func s_b4_hepsi_dogu() -> void:
	await _b4_hepsi()
	_lider(330.0, 9)
	for x: float in [560.0, 610.0]:
		o.zombi_yap(x, &"yuruyen")
	o.borular[1]._zorlayan = [[&"kosan", 6, 0.6, false]]
	await _bekle(1.3)


func s_b4_hepsi_bati() -> void:
	await _b4_hepsi()
	_lider(-130.0, 9, -1)
	for x: float in [-500.0, -540.0]:
		o.zombi_yap(x, &"yuruyen")
	o.borular[0].can = 6
	o.borular[0].tazele()
	o.borular[0]._zorlayan = [[&"yuruyen", 9, 0.6, false]]
	await _bekle(1.3)


## Ağızdan sürünerek çıkış: yere inerken ve doğrulurken.
func s_b4_surunme() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW"], 3)
	_lider(-120.0, 9, -1)
	o._gece_basla()
	o.t = 16.0
	o.borular[0]._sira = [[0.7, &"yuruyen", false], [1.15, &"yuruyen", false]]
	await _bekle(1.45)


func s_b4_agiz_goz() -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"RE"], 3)
	_ece(20, o.ece.adimlar.size() - 1)
	_lider(200.0, 9)
	for q: Array in [[Kisi.SILAH, 474.0], [Kisi.SILAH, 450.0]]:
		_kisi(q[0], q[1])
	o._gece_basla()
	o.t = 16.0
	o.borular[1]._sira = [[1.0, &"kosan", false]]
	await _bekle(0.6)


## Gidiş: rayda, kapı açılırken ve ışığın önünde.
func _b4_gidis(x: float) -> void:
	await _b4([&"K", &"K", &"CT", &"ST", &"DE", &"DW"], 5)
	o.yuva_yok = true
	o._yuva_ciz()
	o.arac.asama = 3
	o.arac.odenen = 3
	o.arac.kart = true
	o.arac.yolcular.assign([&"silah", &"cekic", &"bos"])
	o.yola_cik()
	await _bekle(1.3)
	o.arac.position.x = x


func s_b4_gidis_ray() -> void:
	await _b4_gidis(150.0)
	await _bekle(0.6)


func s_b4_gidis_kapi() -> void:
	await _b4_gidis(-1400.0)
	for kare in [1, 3, 5]:                                  # kilit yeşile döner, aralanır, açılır
		while o._gecit.frame < kare:
			await get_tree().process_frame
		await _cek("b4_gidis_kapi_%d" % kare)


func s_b4_gidis_isik() -> void:
	await _b4_gidis(-1740.0)
	while o.arac.position.x > -2025.0:
		await get_tree().process_frame


func s_b4_onarim() -> void:
	await _b4([&"K", &"K", &"CT", &"ST"], 3)
	_lider(500.0, 9)
	o.arac.asama = 1
	o.arac.odenen = 2
	o.arac.siradaki()
	await _bekle(4.0)


func s_b4_kamp() -> void:
	await _b4([], 1)
	_lider(-60.0, 6, -1)
	await _bekle(1.0)


func s_b4_kulube() -> void:
	await _b4([&"K", &"CT"], 2)
	_lider(20.0, 6)
	await _bekle(1.0)


# --- 5. bölge ---

func _b5(yapilar: Array, gun := 3, pano := 0) -> void:
	_yeni(5)
	await _bekle(0.2)
	o.ece.soylenen.append_array([&"acilis", &"vardik"])
	o.arac.atla()
	await _bekle(1.6)
	o.gun = gun
	o.t = 20.0
	_kur(yapilar)
	for i in pano:
		o.tesis.panolar[i].takili = true
	if pano == 3:
		o.tesis.takilan_gun = gun - 1
	for p in o.tesis.panolar:
		p.tazele()


const B5_HEPSI: Array[StringName] = [&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"DE", &"DW", &"KE", &"PR", &"RE"]


func s_b5_varis() -> void:
	_yeni(5)
	await _bekle(3.0)


func s_b5_kamyon() -> void:
	await _b5([], 1)
	_lider(-860.0, 4)
	await _bekle(1.0)


func s_b5_ev() -> void:
	await _b5([&"K"], 1)
	_lider(-120.0, 8)
	await _bekle(1.0)


func s_b5_jenerator() -> void:
	await _b5([&"K"], 2)
	_lider(-186.0, 12)
	o.jenerator.isik = 0
	await _bekle(1.0)
	await _cek("b5_besle_0")
	_ode(true)
	while o.jenerator.isik < 1:
		await get_tree().process_frame
	await _bekle(0.12)
	await _cek("b5_besle_1")
	await _bekle(0.3)
	await _cek("b5_besle_2")
	await _bekle(0.5)
	await _cek("b5_besle_3")
	await _bekle(1.9)
	_ode(false)
	await _bekle(1.0)


## Sabah lambalar evden dışa doğru yanar.
func s_b5_sabah() -> void:
	await _b5(B5_HEPSI, 3, 1)
	_lider(250.0, 9)
	_gece(3, 60.0)
	await _bekle(0.3)
	o.zombiler.clear()
	o._sabah()
	for i in 4:
		await _bekle([0.4, 0.7, 0.5, 0.6][i])
		await _cek("b5_sabah_%d" % i)
	await _bekle(1.5)


func s_b5_makara() -> void:
	await _b5([&"K", &"K"], 3, 1)
	_lider(730.0, 9)
	await _bekle(1.5)


func s_b5_hucre() -> void:
	await _b5([&"K", &"K"], 4, 1)
	_lider(-1370.0, 14, -1)
	await _bekle(1.0)


func s_b5_dolap() -> void:
	await _b5([&"K", &"K"], 6, 3)
	_lider(1540.0, 9)
	await _bekle(2.5)


func s_b5_direk() -> void:
	await _b5(B5_HEPSI, 6, 3)
	_lider(92.0, 20)
	await _bekle(1.5)


func s_b5_kapi() -> void:
	await _b5(B5_HEPSI, 6, 3)
	_lider(2130.0, 20)
	await _bekle(1.5)


## Akşam uçlardan eve doğru söner: evde ve uzakta.
func s_b5_aksam() -> void:
	await _b5(B5_HEPSI, 3, 1)
	for v: Array in [[Kisi.CEKIC, 60.0, 1], [Kisi.SILAH, 340.0, 1], [Kisi.SILAH, 360.0, 1]]:
		_kisi(v[0], v[1], v[2])
	for k: Array in [[250.0, 60.0], [250.0, 10.0], [250.0, 7.0], [250.0, 4.0], [250.0, 1.2], [1000.0, 60.0], [1000.0, 18.0], [1000.0, 14.0]]:
		_lider(k[0], 9)
		o.t = o.gunduz() - k[1] - 1.0
		await _bekle(1.0)
		await _cek("b5_aksam_%d_%02d" % [k[0], k[1]])


## Yayına ve kapıya öderken: ötekinin ışığı söner, tavan kısılır.
func s_b5_odeme() -> void:
	await _b5(B5_HEPSI, 6, 3)
	o.ece.soylenen.append_array([&"yayin", &"kapida", &"dolap", &"guc"])
	for x: float in [2130.0, 92.0]:
		_lider(x, 20)
		await _bekle(1.0)
		_ode(true)
		await _bekle(6.5)
		await _cek("b5_odeme_%s" % ("direk" if x < 1000.0 else "kapi"))
		_ode(false)
		await _bekle(2.0)


## Dört boyu yan yana, sonra karanlıkta yaralı, kapanırken, çekilirken.
func s_b5_boylar() -> void:
	await _b5_gece(2, 30.0)
	_lider(700.0, 9)
	for i in 4:
		var z := o.zombi_yap(560.0 + 100.0 * i, &"denek")
		z.boyla(i)
		z.tam = 20
		z.can = [20, 14, 8, 1][i]
		z.set_physics_process(false)
		z.bak(-1)
	for i in 30:
		for z in o.zombiler:
			z._yarasi(0.05)
			z._goz.queue_redraw()
	await _bekle(0.3)


func s_b5_karanlik() -> void:
	await _b5_gece(4, 23.0)
	o.projektor.yan = 1
	_lider(-330.0, 9, -1)
	o.denek_gelis = 1
	o._denek_gelir(-1)
	var z: Zombi = o.zombiler[-1]
	z.position.x = -650.0
	await _bekle(1.5)
	await _cek("b5_karanlik_1")
	for i in 14:
		z.vuruldu(null)
	await _bekle(0.1)
	await _cek("b5_karanlik_2")
	await _bekle(2.0)
	await _cek("b5_karanlik_3")
	while z.can > 0:
		z.vuruldu(null)
	await _bekle(1.6)
	await _cek("b5_karanlik_4")
	await _bekle(1.6)


func _b5_gece(g: int, sn: float) -> void:
	await _b5(B5_HEPSI, g, 1)
	for v: Array in [[Kisi.CEKIC, 60.0, 1], [Kisi.SILAH, -370.0, -1], [Kisi.SILAH, 340.0, 1], [Kisi.SILAH, 360.0, 1]]:
		_kisi(v[0], v[1], v[2])
	_gece(g, sn)


func s_b5_denek() -> void:
	await _b5_gece(2, 30.0)
	_lider(330.0, 9)
	o._denek_gelir(1)
	o.zombiler[-1].position.x = 560.0
	o.zombi_yap(520.0, &"yuruyen")
	await _bekle(2.0)


func s_b5_son_gece() -> void:
	await _b5(B5_HEPSI, 6, 3)
	for v: Array in [[Kisi.CEKIC, 60.0, 1], [Kisi.SILAH, -370.0, -1], [Kisi.SILAH, 340.0, 1], [Kisi.SILAH, 360.0, 1]]:
		_kisi(v[0], v[1], v[2])
	o.tesis.secilen = &"yayin"
	_gece(6, 43.5)
	_lider(180.0, 9)
	o.zombiler.map(func(z: Zombi) -> void: z.queue_free())
	o.zombiler.clear()
	for x: float in [560.0, 610.0, 500.0]:
		o.zombi_yap(x, &"yuruyen")
	await _bekle(2.2)


func s_b5_yayin_bitti() -> void:
	await _b5(B5_HEPSI, 6, 3)
	for v: Array in [[Kisi.CEKIC, 60.0, 1], [Kisi.SILAH, -370.0, -1], [Kisi.SILAH, 340.0, 1]]:
		_kisi(v[0], v[1], v[2])
	o.tesis.secilen = &"yayin"
	_gece(6, 134.9)
	_lider(180.0, 9)
	for x: float in [330.0, 480.0, 560.0]:
		o.zombi_yap(x, &"yuruyen")
	o._denek_gelir(1)
	o.zombiler[-1].position.x = 430.0
	for i in 3:
		await _bekle(0.8)
		await _cek("b5_yayildi_%d" % i)
	while o.tesis._sise == 0.0:
		await get_tree().process_frame
	await _bekle(0.8)
	await _cek("b5_yayildi_3")
	await _bekle(2.4)


func s_b5_oteki_son() -> void:
	await _b5(B5_HEPSI, 6, 3)
	o.sonlar.append(&"yayin")
	_lider(60.0, 20)
	await _bekle(1.5)


func s_b5_kapi_sonu() -> void:
	await _b5(B5_HEPSI, 6, 3)
	for r: StringName in [Kisi.CEKIC, Kisi.SILAH, Kisi.SILAH]:
		_kisi(r, 60.0)
	o.kisiler[-1]._kuleye(true)
	_lider(2130.0, 20)
	await _bekle(0.1)
	await _cek("b5_kapi_sonu_0")
	o.tesis._kapi_odendi()
	await _bekle(0.05)
	await _cek("b5_kapi_sonu_00")
	await _bekle(3.5)
	await _cek("b5_kapi_sonu_1")
	await _bekle(1.4)
	await _cek("b5_kapi_sonu_2")
	await _bekle(2.0)
	await _cek("b5_kapi_sonu_3")
	while not o.tesis._kapaniyor:
		await get_tree().process_frame
	await _bekle(0.7)
	await _cek("b5_kapi_sonu_4")
	while o.tesis._kapandi < 1.6:
		await get_tree().process_frame
	await _cek("b5_kapi_sonu_5")
	while o.tesis._kapandi < 20.0:
		await get_tree().process_frame
	await _bekle(1.0)


func _b5_son(ne: String) -> void:
	ana._son({son = ne, soz = "Ateş yakmışlar." if ne == "yayin" else "Ateşi söndürmezler, değil mi?", gelenler = ["leyla", "kemal", "selim"], kisiler = [["silah", false], ["cekic", false], ["silah", true]]})
	o = ana.oyun
	ana.arayuz._perde.visible = false
	await _bekle(10.6)


func s_b5_son_yayin() -> void:
	await _b5_son("yayin")


func s_b5_son_kapi() -> void:
	await _b5_son("kapi")


func s_b5_emek() -> void:
	await _b5_son("yayin")
	await _bekle(6.0)
	await _cek("b5_emek")
	ana.arayuz.secenek(&"lisans").pressed.emit()
	await _bekle(0.8)
