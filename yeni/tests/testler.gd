extends Node
## Birim testleri: her `test_` işlevi yeni bir dünyada çalışır. Çıkış kodu başarısız denetim sayısıdır.
## Kullanım: godot --headless --fixed-fps 60 --path yeni res://tests/testler.tscn [-- süzgeç]

var o: Oyun
var girdi: Girdi
var _hata := 0
var _denetim := 0
var _ad := ""


func _ready() -> void:
	Kayit.yol = "user://test_kayit.json"
	Ses.ayar_yolu = "user://test_ayar.cfg"
	var suz := OS.get_cmdline_user_args()
	for m in get_method_list():
		_ad = m.name
		if not _ad.begins_with("test_") or (not suz.is_empty() and not _ad.contains(suz[0])):
			continue
		_dunya()
		await call(_ad)
		o.queue_free()
		await get_tree().process_frame
	Kayit.sil()
	print("%d denetim, %d hata" % [_denetim, _hata])
	get_tree().quit(mini(_hata, 1))


func _dunya() -> void:
	o = Oyun.new()
	o.zar.seed = 7
	girdi = Girdi.new()
	girdi.acik = true
	o.girdi = girdi
	o.add_child(girdi)
	add_child(o)
	o.yeni()
	o.kamera_atla()


func dogru(k: bool, ne: String) -> void:
	_denetim += 1
	if not k:
		_hata += 1
		print("HATA %s: %s" % [_ad, ne])


func esit(a: Variant, b: Variant, ne: String) -> void:
	dogru(a == b, "%s (beklenen %s, bulunan %s)" % [ne, b, a])


func bekle(sn: float) -> void:
	for i in roundi(sn * 60.0):
		await get_tree().physics_frame


## `kosul` sağlanana ya da süre dolana kadar oynatır.
func olana_dek(kosul: Callable, sn: float) -> bool:
	for i in roundi(sn * 60.0):
		if kosul.call():
			return true
		await get_tree().physics_frame
	return kosul.call()


func bas(yer: Vector2, basili: bool, parmak := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = parmak
	e.position = get_window().get_final_transform() * yer
	e.pressed = basili
	Input.parse_input_event(e)


func ode(x: float, canta: int) -> void:
	o.lider.position.x = x
	o.lider.canta = canta
	bas(girdi.ode_yeri, true, 1)


func kur(adlar: Array) -> void:
	for a: StringName in adlar:
		var y := o.yapilar[a]
		y.seviye += 1
		if y.duvar_mi():
			y.can = o.A.duvar_can[a]
		y.tazele()


func kisi(r: StringName, x := 0.0) -> Kisi:
	return o._kisi_yap(x, r)


# --- Kontrol ve ödeme ---

func test_dokunma_yurutur_ve_kosturur() -> void:
	bas(Vector2(600, 100), true)
	await bekle(0.5)
	dogru(girdi.yon == 1 and not girdi.kos, "sağ yarı sağa yürütür")
	dogru(absf(o.lider.position.x - (o.A.baslangic_x + 50.0)) < 6.0, "yürüme hızı")
	bas(Vector2(600, 100), false)
	await bekle(0.6)
	esit(girdi.yon, 0, "bırakınca durur")
	for b: bool in [true, false, true]:
		bas(Vector2(40, 100), b)
		await bekle(0.05)
	await bekle(0.1)
	dogru(girdi.yon == -1 and girdi.kos, "çift dokunuş koşturur")
	await bekle(5.0)
	dogru(not girdi.kos, "soluk bitince yürür")
	bas(Vector2(40, 100), false)


func test_odeme_yuva_doldurur() -> void:
	ode(0.0, 5)
	dogru(await olana_dek(func() -> bool: return o.yapilar[&"K"].kalan > 0.0, 3.0), "karargâh ödendi")
	esit(o.lider.canta, 2, "bedel kadar düştü")
	await bekle(1.0)
	esit(o.lider.canta, 2, "basılı kalsa da yeni ödeme başlamaz")
	bas(girdi.ode_yeri, false, 1)
	dogru(await olana_dek(func() -> bool: return o.yapilar[&"K"].seviye == 1, 20.0), "iki köylü eliyle kurar")


func test_eksik_odeme_geri_doner() -> void:
	o.hurdalar.map(func(h: Hurda) -> void: h.position.x = -2000.0)
	ode(0.0, 2)
	await bekle(1.5)
	esit(o.yapilar[&"K"].odeme.dolu, 2, "iki yuva doldu")
	bas(girdi.ode_yeri, false, 1)
	await bekle(0.2)
	esit(o.yapilar[&"K"].odeme.dolu, 0, "bırakınca boşaldı")
	dogru(await olana_dek(func() -> bool: return o.lider.canta == 2, 4.0), "hurda geri toplandı")


func test_canta_tasmaz() -> void:
	o.lider.position.x = -1200.0
	o.lider.canta = o.A.canta - 1
	o.dusur(-1200.0, 4, 0.0, -20.0)
	await bekle(3.0)
	esit(o.lider.canta, o.A.canta, "çanta sınırı")
	esit(o.hurdalar.size(), o.A.yol_hurdasi.size() + 3, "fazlası yerde")


# --- Zincir ---

func test_zincir_sirayla_acilir() -> void:
	var acik := func(ad: StringName) -> bool: return o.yapi_acik(o.yapilar[ad])
	dogru(acik.call(&"K") and not acik.call(&"CT") and not acik.call(&"DE"), "başta yalnız karargâh")
	kur([&"K"])
	dogru(acik.call(&"CT") and acik.call(&"ST") and not acik.call(&"K"), "karargâh iki tezgâhı açar")
	kur([&"CT", &"ST"])
	dogru(not acik.call(&"DE"), "çekiçli yokken duvar kapalı")
	kisi(Kisi.CEKIC)
	dogru(acik.call(&"DE") and acik.call(&"DW") and not acik.call(&"K"), "çekiçli duvarı açar")
	kur([&"DE"])
	dogru(acik.call(&"K") and not acik.call(&"KE"), "duvar ikinci karargâhı açar")
	kur([&"K"])
	dogru(acik.call(&"KE") and acik.call(&"AE1") and not acik.call(&"XE"), "kule ve ağaç")
	kur([&"AE1", &"AE2"])
	dogru(acik.call(&"XE") and not acik.call(&"XW"), "ağaçsız yan dış duvarı açar")


func test_koylu_aleti_kendisi_alir() -> void:
	kur([&"K", &"CT"])
	ode(140.0, 2)
	dogru(await olana_dek(func() -> bool: return o.rol_var(Kisi.CEKIC), 12.0), "aletsiz köylü çekiçli oldu")
	esit(o.yapilar[&"CT"].raf, 0, "raf boşaldı")
	esit(o.rol_sayisi(Kisi.BOS), 1, "yalnız biri aldı")


func test_alet_kisi_kadar_satilir() -> void:
	kur([&"K", &"CT"])
	o.yapilar[&"CT"].raf = 2
	dogru(not o.yapi_acik(o.yapilar[&"CT"]), "alacak kimse yoksa satılmaz")


func test_basibos_katilir() -> void:
	ode(1074.0, 1)
	dogru(await olana_dek(func() -> bool: return o.koylu_sayisi() == 3, 2.0), "başıboş katıldı")
	o.lider.position.x = -800.0
	dogru(await olana_dek(func() -> bool: return absf(o.kisiler[2].position.x) < 200.0, 20.0), "yerleşime yürüdü")


func test_enkaz_sokulur() -> void:
	kur([&"K"])
	var k := kisi(Kisi.CEKIC, -780.0)
	ode(-800.0, 1)
	dogru(await olana_dek(func() -> bool: return o.enkazlar[0].katman == 2, 15.0), "bir katman söküldü")
	bas(girdi.ode_yeri, false, 1)
	dogru(await olana_dek(func() -> bool: return o.lider.canta == o.A.enkaz_verir and k.cep == 0, 6.0), "çekiçli hurdayı lidere verdi")


# --- Gece ve zombi ---

func test_lider_yalniz_dururken_ates_eder() -> void:
	var z := o.zombi_yap(-700.0, &"yuruyen")
	z.set_physics_process(false)
	z.can = 99
	bas(Vector2(40, 100), true)
	await bekle(1.0)
	esit(o.lider.mermi, o.A.mermi, "yürürken ateş yok")
	bas(Vector2(40, 100), false)
	o.lider.position.x = -800.0
	await bekle(2.5)
	dogru(o.lider.mermi < o.A.mermi, "durunca ateş")


func test_mermi_karargahta_dolar() -> void:
	o.lider.mermi = 0
	o.lider.position.x = -1200.0
	await bekle(1.0)
	esit(o.lider.mermi, 0, "uzakta dolmaz")
	o.lider.position.x = 0.0
	await bekle(o.A.mermi_dolma + 0.3)
	esit(o.lider.mermi, o.A.mermi, "karargâhta doldu")


func test_vurulunca_sacilir_sonra_duser() -> void:
	o.lider.position.x = -1200.0
	o.lider.canta = 7
	o.lider.vurul(-1)
	esit(o.lider.canta, 2, "beş hurda saçıldı")
	o.lider.vurul(-1)
	esit(o.lider.canta, 2, "hemen ikinci vuruş sayılmaz")
	o.lider.canta = 0
	o.lider._dokunulmaz = 0.0
	o.lider.vurul(-1)
	dogru(not o.lider.ayakta(), "boş çantayla düştü")
	await bekle(o.A.kalkma + 0.2)
	dogru(o.lider.ayakta() and absf(o.lider.position.x) < 1.0, "karargâhta kalktı")


func test_vurulan_kisi_aletini_dusurur() -> void:
	var k := kisi(Kisi.SILAH, 600.0)
	k.cep = 2
	k.vurul()
	dogru(k.rol == Kisi.BASIBOS and o.aletler.size() == 1 and k.cep == 0, "başıboş oldu, tüfek yerde")
	dogru(await olana_dek(func() -> bool: return k.oturuyor, 15.0), "kampa kaçıp oturdu")
	dogru(await olana_dek(func() -> bool: return o.rol_var(Kisi.SILAH), 20.0), "yerdeki tüfeği başkası aldı")


func test_ilk_gece() -> void:
	esit(o._dalga_sec().size(), 1, "savunmasıza tek zombi")
	kisi(Kisi.SILAH)
	esit(o._dalga_sec().size(), 2, "savunmalıya iki zombi")


func test_gece_ve_gun_dogumu() -> void:
	o.lider.position.x = 0.0
	o.t = o.A.gun_uzunlugu(1)
	await bekle(0.1)
	dogru(o.gece, "gece başladı")
	dogru(await olana_dek(func() -> bool: return not o.zombiler.filter(func(z: Zombi) -> bool: return z.gececi()).is_empty(), 6.0), "zombi geldi")
	o.t = o.A.gece_uzunlugu(1)
	await bekle(0.1)
	dogru(not o.gece and o.gun == 2, "gün doğdu")
	dogru(o.zombiler.all(func(z: Zombi) -> bool: return z.kaciyor or not z.gececi()), "zombiler kaçıyor")


func test_erken_tan() -> void:
	kisi(Kisi.SILAH)
	o._gece_basla()
	o._dalga = o._dalga_listesi.size()
	o.t = 50.0
	await bekle(o.A.erken_tan + 0.3)
	dogru(not o.gece, "son zombiden sonra erken sabah")


func test_duvar_tutar_ve_yikilir() -> void:
	kur([&"K", &"CT", &"DE"])
	o.lider.position.x = -800.0
	var d := o.yapilar[&"DE"]
	d.can = 2
	o.gece = true
	o._dalga_listesi = [[999, 1, &"yuruyen"]]
	o.zombi_yap(310.0, &"yuruyen")
	dogru(await olana_dek(func() -> bool: return d.seviye == 0, 6.0), "duvar yıkıldı")
	dogru(await olana_dek(func() -> bool: return o.yapilar[&"K"].can < o.A.karargah_can[1], 15.0), "sıra karargâha geldi")


func test_karargah_yikilinca_biter() -> void:
	var son := [false]
	o.kaybedildi.connect(func() -> void: son[0] = true)
	o.yapilar[&"K"].can = 1
	o.yapilar[&"K"].vurul()
	dogru(son[0] and o.bitti, "oyun bitti")
	await bekle(2.2)
	dogru(o.manzara.yanik == 0.0 and not o._ates.visible, "ışıklar söndü")


func test_silahli_avlanir() -> void:
	kur([&"K", &"CT", &"ST"])
	o.lider.position.x = -800.0
	var k := kisi(Kisi.SILAH, 300.0)
	o.zombi_yap(700.0, &"gezen")
	dogru(await olana_dek(func() -> bool: return k.cep == 2, 25.0), "gezeni vurup hurdasını aldı")


func test_koylu_gece_iceride() -> void:
	kur([&"K"])
	o._gece_basla()
	await bekle(4.0)
	dogru(o.kisiler.slice(0, 2).all(func(k: Kisi) -> bool: return k.icerde), "köylüler karargâhta")
	o._sabah()
	await bekle(0.2)
	dogru(o.kisiler.slice(0, 2).all(func(k: Kisi) -> bool: return not k.icerde), "sabah çıktılar")


func test_duranlar_ust_uste_binmez() -> void:
	kur([&"K"])
	o.lider.position.x = -800.0
	for i in 3:
		kisi(Kisi.CEKIC, 700.0).oynat(&"idle")
	o._dagit()
	var yer: Array = o.kisiler.filter(func(k: Kisi) -> bool: return k.position.x == 700.0).map(func(k: Kisi) -> float: return k.position.x + k.kayma)
	esit(yer.size(), 3, "üç kişi aynı yerde")
	yer.sort()
	for i in yer.size() - 1:
		dogru(yer[i + 1] - yer[i] >= 15.0, "aralandı: %.1f" % (yer[i + 1] - yer[i]))


func test_yikilan_duvarin_kirigi_kalir() -> void:
	kur([&"K", &"CT", &"DE"])
	var d := o.yapilar[&"DE"]
	d.can = 1
	d.vurul()
	dogru(d.seviye == 0 and d.yikik and d._ana.visible, "kırık duvar görünür")


# --- Ece, sabah, kapanış, kayıt ---

func test_ece_yol_gosterir() -> void:
	await bekle(1.0)
	dogru(o.ece.soylenen == [&"acilis"], "ilk söz")
	var x := o.ece.position.x
	await bekle(6.0)
	dogru(o.ece.position.x > x and o.ece.position.x - o.lider.position.x < 235.0, "önden yürüdü, lideri bekledi")


## Ece'nin arkasında duran oyuncu, her adımda ödenecek yerin yuvalarını görür.
func test_ece_yaninda_yuva_cikar() -> void:
	o.kisiler.map(func(k: Kisi) -> void: k.set_physics_process(false))
	o.ece.set_physics_process(false)
	for a: Array in [[&"iskele", -700.0, &"K1"], [&"cekic_yeri", 26.0, &"CT"], [&"kamp", 166.0, &"kisi"], [&"cekic", 1150.0, &"cekic"], [&"enkaz", 114.0, &"enkaz"], [&"duvar", -826.0, &"DE"]]:
		if a[0] == &"cekic_yeri":
			kur([&"K"])
		elif a[0] == &"cekic":
			kur([&"CT"])
		elif a[0] == &"enkaz":
			kisi(Kisi.CEKIC, -300.0).set_physics_process(false)
		o.ece.position.x = a[1]
		o.ece.sira = Ece.ADIMLAR.find(a[0])
		var x := o.ece._hedef()
		for geri: float in [6.0, 20.0, 30.0]:
			o.lider.position.x = x - geri * signf(x - float(a[1]))
			await bekle(0.3)
			var h := o.lider.odeme_hedefi()
			dogru(h != null and h.ad == a[2], "%s, %d px geride" % [a[0], geri])


func test_uzaktan_aksam_sozu_telsizden() -> void:
	var kimden: Array[Node2D] = []
	o.konus.connect(func(_s: String, kim: Node2D, _t: bool) -> void: kimden.append(kim))
	o.ece.soylenen.append(&"acilis")
	o.ece.position.x = -152.0
	o.lider.position.x = -1500.0
	o.kamera_atla()
	o.t = o.A.gun_uzunlugu(1) - o.A.alaca
	await bekle(0.3)
	dogru(kimden == [o.lider], "uzaktayken söz liderin yanında çıkar")


func test_ece_dolu_cantaya_kampi_gosterir() -> void:
	o.gun = 2
	o.t = 10.0
	o.ece.position.x = Ece.OCAK
	o.lider.position.x = 0.0
	o.lider.canta = 14
	await bekle(2.0)
	dogru(absf(o.ece.position.x - Ece.OCAK) > 80.0, "kampa doğru yürüdü")


func test_ic_duvar_guclenir() -> void:
	kur([&"K", &"CT", &"ST", &"DE", &"K"])
	kisi(Kisi.CEKIC, 260.0)
	var d := o.yapilar[&"DE"]
	ode(280.0, 6)
	dogru(await olana_dek(func() -> bool: return d.seviye == 2, 30.0), "ikinci ödeme duvarı güçlendirdi")
	esit(d.can, o.A.duvar_can[&"DE2"], "dayanımı arttı")
	dogru(not o.yapi_acik(d), "üçüncüsü yok")
	d.seviye = 1
	d.can = 1
	d.kalan = o.A.is_yuku[&"DE2"]
	d.vurul()
	dogru(d.seviye == 0 and d.kalan <= o.A.is_yuku[&"DE"], "yarım güçlendirme yıkılınca yeniden yapıma döner")


func test_kalabalikta_goz_bedenle_kayar() -> void:
	o.gece = true
	o._dalga_listesi = [[999, 1, &"yuruyen"]]
	for i in 4:
		o.zombi_yap(700.0, &"yuruyen")
	await bekle(1.5)
	dogru(o.zombiler.any(func(z: Zombi) -> bool: return absf(z.cizim.position.x) > 10.0), "çizimler aralandı")
	dogru(o.zombiler.all(func(z: Zombi) -> bool: return is_equal_approx(z._goz.position.x, z.cizim.position.x)), "göz bedenle birlikte")


func test_dusukken_kaydedilen_karargahta_kalkar() -> void:
	o.lider.position.x = 930.0
	o.lider.vurul(1)
	esit(o.durum().lider.x, 0.0, "kayıtta karargâhta")


func test_sozler_kisa() -> void:
	dogru(Ece.SOZ.size() <= 6, "en çok altı söz")
	for s: String in Ece.SOZ.values():
		dogru(s.length() <= 36, "kısa söz: " + s)


func test_sabah_geliri_ve_yeni_gelen() -> void:
	for k in o.kisiler.duplicate():
		o.kisiler.erase(k)
		k.queue_free()
	o.hurdalar.map(func(h: Hurda) -> void: h.position.x = 0.0)
	o.lider.position.x = -1500.0
	var once := o.hurdalar.size()
	o._gece_basla()
	o._sabah()
	esit(o.hurdalar.size() - once, o.A.sabah_geliri[0] + o.A.gunluk_hurda, "sabah hurdası")
	esit(o.koylu_sayisi(), 1, "kimse yokken biri kendiliğinden gelir")
	esit(o.rol_sayisi(Kisi.BASIBOS), 1, "kampa bir başıboş geldi")


func test_kapanis_ve_devam() -> void:
	var bitis := [false]
	o.kapandi.connect(func() -> void: bitis[0] = true)
	o.gun = o.A.dilim_gunu
	o._gece_basla()
	o._sabah()
	dogru(o.lider.odeme_hedefi() == null, "kapanışta yuva görünmez")
	var kayit: Dictionary = JSON.parse_string(JSON.stringify(o.durum(), "", false, true))
	dogru(await olana_dek(func() -> bool: return bitis[0], 16.0), "kapanış bitti")
	dogru(o.ece.soylenen.has(&"kapanis"), "son söz")
	await bekle(200.0)
	o.burada_kal()
	await bekle(1.0)
	dogru(not o.gece and o.t < 8.0, "menüde beklemek günü yemez")
	dogru(o.durum().kapanis, "kapanış bir kez oynar")
	esit(o.A.dalga(9).size(), o.A.dalgalar[-1].size(), "sonraki geceler son dalgayı kullanır")
	o.queue_free()
	o = Oyun.new()
	add_child(o)
	o.yukle(kayit)
	bitis[0] = false
	o.kapandi.connect(func() -> void: bitis[0] = true)
	dogru(o.kapanista and await olana_dek(func() -> bool: return bitis[0], 16.0), "kapanışta kapatılan oyun kapanışı yeniden gösterir")


func test_kayit_gidis_donus() -> void:
	kur([&"K", &"CT", &"ST", &"DE"])
	o.yapilar[&"DE"].can = 11
	o.yapilar[&"ST"].raf = 1
	kisi(Kisi.CEKIC, 50.0).cep = 3
	o.zombi_yap(700.0, &"gezen")
	o.alet_dusur(400.0, Kisi.SILAH)
	o.enkazlar[0].katman = 1
	o.sandiklar[0].hurda = 0
	o.lider.canta = 9
	o.gun = 2
	o.t = 33.0
	Kayit.yaz(o.durum())
	var d := Kayit.oku()
	dogru(not d.is_empty(), "kayıt okunur")
	var once := JSON.stringify(o.durum())
	o.queue_free()
	o = Oyun.new()
	add_child(o)
	o.yukle(d)
	esit(JSON.stringify(o.durum()), once, "kayıt aynı dünyayı kurar")
	Kayit.sil()
	dogru(not Kayit.var_mi(), "silinen kayıt yok")


func test_harita_bosluklari() -> void:
	var yerler: Array = [o.A.arac_x, o.A.yuva_x, 0.0] + o.A.enkaz.keys() + o.A.kamp.keys()
	yerler.sort()
	for i in yerler.size() - 1:
		dogru(yerler[i + 1] - yerler[i] >= 700.0, "ilgi noktaları arası en az 700 px: %s" % yerler[i])


## Açılış, duraklat, çıkış, devam ve kaybetme: hepsi gerçek düğmelerden geçer.
func test_menuler() -> void:
	var a := Ana.new()
	a.tohum = 3
	add_child(a)
	await bekle(0.2)
	dogru(a.oyun.vitrin and a.arayuz.secenek(&"devam") == null, "kayıt yokken yalnız Yeni")
	a.arayuz.secenek(&"yeni").pressed.emit()
	await bekle(0.8)
	dogru(not a.oyun.vitrin and a.girdi.acik and a.arayuz._perde.color.a < 0.05, "oyun açıldı, perde kalktı")
	a.oyun.lider.canta = 6
	bas(a.girdi.dur_yeri, true, 2)
	bas(a.girdi.dur_yeri, false, 2)
	await bekle(0.8)
	dogru(get_tree().paused and a.arayuz._perde.color.a > 0.5, "duraklatıldı, perde indi")
	a.notification(NOTIFICATION_APPLICATION_PAUSED)
	dogru(get_tree().paused, "duraklıyken arka plana atılınca duraklı kalır")
	a.arayuz.secenek(&"surdur").pressed.emit()
	await bekle(0.1)
	dogru(not get_tree().paused and a.girdi.acik, "sürdü")
	a.oyun.lider.position.x = -1200.0                       # ödenecek yer yok: köşe de yürütür
	await bekle(0.1)
	bas(a.girdi.ode_yeri, true, 1)
	await bekle(0.2)
	dogru(a.girdi.yon == 1 and not a.girdi.ode, "boş düğmenin yeri sağa yürütür")
	a.oyun.lider.position.x = -800.0
	a.oyun.kisiler[0].rol_ver(Kisi.CEKIC)
	a.oyun.yapilar[&"K"].seviye = 1
	await bekle(0.2)
	dogru(a.girdi.yon == 1 and not a.girdi.ode, "yürüyen parmak yuvanın önünde ödemeye dönmez")
	bas(a.girdi.ode_yeri, false, 1)
	a.oyun.lider.canta = 6
	a.notification(NOTIFICATION_APPLICATION_PAUSED)
	dogru(get_tree().paused, "arka plana atılınca duraklar")
	Ses.sustur(true)
	Ses.kapali = false
	Ses.ayar_oku()
	dogru(Ses.kapali, "ses seçimi dosyada kalır")
	Ses.sustur(false)
	a.arayuz.secenek(&"cikis").pressed.emit()
	await bekle(0.1)
	a.arayuz.secenek(&"yeni").pressed.emit()
	dogru(Kayit.var_mi() and a.oyun.vitrin, "kayıt varken Yeni önce sorar")
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.1)
	esit(a.oyun.lider.canta, 6, "kaldığı yerden sürdü")
	a.oyun.yapilar[&"K"].can = 1
	a.oyun.yapilar[&"K"].vurul()
	dogru(not Kayit.var_mi(), "kaybedince kayıt silindi")
	await bekle(3.0)
	dogru(a.arayuz.secenek(&"yeni") != null and a.arayuz.secenek(&"devam") == null, "kaybedince tek seçenek Yeni")
	a.queue_free()
