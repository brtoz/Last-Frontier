extends Node
## Birim testleri: her `test_` işlevi yeni bir dünyada çalışır. Çıkış kodu başarısız denetim sayısıdır.
## Kullanım: godot --headless --fixed-fps 60 --path yeni res://tests/testler.tscn [-- süzgeç | parca=1/3]
## `parca=1/3`: testlerin üçte biri; check.sh parçaları yan yana koşar.

var o: Oyun
var girdi: Girdi
var _hata := 0
var _denetim := 0
var _ad := ""


func _ready() -> void:
	Kayit.yol = "user://test_kayit.json"
	Ses.ayar_yolu = "user://test_ayar.cfg"
	var suz := OS.get_cmdline_user_args()
	var parca: PackedStringArray = ["0", "1"]
	if not suz.is_empty() and suz[0].begins_with("parca="):
		parca = suz[0].trim_prefix("parca=").split("/")
		suz.clear()
		Kayit.yol = "user://test_kayit_%s.json" % parca[0]
		Ses.ayar_yolu = "user://test_ayar_%s.cfg" % parca[0]
	var sira := 0
	for m in get_method_list():
		_ad = m.name
		if not _ad.begins_with("test_") or (not suz.is_empty() and not _ad.contains(suz[0])):
			continue
		sira += 1
		if sira % int(parca[1]) != int(parca[0]) % int(parca[1]):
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


## Sık sesler açılışta çözülür: süre aynı, çalınan düz dalgadır.
func test_sik_sesler_cozulu() -> void:
	for ad in Ses.SIK:
		var w: AudioStreamWAV = Ses._acik[ad]
		dogru(absf(w.get_length() - (load(Ses.YOL % ad) as AudioStream).get_length()) < 0.02, "%s: süre aynı" % ad)
	dogru(o.ses.cal(&"step", 0.0).stream is AudioStreamWAV, "adım sesi çözülmüş hâlinden çalar")


# --- Kontrol ve ödeme ---

func test_dokunma_yurutur_ve_kosturur() -> void:
	bas(Vector2(600, 100), true)
	await bekle(0.5)
	dogru(girdi.yon == 1 and not girdi.kos, "sağ yarı sağa yürütür")
	dogru(absf(o.lider.position.x - (o.B.baslangic_x + 50.0)) < 6.0, "yürüme hızı")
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
	esit(o.hurdalar.size(), o.B.yol_hurdasi.size() + 3, "fazlası yerde")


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


## Test paketi: çanta hep dolu, ödedikçe ve vuruldukça yenilenir, yerdeki hurda yine toplanır. Asıl pakette kapalıdır.
func test_sinirsiz_canta() -> void:
	dogru(not Lider.sinirsiz, "asıl oyunda kapalı")
	Lider.sinirsiz = true
	o.lider.canta = 0
	await bekle(0.1)
	esit(o.lider.canta, o.A.canta, "çanta doldu")
	o.lider.vurul(-1)
	await bekle(3.0)
	esit(o.lider.canta, o.A.canta, "vurulunca yeniden doldu")
	dogru(o.lider.ayakta() and o.lider.yer_var(), "ayakta ve hurda alabiliyor")
	Lider.sinirsiz = false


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
	o.t = o.B.gun_uzunlugu(1)
	await bekle(0.1)
	dogru(o.gece, "gece başladı")
	dogru(await olana_dek(func() -> bool: return not o.zombiler.filter(func(z: Zombi) -> bool: return z.gececi()).is_empty(), 6.0), "zombi geldi")
	o.t = o.B.gece_uzunlugu(1)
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


func test_lidere_yer_acilir() -> void:
	kur([&"K"])
	o.lider.position.x = 700.0
	for i in 3:
		kisi(Kisi.CEKIC, 700.0).oynat(&"idle")
	o._dagit()
	esit(o.lider.kayma, 0.0, "duran lider yerinde kalır")
	dogru(o.kisiler.filter(func(k: Kisi) -> bool: return k.position.x == 700.0).all(func(k: Kisi) -> bool: return absf(k.kayma) >= 15.0), "yanındakiler yer açar")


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
		o.ece.sira = o.ece.adimlar.find(a[0])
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
	o.t = o.B.gun_uzunlugu(1) - o.A.alaca
	await bekle(0.3)
	dogru(kimden == [o.lider], "uzaktayken söz liderin yanında çıkar")


func test_ece_dolu_cantaya_kampi_gosterir() -> void:
	o.gun = 2
	o.t = 10.0
	o.ece.position.x = o.ece.ocak()
	o.lider.position.x = 0.0
	o.lider.canta = 14
	await bekle(2.0)
	dogru(absf(o.ece.position.x - o.ece.ocak()) > 80.0, "kampa doğru yürüdü")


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
	d.kalan = o.B.is_yuku[&"DE2"]
	d.vurul()
	dogru(d.seviye == 0 and d.kalan <= o.B.is_yuku[&"DE"], "yarım güçlendirme yıkılınca yeniden yapıma döner")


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
	dogru(o.B.sozler.size() <= 10, "bölge başına en çok on söz")
	for s: String in o.B.sozler.values():
		dogru(s.length() <= 42, "kısa söz: " + s)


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


# --- Baskın, yuva, araç, yolculuk ---

## Baskına hazır yerleşim: üç silahlı, bir çekiçli, direk; öğlen.
func _baskin_kur(silahli := 3) -> void:
	kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"FI"])
	for k: Kisi in o.kisiler.duplicate():
		o.kisiler.erase(k)
		k.queue_free()
	for z: Zombi in o.zombiler.duplicate():
		o.zombiler.erase(z)
		z.queue_free()
	for i in silahli:
		kisi(Kisi.SILAH, 60.0 + 10.0 * i)
	kisi(Kisi.CEKIC, 90.0)
	o.gun = 4
	o.t = 20.0
	o._gezen = 9


## Takımı ve arabayı `x`e taşır.
func _baskin_tasi(x: float) -> void:
	await olana_dek(func() -> bool: return o.baskin.evre == Baskin.YURU, 12.0)
	o.baskin.position.x = x
	o.lider.position.x = x - 20.0
	for k in o.kisiler:
		k.position.x = x - 24.0


func _dunyayi_yenile() -> void:
	Kayit.yaz(o.durum())
	var d := Kayit.oku()
	o.queue_free()
	o = Oyun.new()
	o.girdi = null
	add_child(o)
	o.yukle(d)


func test_direk_ne_zaman_cikar() -> void:
	var fi := o.yapilar[&"FI"]
	kur([&"K"])
	kisi(Kisi.CEKIC)
	dogru(not o.yapi_acik(fi), "direk karargâh 2'den önce çıkmaz")
	kur([&"K"])
	dogru(o.yapi_acik(fi), "karargâh 2 ve çekiçliyle direk çıkar")
	_baskin_kur(2)
	dogru(not o.yapi_acik(fi), "iki silahlıyla bayrak ödenmez")
	kisi(Kisi.SILAH)
	dogru(o.yapi_acik(fi), "üç silahlı ve çekiçliyle ödenir")
	o.t = o.B.gun_uzunlugu(4) - 60.0
	dogru(not o.yapi_acik(fi), "geç saatte baskına çıkılmaz")
	o.t = 20.0
	o.yuva_yok = true
	dogru(not o.yapi_acik(fi) and not o.baskin.fici_var(), "yuva yokken baskın da fıçı da yok")


func test_baskin_yuvayi_yikar() -> void:
	_baskin_kur(5)
	ode(o.yapilar[&"FI"].position.x, 5)
	dogru(await olana_dek(o.baskin.surer, 4.0), "bayrak ödenince baskın başlar")
	bas(girdi.ode_yeri, false, 1)
	esit(o.baskin.uyeler.size(), 5, "kulesi yokken herkes gider")
	await _baskin_tasi(2150.0)
	var akin := await olana_dek(o.akin_var, 12.0)
	dogru(akin, "yuva uyanınca batıdan akın gelir")
	dogru(await olana_dek(func() -> bool: return o.zombiler.any(func(z: Zombi) -> bool: return z.yuvadan), 4.0), "ağızdan zombi çıkar")
	dogru(o._goz_uyanik.visible and o._goz_uyanik.frame > 0, "içeride gözler yanar")
	dogru(o.baskin._bayrak.visible, "bayrak direkte")
	o.lider.canta = 3
	dogru(await olana_dek(func() -> bool:
		o.lider.position.x = o.baskin.position.x - 30.0
		if o.baskin.evre == Baskin.AGIZ and o.baskin.odeme.acik.call():
			bas(girdi.ode_yeri, true, 1)
		return o.baskin.evre == Baskin.FITIL, 60.0), "ağız boşalınca fitil ödenir")
	esit(o._goz_uyanik.frame, 0, "yuva boşalınca gözler söner")
	bas(girdi.ode_yeri, false, 1)
	o.lider.position.x = 2200.0
	dogru(await olana_dek(func() -> bool: return o.yuva_yok, 7.0), "fıçı patlar, yuva yok olur")
	dogru(not o.zombiler.any(func(z: Zombi) -> bool: return z.yuvadan or z.position.x > 2500.0), "yuvanın başında zombi kalmaz")
	dogru(o.hurdalar.filter(func(h: Hurda) -> bool: return h.position.x > 2300.0).size() >= o.A.yuva_odul, "yıkıntıdan hurda çıkar")
	dogru(o.kisiler.all(func(k: Kisi) -> bool: return k.yan == -1), "silahlılar batıya geçer")
	dogru(await olana_dek(func() -> bool: return not o.baskin.surer(), 60.0), "takım eve döner")
	dogru(o.baskin._bayrak.visible and o.manzara.agir == 0.0, "bayrak tepede kalır, hava açılır")
	o._sabah()
	dogru(not o.zombiler.any(func(z: Zombi) -> bool: return z.tur == &"bekci"), "bekçi bir daha doğmaz")
	dogru(o._dalga_sec().all(func(q: Array) -> bool: return q[1] < 0), "geceleri yalnız batıdan gelirler")


func test_baskinda_lider_duserse_donulur() -> void:
	_baskin_kur()
	o.baskin.basla()
	await _baskin_tasi(1500.0)
	o.lider.canta = 0
	o.lider.vurul(1)
	await bekle(0.2)
	esit(o.baskin.evre, Baskin.DONUS, "takım döner")
	dogru(await olana_dek(func() -> bool: return not o.baskin.surer(), 20.0), "eve varınca baskın biter")
	dogru(not o.baskin.hazir(), "aynı gün ikinci baskın yok")
	o.baskin.sabah()
	esit(o.baskin.position.x, o.yapilar[&"FI"].position.x, "fıçı sabah direğin dibinde")
	o.gun += 1
	o.t = 10.0
	dogru(o.baskin.hazir(), "ertesi gün yeniden çıkılır")


func test_baskinda_gece_basarsa_donulur() -> void:
	_baskin_kur()
	o.baskin.basla()
	await _baskin_tasi(1200.0)
	o._gece_basla()
	await bekle(0.2)
	esit(o.baskin.evre, Baskin.DONUS, "yoldayken gece basınca dönülür")


func test_iten_vurulursa_bir_silahli_iter() -> void:
	_baskin_kur()
	o.baskin.basla()
	await _baskin_tasi(1300.0)
	await bekle(0.1)
	esit(o.baskin.iten.rol, Kisi.CEKIC, "arabayı çekiçli iter")
	o.baskin.iten.vurul()
	await bekle(0.1)
	dogru(o.baskin.iten != null and o.baskin.iten.rol == Kisi.SILAH, "o düşünce bir silahlı iter")
	var x := o.baskin.position.x
	o.lider.position.x = x
	await bekle(3.0)
	dogru(o.baskin.position.x > x + 60.0, "araba yürümeye devam eder")


func test_lider_gelmezse_baskin_bekler_sonra_doner() -> void:
	_baskin_kur()
	o.baskin.basla()
	await _baskin_tasi(1000.0)
	o.lider.position.x = 300.0
	var x := o.baskin.position.x
	await bekle(2.0)
	dogru(absf(o.baskin.position.x - x) < 8.0, "lider gerideyken araba durur")
	await bekle(o.A.lider_bekle)
	esit(o.baskin.evre, Baskin.DONUS, "lider gelmezse takım döner")


func test_hurdasiz_fitil() -> void:
	_baskin_kur()
	o.baskin.basla()
	await _baskin_tasi(2632.0)
	o.lider.canta = 0
	o.baskin._cikan = 99
	dogru(await olana_dek(func() -> bool:
		o.lider.position.x = 2560.0
		o.lider.canta = 0
		return o.baskin.evre == Baskin.FITIL, o.A.fitil_kendi + 8.0), "liderin hurdası yoksa fitili bir silahlı yakar")


func test_cekicli_siniri() -> void:
	kur([&"K", &"CT"])
	for i in 3:
		kisi(Kisi.CEKIC)
	kisi(Kisi.BOS)
	dogru(not o.yapi_acik(o.yapilar[&"CT"]), "üç çekiçliden sonra çekiç satılmaz")


func test_gece_sayilari() -> void:
	var say := func(gun: int, yuva: bool, motor: bool) -> Vector2i:
		var d := o.B.dalga(gun, yuva, motor)
		return Vector2i(d.filter(func(q: Array) -> bool: return q[1] > 0).size(), d.filter(func(q: Array) -> bool: return q[1] < 0).size())
	esit(say.call(1, true, false), Vector2i(2, 0), "ilk gece iki zombi")
	esit(say.call(4, true, false), Vector2i(7, 6), "4. gece")
	esit(say.call(8, true, false), Vector2i(16, 15), "8. gece sertleşir")
	var y: Vector2i = say.call(4, false, false)
	esit(y, Vector2i(0, 9), "yuvasız 4. gece yalnız batıdan")
	dogru((say.call(4, false, true) as Vector2i).y > y.y, "çalışan motor geceye ekler")
	o.gun = 4
	o.baskin.olen = 3
	kisi(Kisi.SILAH)
	esit(o._dalga_sec().filter(func(q: Array) -> bool: return q[1] > 0).size(), 4, "gündüz ağızda ölenler o geceden düşer")


func test_kapi_dibine_gelen() -> void:
	o.gun = 3
	o._yeni_gelen()
	esit(o.kampta(o.B.kapi_dibi), 1, "az kişi varken kamptan biri kapının dışına gelir")
	for i in 5:
		kisi(Kisi.BOS)
	o._yeni_gelen()
	esit(o.kampta(o.B.kapi_dibi), 1, "yeterince kişi varsa kimse gelmez")


## Yuva boşaldı: fitilin yuvası uzaktan görünür, iten el eder; lider yakmazsa takım kendisi yakar.
func test_fitil_bekletmez() -> void:
	_baskin_kur(5)
	o.baskin.basla()
	await _baskin_tasi(2632.0)
	await olana_dek(func() -> bool: return o.baskin.evre == Baskin.AGIZ, 3.0)
	o.baskin._cikan = 99
	o.lider.position.x = 2430.0
	o.lider.canta = 15
	await bekle(6.0)
	dogru(o.baskin.odeme.uzaktan and o.baskin.odeme.modulate.a > 0.9, "yuva 200 px'ten görünür")
	dogru(o.baskin.iten.cizim.animation == &"el" and o.baskin.iten.yon == -1, "iten lidere dönüp el eder")
	dogru(o.lider.odeme_hedefi() == null, "200 px'ten ödenmez")
	o.lider.position.x = 2632.0 - 100.0
	await bekle(0.2)
	dogru(o.lider.odeme_hedefi() == o.baskin.odeme, "100 px'ten ödenir")
	o.lider.position.x = 2430.0
	dogru(await olana_dek(func() -> bool: return o.baskin.evre == Baskin.FITIL, o.A.fitil_sabir), "çanta doluyken de takım sonunda kendisi yakar")


func test_uzaktan_alarm() -> void:
	var ses := []
	o.olay.connect(func(ad: StringName, _n: StringName) -> void: ses.append(ad))
	o.lider.position.x = 300.0
	o.yapilar[&"K"].vurul()
	dogru(not ses.has(&"alarm"), "yakındaki lidere haber gerekmez")
	o.lider.position.x = 2400.0
	for i in 3:
		o.yapilar[&"K"].vurul()
	esit(ses.count(&"alarm"), 1, "uzaktaki lider demirin sesini bir kez duyar")


## Zombinin başında durduğu alet satışı kilitlemez; sabah araba onu geri getirir.
func test_yuvanin_onunde_kalan_alet() -> void:
	_baskin_kur(2)
	kisi(Kisi.BOS)
	o.alet_dusur(2598.0, Kisi.SILAH)
	dogru(not o.yapi_acik(o.yapilar[&"ST"]), "alınabilecek alet varken silah satılmaz")
	o.zombi_yap(2620.0, &"bekci")
	dogru(o.yapi_acik(o.yapilar[&"ST"]), "başında bekçi varsa satılır")
	o._sabah()
	dogru(absf(o.aletler[0].position.x) < 100.0, "sabah alet direğin dibinde")
	dogru(await olana_dek(func() -> bool: return o.rol_sayisi(Kisi.SILAH) == 3, 10.0), "biri alıp silahlanır")


func test_aski_ve_bez() -> void:
	_baskin_kur(0)
	for i in 4:
		await bekle(0.1)
		esit(o.baskin._aski.frame, i, "askıda %d tüfek" % i)
		esit(o.baskin.hazir(), i == 3, "%d silahlıyla bayrak" % i)
		kisi(Kisi.SILAH)
	dogru(not o.baskin._bayrak.visible, "vakit varken bez aşağıda")
	o.t = o.B.gun_uzunlugu(4) - 60.0
	await bekle(1.5)
	dogru(o.baskin._bayrak.visible and is_equal_approx(o.baskin._cekili, 0.5), "geç saatte bez yarıda")


## Parası yeten lider başındayken çekiçliler beklemede kalır; yarım iş için arabada yatarlar.
func test_cekicli_arabada_kalir() -> void:
	_baskin_kur(1)
	var c := o.kisiler[-1]
	o.arac.asama = 1
	o.arac.tazele()
	c.position.x = o.B.arac_x + 50.0
	o.lider.position.x = o.B.arac_x + 10.0
	o.lider.canta = 20
	await bekle(3.0)
	dogru(absf(c.position.x - o.B.arac_x) < 120.0, "parası olan liderin yanında bekler")
	o.t = o.B.gun_uzunlugu(4) - 28.0
	await bekle(0.2)
	dogru(o.arac.odeme.acik.call(), "başındaki çekiçliyle geç saatte de ödenir")
	ode(o.B.arac_x, 20)
	dogru(await olana_dek(func() -> bool: return o.arac.kalan > 0.0, 5.0), "ödendi")
	bas(girdi.ode_yeri, false, 1)
	dogru(await olana_dek(func() -> bool: return c.icerde, 20.0) and absf(c.position.x - o.B.arac_x) < 60.0 and o.arac._gece_isik.visible, "akşam arabaya girer, camı yanar")
	await olana_dek(func() -> bool: return o.gece, 40.0)
	_dunyayi_yenile()
	await bekle(2.0)
	c = o.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.CEKIC)[0]
	dogru(c.icerde and absf(c.position.x - o.B.arac_x) < 60.0, "kayıttan da arabada açılır")
	o._sabah()
	dogru(await olana_dek(func() -> bool: return o.arac.asama == 2, 30.0), "sabah oradan başlar, parça takılır")
	c.position.x = 60.0
	o.t = o.B.gun_uzunlugu(5) - 50.0
	dogru(not o.arac.odeme.acik.call(), "kimse yetişemeyecekse yuva çıkmaz")


func test_cekicli_yeni_parcayi_bekler() -> void:
	_baskin_kur(1)
	var c := o.kisiler[-1]
	c.position.x = o.B.arac_x + 50.0
	o.arac.kalan = 0.5
	o.arac.tazele()
	dogru(await olana_dek(func() -> bool: return o.arac.asama == 1, 20.0), "ilk parça takılır")
	o.lider.position.x = 0.0
	o.lider.canta = 0
	await bekle(o.A.arac_bekleme - 5.0)
	dogru(absf(c.position.x - o.B.arac_x) < 120.0, "lider para aramaya gitse de bir süre bekler")
	await bekle(15.0)
	dogru(c.position.x > o.B.arac_x + 300.0, "süre dolunca eve döner")
	c.position.x = o.B.arac_x + 50.0
	o.arac._bekleme = 30.0
	o.t = o.B.gun_uzunlugu(o.gun) - 50.0
	await bekle(6.0)
	dogru(c.position.x > o.B.arac_x + 300.0, "eve ancak yetişecekse beklemez")


func test_lider_gelmeden_yuva_uyanmaz() -> void:
	_baskin_kur()
	o.baskin.basla()
	await _baskin_tasi(2150.0)
	dogru(not await olana_dek(func() -> bool:
		o.lider.position.x = o.baskin.position.x - 200.0
		return o.baskin._uyandi, 10.0), "lider 200 px gerideyken yuva uyandırılmaz")
	dogru(o.baskin.evre == Baskin.YURU and o.baskin.iten.cizim.animation == &"el", "takım durup ona bakar")
	o.lider.position.x = o.baskin.position.x - 40.0
	dogru(await olana_dek(func() -> bool: return o.baskin._uyandi, 2.0), "lider gelince uyanır")


## Çatışmada herkes sıradaki yerini korur: çizimler üst üste binmez.
func test_catismada_sira_bozulmaz() -> void:
	_baskin_kur(5)
	o.baskin.basla()
	await _baskin_tasi(1900.0)
	for k in o.kisiler:
		k.position.x = o.baskin._sira_yeri(k) if k.rol == Kisi.SILAH else k.position.x
	var en := INF
	var ates := [0]
	dogru(await olana_dek(func() -> bool:
		o.lider.position.x = o.baskin.position.x - 40.0
		o.lider._dokunulmaz = 1.0
		if o.baskin._uyandi:
			ates[0] += 1
			var l: Array[float] = []
			l.assign(o.baskin.uyeler.map(func(k: Kisi) -> float: return k.position.x + k.cizim.position.x))
			l.sort()
			for i in l.size() - 1:
				en = minf(en, l[i + 1] - l[i])
		return o.baskin._yakilir(), 60.0), "yuva boşalır")
	dogru(ates[0] > 600 and en >= 16.0, "komşu çizimler en az 16 px (%.1f)" % en)


func test_kontaktan_vazgecilir() -> void:
	_baskin_kur(2)
	o.yuva_yok = true
	o.arac.asama = 3
	o.arac.position.x = o.B.kapi_x
	o.arac.yolcular.append(Kisi.BOS)
	o.arac.tazele()
	o.ece.bindi = true
	var x := o.B.kapi_x + o.arac.odeme.position.x
	o.lider.position.x = x + 35.0
	await bekle(0.3)
	dogru(o.lider.odeme_hedefi() != o.arac.odeme, "koltuk boşken uzaktan kontak çıkmaz")
	ode(x, 9)
	dogru(await olana_dek(o.arac.isinir, 3.0), "ilk hurdada motor ısınır")
	await bekle(0.3)
	var z := o.zombi_yap(o.kisiler[0].position.x + 120.0, &"yuruyen")
	await bekle(0.2)
	dogru(o.kisiler[0].yon == 1, "zombi varken bakmaz, ateş eder")
	z.can = 1
	z.vuruldu(o.kisiler[0])
	await bekle(0.1)
	dogru(o.arac._huzme.visible and o.kisiler.filter(func(k: Kisi) -> bool: return k.rol != Kisi.BASIBOS).all(func(k: Kisi) -> bool: return k.yon == -1), "farlar yanar, kalanlar araca bakar")
	bas(girdi.ode_yeri, false, 1)
	await bekle(1.0)
	dogru(o.giris.is_empty() and not o.arac.isinir() and not o.arac._huzme.visible, "bırakınca motor durur, gidilmez")
	bas(girdi.ode_yeri, true, 1)
	dogru(await olana_dek(func() -> bool: return not o.giris.is_empty(), 4.0), "basılı tutunca gidilir")
	bas(girdi.ode_yeri, false, 1)


func test_herkes_silahliysa_biri_gelir() -> void:
	_baskin_kur(10)
	o.kisiler[-1].rol_ver(Kisi.SILAH)
	o._yeni_gelen()
	esit(o.rol_sayisi(Kisi.BASIBOS), 1, "nüfus dolu olsa da iş yapacak biri gelir")


func test_basarisiz_baskindan_sonra_muzik() -> void:
	_baskin_kur()
	o.yuva_uyandi()
	esit(o.ses._muzik_ad, "", "yuva uyanınca susar")
	o.baskin._don()
	esit(o.ses._muzik_ad, "music_day", "dönünce geri gelir")


## Fitil yanarken kapatılan oyun: ödül, söz ve yanlar patlamış gibidir.
func test_yanan_fitil_kaydi() -> void:
	_baskin_kur(5)
	o.zombi_yap(2640.0, &"bekci")
	o.baskin.basla()
	await _baskin_tasi(2632.0)
	o.lider.position.x = 2300.0
	o.baskin._yak()
	o.hurdalar.map(func(h: Hurda) -> void: h.position.x = -2000.0)
	_dunyayi_yenile()
	esit(o.hurdalar.filter(func(h: Hurda) -> bool: return h.position.x > 2400.0).size(), o.A.yuva_odul, "yuvanın hurdası yerde")
	dogru(o.zombiler.is_empty() and o.kisiler.all(func(k: Kisi) -> bool: return k.yan == -1), "bekçi yok, herkes batıyı tutar")
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"yol"), 8.0), "söz yine söylenir")


## Bölgeye özgü her şey verideyken üç enkazlı, yerleri değişik bir bölge koda dokunmadan açılır.
func test_baska_bolge_acilir() -> void:
	o.queue_free()
	o = Oyun.new()
	o.B = o.B.duplicate(true)
	o.B.no = 2
	o.B.enkaz = {-800.0: 1, 1900.0: 2, -1200.0: 3} as Dictionary[float, int]
	o.B.agaclar = ["dunya/agac_c", "dunya/agac_d"] as Array[String]
	o.B.ates_x = -120.0
	add_child(o)
	o.yeni({yolcular = ["silah"], canta = 9.0})
	await bekle(2.0)
	dogru(o.enkazlar.size() == 3 and o.arac.get_parent() == o and o.baskin.get_parent() == o, "bölge tam kurulur")
	dogru(o.durum().bolge == 2 and is_equal_approx(o._ates.position.x, -120.0), "kendi verisiyle")


## Üç parça, kapıya geliş, binenler, kontak ve gidiş.
func test_arac_onarilir_ve_gider() -> void:
	_baskin_kur(2)
	kisi(Kisi.BOS, 40.0)
	o.yuva_yok = true
	o.lider.position.x = o.B.arac_x
	for k in o.kisiler:
		k.position.x = o.B.arac_x + 40.0
	for ad in Arac.PARCA:
		dogru(o.arac.odeme.acik.call(), "%s ödenebilir" % ad)
		esit(o.arac.odeme.ad, ad, "sıradaki parça")
		ode(o.B.arac_x, 20)
		dogru(await olana_dek(func() -> bool: return o.arac.kalan > 0.0, 5.0), "%s ödendi" % ad)
		bas(girdi.ode_yeri, false, 1)
		o.t = 20.0
		dogru(await olana_dek(func() -> bool: return o.arac.kalan <= 0.0, 60.0), "%s takıldı" % ad)
	dogru(not o.rol_var(Kisi.CEKIC), "son parçayı takan araçla döner")
	o.lider.position.x = -500.0
	dogru(await olana_dek(o.arac.kapida, 40.0), "araç kapıya gelir")
	dogru(o.rol_var(Kisi.CEKIC), "çekiçli kapıda iner")
	o.t = 20.0
	dogru(not o.arac.odeme.acik.call(), "kimse binmeden kontak ödenmez")
	var kalan := o.koylu_sayisi() - 1
	o.lider.canta = 5
	dogru(await olana_dek(func() -> bool:
		if not o.kisiler.any(func(k: Kisi) -> bool: return k.yolcu) and o.arac.yolcular.is_empty():
			o.lider.position.x = o.kisiler[0].position.x
			bas(girdi.ode_yeri, true, 1)
		return o.arac.yolcular.size() == 1, 20.0), "hurda verilen kişi biner")
	bas(girdi.ode_yeri, false, 1)
	esit(o.koylu_sayisi(), kalan, "binen yerleşimden çıkar")
	await bekle(1.0)
	var gitti := [false, false]
	o.yola_cikti.connect(func() -> void: gitti[0] = true)
	o.kapandi.connect(func(_ne: StringName) -> void: gitti[1] = true)
	ode(o.B.kapi_x + o.arac.odeme.position.x, 9)
	dogru(await olana_dek(func() -> bool: return gitti[0], 5.0), "dört kişi dolmadan da gidilir")
	bas(girdi.ode_yeri, false, 1)
	esit(o.giris.yolcular.size(), 1, "giriş kaydında bir yolcu")
	esit(o.giris.canta, 7, "çanta giriş kaydında")
	var d := o.durum()
	esit(d.bolge, 2, "kayıt 2. bölgeyi gösterir")
	dogru(d.has("giris") and not d.has("kisiler"), "eski bölge kaydedilmez, dönülmez")
	dogru(await olana_dek(func() -> bool: return gitti[1], 40.0), "araç yolun ucuna varır")


func test_yuva_varken_gidilmez() -> void:
	_baskin_kur(2)
	o.arac.asama = 3
	o.arac.position.x = o.B.kapi_x
	o.arac.yolcular.append(Kisi.BOS)
	dogru(not o.arac.odeme.acik.call() and not o.arac.yolcu_alir(), "yol kapalıyken binilmez, gidilmez")
	o.yuva_yok = true
	dogru(o.arac.odeme.acik.call() and o.arac.yolcu_alir(), "yol açılınca binilir ve gidilir")
	for i in 3:
		o.arac.yolcular.append(Kisi.BOS)
	dogru(not o.arac.yolcu_alir(), "dört koltuk")


func test_giris_durumuyla_baslar() -> void:
	o.queue_free()
	o = Oyun.new()
	add_child(o)
	o.yeni({yolcular = ["silah", "cekic"], canta = 9.0, gun = 6.0, gecen = 100.0})
	dogru(o.rol_sayisi(Kisi.SILAH) == 1 and o.rol_sayisi(Kisi.CEKIC) == 1 and o.lider.canta == 9, "yolcular ve çanta sonraki bölgeye gelir")
	esit(o.gun, 1, "yeni bölge kendi gününden başlar")


func test_kayit_baskin_ve_arac() -> void:
	_baskin_kur()
	o.arac.asama = 2
	o.arac.kalan = 7.0
	o.baskin.basla()
	await _baskin_tasi(2100.0)
	await olana_dek(o.akin_var, 12.0)
	var silahli := o.rol_sayisi(Kisi.SILAH)
	var hurda := o.hurdalar.size()
	_dunyayi_yenile()
	dogru(not o.baskin.surer() and o.baskin.son_gun == 0, "yarıda kapatılan baskın hakkı durur")
	esit(o.hurdalar.size(), hurda + o.B.bedel[&"BA"], "bayrağın hurdası geri gelir")
	dogru(o.rol_sayisi(Kisi.SILAH) == silahli and o.kisiler.all(func(k: Kisi) -> bool: return absf(k.position.x) < 400.0), "takım direğin yanında")
	dogru(not o.akin_var() and absf(o.lider.position.x) < 200.0, "akın yok, lider evde")
	dogru(o.arac.asama == 2 and o.arac.kalan == 7.0, "araç kaldığı yerde")
	var once: Dictionary = JSON.parse_string(JSON.stringify(o.durum()))
	_dunyayi_yenile()
	esit(JSON.parse_string(JSON.stringify(o.durum())), once, "ikinci kayıt aynı")
	o.baskin.evre = Baskin.FITIL
	_dunyayi_yenile()
	dogru(o.yuva_yok, "yanan fitil yuvayı yıkmış sayılır")
	o.arac.asama = 3
	o.arac.position.x = -1500.0
	o.arac._tasinan.append(Kisi.CEKIC)
	var cekicli := o.rol_sayisi(Kisi.CEKIC)
	_dunyayi_yenile()
	esit(o.rol_sayisi(Kisi.CEKIC), cekicli + 1, "yoldaki çekiçli kaybolmaz")


## 2.0.0 denemesinin kaydı: 3. günden önce, kapanışta ve "Burada kal" sonrası.
func test_eski_kayit_acilir() -> void:
	for v: Array in [[2, false], [4, false], [4, true]]:
		kur([&"K"]) if o.yapilar[&"K"].seviye == 0 else null
		var d := o.durum()
		for ad in ["bolge", "yuva_yok", "baskin", "arac"]:
			d.erase(ad)
		(d.yapilar as Dictionary).erase("FI")
		d.kisiler = (d.kisiler as Array).map(func(k: Array) -> Array: return k.slice(0, 6))
		d.surum = 1
		d.gun = v[0]
		d.kapanis = v[1]
		d.dalga = 0
		if v[1]:
			d.ece.soz.append("kapanis")
		Kayit.yaz(d)
		var e := Kayit.oku()
		dogru(not e.is_empty(), "sürüm 1 okunur")
		o.queue_free()
		o = Oyun.new()
		add_child(o)
		o.yukle(e)
		await bekle(1.0)
		dogru(o.gun == v[0] and not o.yuva_yok and o.arac.asama == 0 and o.koylu_sayisi() == 2 and not o.kapanista, "gün %d, kapanış %s: oyun sürer" % v)
		if v[1]:
			dogru(o.ece.soylenen.has(&"telsiz"), "telsiz sözü ikinci kez söylenmez")
	Kayit.sil()


## Yola çıkılmış kayıt menüden kapanış sahnesini açar.
func test_mola_sahnesi() -> void:
	Kayit.yaz({surum = 3, bolge = 6, giris = {yolcular = ["silah", "bos"], canta = 9, gun = 6, gecen = 1.0, gelenler = ["leyla", "kemal", "selim"], ogrenilen = ["RE", "PR", "KP"], kart = true}})
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(1.2)
	dogru(a.oyun.vitrin and a.oyun.kisiler.filter(func(k: Kisi) -> bool: return absf(k.position.x - a.oyun.B.mola_x) < 200.0).size() == 2 and a.oyun.yoldasi(&"leyla").visible and a.oyun.yoldaslar.size() == 3 and a.oyun.yoldaslar.all(func(y: Yoldas) -> bool: return y.visible), "gelenler ve üç yoldaş ateşin başında")
	esit(a.oyun.B.no, 5, "son bölgenin yolunda")
	dogru(a.arayuz.secenek(&"yeni") != null and a.arayuz.secenek(&"devam") == null, "yalnız baştan başlanır")
	dogru(Kayit.var_mi(), "giriş kaydı silinmez")
	a.queue_free()
	Kayit.sil()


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
	var yerler: Array = [o.B.arac_x, o.B.yuva_x, 0.0] + o.B.enkaz.keys() + o.B.kamp.keys()
	yerler.sort()
	for i in yerler.size() - 1:
		dogru(yerler[i + 1] - yerler[i] >= 700.0, "ilgi noktaları arası en az 700 px: %s" % yerler[i])


## Açılış, duraklat, çıkış, devam ve kaybetme: hepsi gerçek düğmelerden geçer.
func test_menuler() -> void:
	Kayit.sil()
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
	bas(Vector2(40, 200), true, 0)                          # yürüyen parmak basılı kalırken öbür parmak menüyü kullanır
	await bekle(0.1)
	bas(a.girdi.dur_yeri, true, 1)
	bas(a.girdi.dur_yeri, false, 1)
	await bekle(0.1)
	dogru(get_tree().paused and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), "duraklayınca basılı parmak bırakılmış sayılır")
	bas(Vector2(320, 340), true, 1)                         # menü düğmeleri dokunuştan türeyen fareyle basılır
	await bekle(0.1)
	dogru(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), "ikinci parmak menüye ulaşır")
	bas(Vector2(320, 340), false, 1)
	bas(Vector2(40, 200), false, 0)
	a.arayuz.secenek(&"surdur").pressed.emit()
	await bekle(0.1)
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
	a.notification(NOTIFICATION_APPLICATION_PAUSED)
	var d := Kayit.oku()
	dogru(d.bolge == 1.0 and d.get("giris") == {}, "kaybedince kayıt bölgenin başına döner, sonradan ezilmez")
	await bekle(3.0)
	dogru(a.arayuz.secenek(&"yeni") == null and a.arayuz.secenek(&"devam").text == "Yeniden" and a.arayuz._menu.find_children("*", "Button", false, false).size() == 1, "kaybedince tek seçenek Yeniden")
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.55)
	dogru(a.oyun.bitti and a.arayuz._perde.color.a > 0.95, "yıkıntı bütünüyle kararmadan yol açılmaz")
	await bekle(0.35)
	dogru(not a.oyun.vitrin and not a.oyun.bitti and a.oyun.gun == 1 and a.oyun.lider.canta == 0 and a.oyun.yapilar[&"K"].seviye == 0, "1. bölge baştan başlar")
	a.queue_free()
	Kayit.sil()
	dogru(not Kayit.var_mi(), "silinince varış durumu da gider")


## 2. bölgede kaybeden aynı kişiler, çanta, yoldaşlar ve öğrenilenlerle varıştan başlar; uygulama kapanıp açılsa da.
func test_kaybeden_varistan_baslar() -> void:
	var giris := {yolcular = ["silah", "cekic", "bos"], canta = 9.0, gun = 7.0, gecen = 50.0, gelenler = ["kemal"], ogrenilen = ["XX"]}
	Kayit.yaz({surum = 3, bolge = 2, giris = giris})
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	for tur in 2:
		a.arayuz.secenek(&"devam").pressed.emit()
		await bekle(0.3)
		dogru(a.oyun.varis and a.oyun.arac.yolcular == [&"silah", &"cekic", &"bos"] and a.oyun.lider.canta == 9 and a.oyun.gecen < 60.0, "tur %d: varış" % tur)
		dogru(a.oyun.yoldasi(&"kemal") != null and a.oyun.yoldasi(&"leyla").hal == Yoldas.KAPALI and a.oyun.ogrenilen == [&"XX"], "tur %d: yoldaş ve öğrenilen" % tur)
		a.oyun.arac.atla()
		await olana_dek(func() -> bool: return not a.oyun.varis and a.oyun.arac._tasinan.is_empty(), 5.0)
		a.oyun.lider.canta = 20                             # bölgede kazanılan geri gelmez
		a.oyun.yoldasi(&"leyla").cik()
		a.oyun.ogrenilen.append(&"RE")
		a._kaydet()
		dogru(Kayit.oku().has("yapilar") and Kayit.oku().varis == giris, "ara kayıt varışı taşır")
		if tur == 0:                                        # ara kayıttan sürüp kaybeder, kayıp ekranında kapatır
			a.queue_free()
			a = Ana.new()
			add_child(a)
			await bekle(0.2)
			a.arayuz.secenek(&"devam").pressed.emit()
			await bekle(0.3)
			esit(a.oyun.lider.canta, 20, "ara kayıt sürer")
			a.oyun.kaybet()
			a.queue_free()
			a = Ana.new()
			add_child(a)
			await bekle(0.2)
	esit(Kayit._oku(Kayit.varis_yolu()).giris, giris, "varış durumu değişmedi")
	var f := FileAccess.open(Kayit.yol, FileAccess.WRITE)   # yarım kalmış ana kayıt
	f.store_string("{\"surum\": 3, \"bolge\": 2, \"gun")
	f.close()
	esit(Kayit.oku().get("giris"), giris, "bozuk kayıtta varıştan açılır")
	a.queue_free()
	Kayit.sil()


## 2.2.0'ın ara kaydında varış durumu yok: gelen sayısı kadar kişi, sabit çanta; bu bölgenin öğrettiği sayılmaz.
func test_varissiz_eski_kayit() -> void:
	await _bolge2({yolcular = ["silah", "silah", "cekic"], canta = 7.0})
	o.yoldaslar[0].cik()
	o.ogrenilen.append(&"RE")
	o.lider.canta = 20
	var d := o.durum()
	d.erase("varis")
	Kayit.yaz(d)
	d = Kayit.oku()
	o.queue_free()
	o = Oyun.new()
	o.B = load(Bolge.YOL % 2)
	add_child(o)
	o.yukle(d)
	esit(o.geldi.yolcular, ["silah", "silah", "cekic"], "üç kişi")
	dogru(o.geldi.canta == o.A.varis_canta and o.geldi.gelenler == [] and o.geldi.ogrenilen == [], "çanta sabit, Leyla ve revir burada bulunacak")
	Kayit.sil()


# --- 2. bölge ---

## Dünyayı 2. (ya da `no`.) bölgeyle yeniden kurar; `gelen` önceki bölgeden giriş durumu. `inis` varışı bitirir.
func _bolge2(gelen := {}, inis := true, no := 2) -> void:
	o.queue_free()
	o = Oyun.new()
	o.B = load(Bolge.YOL % no)
	o.zar.seed = 7
	o.girdi = girdi
	add_child(o)
	girdi.reparent(o)
	o.yeni(gelen)
	if inis:
		o.arac.atla()
		await olana_dek(func() -> bool: return not o.varis and o.arac._tasinan.is_empty(), 5.0)


## Revirli, Leyla'lı kamp.
func _revirli() -> void:
	await _bolge2({yolcular = ["silah", "silah", "silah", "cekic"], canta = 0.0, gelenler = ["leyla"], ogrenilen = ["RE"]})
	kur([&"K", &"CT", &"ST", &"DE", &"RE"])


func test_bos_varis() -> void:
	await _bolge2({yolcular = [], canta = 4.0})
	dogru(o.koylu_sayisi() == 3 and o.rol_sayisi(Kisi.BOS) == 3, "kimse gelmediyse üç kişi bekler")
	await _bolge2({yolcular = ["silah"], canta = 0.0})
	dogru(o.koylu_sayisi() == 3 and o.rol_sayisi(Kisi.BOS) == 2, "tek gelenle üç kişi olunur")
	await _bolge2({yolcular = [], canta = 4.0})
	dogru(o.lider.canta == 4 and o.lider.visible and absf(o.lider.position.x - o.B.arac_x) < 60.0, "lider aracın yanında iner")
	await _bolge2({yolcular = ["silah", "silah", "silah", "silah"], canta = 0.0})
	dogru(o.koylu_sayisi() == 6 and o.rol_sayisi(Kisi.BOS) == 2, "dört silahlı gelirse yapacak iki el yine var")
	await _bolge2({yolcular = ["cekic", "bos", "silah"], canta = 0.0})
	dogru(o.koylu_sayisi() == 3 and o.rol_sayisi(Kisi.BOS) == 1, "iki el geldiyse bekleyen yok")


func test_varis() -> void:
	await _bolge2({yolcular = ["silah", "cekic"], canta = 7.0, gun = 6.0, gecen = 10.0}, false)
	dogru(o.varis and not o.lider.visible and o.koylu_sayisi() == 1 and o.arac.yolcular.size() == 2, "araç yolda, gelenler içinde; ateşin başında tek kişi")
	var d := o.durum()
	dogru(d.bolge == 2 and d.has("giris") and d.giris.canta == 7.0, "varışta kapatılırsa giriş durumu kalır")
	await bekle(1.0)
	esit(o.t, 0.0, "varışta gün işlemez")
	girdi.yon = 1
	await bekle(0.1)
	girdi.yon = 0
	dogru(not o.varis and o.arac.position.x == o.B.arac_x, "dokunuş kısaltır")
	dogru(await olana_dek(func() -> bool: return o.koylu_sayisi() == 3, 4.0), "yolcular iner")
	_dunyayi_yenile_2()
	dogru(not o.varis and o.koylu_sayisi() == 3 and o.arac.asama == 0, "indikten sonraki kayıt varışı yinelemez")


func _dunyayi_yenile_2(no := 2) -> void:
	Kayit.yaz(o.durum())
	var d := Kayit.oku()
	o.queue_free()
	o = Oyun.new()
	o.B = load(Bolge.YOL % no)
	o.girdi = girdi
	add_child(o)
	girdi.reparent(o)
	o.yukle(d)
	Kayit.sil()


## Son iki aletsize, çekiçli yokken tüfek verilmez: bölge kilitlenmesin.
func test_el_ayrilir() -> void:
	await _bolge2({yolcular = ["silah", "silah"], canta = 0.0})
	kur([&"K", &"CT", &"ST"])
	dogru(not o.yapi_acik(o.yapilar[&"ST"]) and o.yapi_acik(o.yapilar[&"CT"]), "önce çekiç")
	o.alet_dusur(0.0, Kisi.SILAH)
	dogru(o.aletler.size() == 1 and not o.alinir(o.aletler[0]), "yerdeki tüfeği de almazlar")
	kisi(Kisi.CEKIC)
	dogru(o.yapi_acik(o.yapilar[&"ST"]) and o.alinir(o.aletler[0]), "çekiçli olunca silah satılır")


func test_leyla() -> void:
	await _bolge2()
	var l := o.yoldasi(&"leyla")
	dogru(l.hal == Yoldas.KAPALI and not l.visible and not o.ogrenilen.has(&"RE"), "kapının ardında")
	kur([&"K"])
	kisi(Kisi.CEKIC)
	dogru(not o.yapi_acik(o.yapilar[&"RE"]), "revir henüz bilinmez")
	var nufus := o.koylu_sayisi()
	ode(o.B.yoldas_x, 5)
	await olana_dek(func() -> bool: return l.hal == Yoldas.YOLDA, 4.0)
	bas(girdi.ode_yeri, false, 1)
	dogru(l.visible and o.lider.canta == 3, "iki hurdayla çıkar")
	await bekle(1.5)
	dogru(o.ece.soylenen.has(&"kapi"), "ilk sözünü söyler")
	dogru(await olana_dek(func() -> bool: return l.hal == Yoldas.EVDE, 30.0), "eve yürür")
	dogru(o.yapi_acik(o.yapilar[&"RE"]) and o.koylu_sayisi() == nufus, "revir açılır, nüfusa sayılmaz")
	var once := JSON.stringify(o.durum())
	_dunyayi_yenile_2()
	esit(JSON.stringify(o.durum()), once, "kayıt aynı dünyayı kurar")


func test_leyla_kendisi_gelir() -> void:
	await _bolge2()
	o.gun = o.B.yoldas_gunu - 1
	o._gece_basla()
	o._sabah()
	dogru(o.yoldasi(&"leyla").hal == Yoldas.YOLDA, "gidilmezse kendisi yola çıkar")


func test_revirde_iki_yatak() -> void:
	await _revirli()
	var l := o.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.SILAH)
	(l[0] as Kisi).cep = 2
	for k: Kisi in l:
		k.position.x = 100.0
	var hurda := o.hurdalar.size()
	l[0].vurul()
	l[1].vurul()
	dogru(l[0].yarali and l[1].yarali and l[0].yatak != l[1].yatak and o.aletler.is_empty(), "ikisi de aletiyle revire gider")
	esit(o.hurdalar.size(), hurda + 2, "cebindeki düşer")
	dogru(not l[0].dokunulur() and o.saglam_sayisi(Kisi.SILAH) == 1 and o.rol_sayisi(Kisi.SILAH) == 3, "yatan vurulmaz, savaşmaz, sayılır")
	l[2].vurul()
	dogru(l[2].rol == Kisi.BASIBOS and not l[2].yarali and o.aletler.size() == 1, "üçüncü yaralı eski kurala uyar")
	dogru(await olana_dek(func() -> bool: return l[0]._yatiyor and l[1]._yatiyor, 8.0), "yatağa uzanırlar")
	dogru(absf(l[0].position.x - o.yapilar[&"RE"].position.x) < 40.0, "revirin içinde")
	_dunyayi_yenile_2()
	l = o.kisiler.filter(func(k: Kisi) -> bool: return k.yarali)
	esit(l.size(), 2, "yaralılar kayda girer")
	o._gece_basla()
	o._sabah()
	dogru(l.all(func(k: Kisi) -> bool: return not k.yarali and k.rol == Kisi.SILAH and k.cizim.rotation == 0.0), "sabah aletiyle, bedava kalkar")
	o._gece_basla()
	l[0].vurul()
	dogru(await olana_dek(func() -> bool: return l[0]._yatiyor, 8.0) and not l[0].cizim.visible, "yatan kendi çizimiyle görünür")
	o._sabah()
	dogru(l[0]._yatiyor and l[0]._yatan.frame == 2, "önce yatakta doğrulur")
	dogru(await olana_dek(func() -> bool: return not l[0]._yatiyor, 4.0) and l[0].cizim.visible, "sonra ayağa kalkar")


func test_revir_yokken_eski_kural() -> void:
	await _bolge2({yolcular = ["silah"], canta = 0.0, ogrenilen = ["RE"]})
	kur([&"K"])
	var k := o.kisiler.filter(func(q: Kisi) -> bool: return q.rol == Kisi.SILAH)[0] as Kisi
	k.vurul()
	dogru(k.rol == Kisi.BASIBOS and o.aletler.size() == 1, "alet düşer, kişi kampa kaçar")


## Öğrenilen yapı yeri olan her bölgede açılır; yeri yoksa sessizce yoktur.
func test_ogrenilen_baska_bolgede() -> void:
	o.queue_free()
	o = Oyun.new()
	o.B = o.B.duplicate(true)
	o.B.yer[&"RE"] = -330.0
	o.B.bedel[&"RE"] = 6
	o.B.is_yuku[&"RE"] = 24.0
	add_child(o)
	o.yeni({yolcular = ["cekic"], canta = 0.0, gelenler = ["leyla"], ogrenilen = ["RE"]})
	kur([&"K"])
	dogru(o.yapi_acik(o.yapilar[&"RE"]), "revir burada da kurulur")
	var l := o.yoldasi(&"leyla")
	dogru(l.visible and l.odeme == null, "Leyla kampta")
	dogru(await olana_dek(func() -> bool: return absf(l.position.x + 330.0) < 80.0, 30.0), "revirin yanında durur")


## Başka yoldaşlı bir bölge: 2. bölgenin kapısı, sözleri ve çizimleri oraya sızmaz; herkes kendi sözünü söyler.
func test_baska_yoldasli_bolge() -> void:
	o.queue_free()
	var b := load(Bolge.YOL % 1).duplicate(true) as Bolge
	b.yoldas = &"yeni"
	b.yoldas_x = -1300.0
	b.yoldas_durak = -1150.0
	b.yoldas_gunu = 9
	b.bedel[&"LK"] = 2
	b.sozler[&"kapi"] = "Kapı sözü."
	b.sozler[&"leyla"] = "Birinci."
	b.sozler[&"leyla2"] = "İkinci."
	b.yoldasin_sozleri.assign([&"kapi"])
	Yoldas.CIZIM[&"yeni"] = ["worker", Resim.CEKICLI, Color.WHITE]
	o = Oyun.new()
	o.B = b
	o.zar.seed = 7
	o.girdi = girdi
	add_child(o)
	girdi.reparent(o)
	var duyulan := []
	o.konus.connect(func(s: String, k: Node2D, telsiz: bool) -> void: duyulan.append([s, k, telsiz]))
	o.yeni({yolcular = [], canta = 5.0, gelenler = ["leyla"]})
	dogru(o.manzara._uzak == null and o.yoldasi(&"yeni")._kapi == null, "hastane kapısı ve penceresi yok")
	dogru(o.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and (n as Sprite2D).texture != null and (n as Sprite2D).texture.resource_path.contains("hst_")).is_empty(), "hastane süsü yok")
	kur([&"K"])
	var l := o.yoldasi(&"leyla")
	o.lider.position.x = -60.0
	l.position.x = -60.0
	await bekle(6.0)
	dogru(not o.ece.soylenen.has(&"kapi"), "kapının ardındakinin sözünü başkası söylemez")
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"leyla"), 60.0), "gelen, yanında oyalanınca konuşur")
	var s: Array = duyulan.filter(func(q: Array) -> bool: return q[0] == "Birinci.")
	dogru(s.size() == 1 and s[0][1] == l and not s[0][2], "kendi ağzından")
	await bekle(20.0)
	dogru(not o.ece.soylenen.has(&"leyla2"), "günde en çok bir söz")
	o._gece_basla()
	o._sabah()
	dogru(await olana_dek(func() -> bool:
		o.lider.position.x = l.position.x
		return o.ece.soylenen.has(&"leyla2"), 60.0), "başka gün başka söz")
	ode(b.yoldas_x, 5)
	dogru(await olana_dek(func() -> bool: return o.yoldasi(&"yeni").hal == Yoldas.YOLDA, 4.0), "kapı açılır")
	bas(girdi.ode_yeri, false, 1)
	await bekle(1.5)
	s = duyulan.filter(func(q: Array) -> bool: return q[0] == "Kapı sözü.")
	dogru(s.size() == 1 and s[0][1] == o.yoldasi(&"yeni"), "kapı sözünü kapıdan çıkan söyler")
	Yoldas.CIZIM.erase(&"yeni")


## Revirde yatana yer satılmaz; yer verildikten sonra vurulan da kontağı kapatmaz.
func test_yaraliya_yer_ve_kontak() -> void:
	await _revirli()
	o.yuvayi_yik(o.B.yuva_x)
	o.arac.asama = 3
	o.arac.aku = Arac.TAKILI
	o.arac.tazele()
	var l := o.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.SILAH)
	l[0].vurul()
	dogru(l[0].yarali and not l[0].odeme.acik.call(), "yatana yer satılmaz")
	dogru(l[1].odeme.acik.call(), "sağlama satılır")
	l[1].yolcu = true
	dogru(await olana_dek(func() -> bool: return o.arac.yolcular.size() == 1, 30.0), "biner")
	dogru(o.arac._acik(), "yatan varken kontak açık")
	l[2].yolcu = true
	dogru(not o.arac._acik(), "yoldaki beklenir")
	l[2].vurul()
	dogru(l[2].yarali and l[2].yolcu and o.arac._acik(), "vurulan yolcu kontağı kapatmaz")
	await bekle(0.1)
	esit(o.arac.odeme.menzil, o.A.kontak_menzili, "kontak yalnız sürücü kapısının dibinde")
	o._gece_basla()
	o._sabah()
	dogru(l[0].yolcu == false and await olana_dek(func() -> bool: return l[0].odeme.acik.call(), 5.0), "sabah kalkınca yer verilebilir")
	dogru(await olana_dek(func() -> bool: return o.arac.yolcular.size() == 2, 30.0), "kalkan yolcular biner")


func test_akusuz_aracin_ici() -> void:
	await _bolge2()
	o.arac.asama = 2
	o.arac.tazele()
	dogru(not o.arac._ic.visible, "camsızken boş")
	o.arac.asama = 3
	o.arac.tazele()
	dogru(o.arac._ic.visible and not o.arac.calisir() and o.arac._baslar.all(func(b: Sprite2D) -> bool: return not b.visible), "camlar takılınca koltuklar görünür")


func test_gezen_araca_gelmez() -> void:
	await _bolge2()
	for x: float in [-900.0, 1000.0]:
		var z := o.zombi_yap(x, &"gezen")
		dogru(absf(z._gunduz_hedef() - o.B.arac_x) > 150.0, "durağı aracın yanı değil")


## Kalabalık gelenin geceleri büyür; tek başına gelenin ve 1. bölgenin geceleri değişmez.
func test_gelen_geceyi_buyutur() -> void:
	var b := load(Bolge.YOL % 2) as Bolge
	for g: int in [1, 2, 3, 4, 6]:
		var az := b.dalga(g).size()
		var cok := b.dalga(g, true, false, 4)
		dogru(cok.size() == az if g == 1 else cok.size() > az, "%d. gece" % g)
		dogru(range(1, cok.size()).all(func(i: int) -> bool: return cok[i - 1][0] <= cok[i][0]), "sıralı")
		esit(cok.filter(func(q: Array) -> bool: return q[2] == &"tukuren").size(), b.dalga(g).filter(func(q: Array) -> bool: return q[2] == &"tukuren").size(), "Tüküren sayısı aynı")
	esit(load(Bolge.YOL % 1).dalga(5, true, false, 4), load(Bolge.YOL % 1).dalga(5), "1. bölge aynı")
	for gelen: int in [0, 4]:                               # zorluk tek geceye yığılmaz; yuvayı yıkmak her gece rahatlatır
		for g in range(4, 11):
			var var_iken := b.dalga(g, true, false, gelen).size()
			var artis := var_iken - b.dalga(g - 1, true, false, gelen).size()
			dogru(artis > 0 and (artis <= 12 or g > b.sert_gun), "%d. gece bir öncekinden %d fazla" % [g, artis])
			dogru(b.dalga(g, false, false, gelen).size() < var_iken, "%d. gece yuvasız daha az" % g)
	await _bolge2({yolcular = ["silah", "cekic", "bos"], canta = 0.0})
	_dunyayi_yenile_2()
	esit(o.gelen_sayi, 3, "kayda girer")


## Kapı anında başka ödeme yeri görünmez: kamp ve sandık kapıdan bir ekran ötededir.
func test_kapi_yalnizdir() -> void:
	var b := load(Bolge.YOL % 2) as Bolge
	for x: float in b.kamp.keys() + b.sandik.keys() + b.enkaz.keys():
		dogru(absf(x - b.yoldas_x) > 440.0, "kapıdan uzak: %d" % x)


func _tukuren_kur() -> Zombi:
	await _bolge2({yolcular = [], canta = 0.0})
	kur([&"K", &"DE"])
	o._gece_basla()
	o.t = 60.0
	o._dalga = 999
	for k in o.kisiler:
		k.set_physics_process(false)
	o.lider.position.x = 300.0
	o.lider.mermi = 0
	o.kisiler[0].rol = Kisi.CEKIC
	o.kisiler[1].rol = Kisi.SILAH
	return o.zombi_yap(-420.0, &"tukuren")


func test_tukuren_arkadakini_vurur() -> void:
	var z: Zombi = await _tukuren_kur()
	var duvar := o.yapilar[&"DE"]
	var k := o.kisiler[0]
	k.position.x = -240.0
	o.kisiler[1].position.x = 200.0
	var can := duvar.can
	dogru(await olana_dek(func() -> bool: return z.hazirlik > 0.0, 8.0), "hazırlanır")
	dogru(z.position.x < duvar.position.x - 60.0, "duvarın dışında durur")
	await bekle(o.A.tukur_hazirlik - 0.2)
	esit(k.rol, Kisi.CEKIC, "hazırlık bitmeden vurmaz")
	dogru(await olana_dek(func() -> bool: return k.rol == Kisi.BASIBOS, 2.5), "duvarın arkasındakini vurur")
	esit(duvar.can, can, "duvara dokunmaz")
	esit(o.kisiler[1].rol, Kisi.SILAH, "uzaktakine erişmez")


func test_tukuren_bozulur_ve_kacilir() -> void:
	var z: Zombi = await _tukuren_kur()
	var k := o.kisiler[0]
	k.position.x = -240.0
	o.kisiler[1].position.x = 200.0
	await olana_dek(func() -> bool: return z.hazirlik > 0.0, 8.0)
	await bekle(0.8)
	o.zombi_yap(z.position.x + 30.0, &"yuruyen")
	dogru(o.nisan(-240.0, 400.0) == z, "nişan önce hazırlanana")
	z.vuruldu(null)
	dogru(z.hazirlik == 0.0 and not z.oldu, "vurulunca atışı bozulur")
	dogru(not await olana_dek(func() -> bool: return z.hazirlik > 0.0, o.A.tukur_kesinti - 0.1), "hemen yeniden başlamaz")
	k.position.x = 0.0
	o._tukuruk_dustu(-240.0, 1.0)
	esit(k.rol, Kisi.CEKIC, "yerinden çekilen kurtulur")


func test_tukuren_geceleri() -> void:
	var b: Bolge = load(Bolge.YOL % 2)
	var say := func(g: int) -> int: return b.dalga(g, true, 4).filter(func(v: Array) -> bool: return v[2] == &"tukuren").size()
	esit([say.call(1), say.call(2), say.call(3), say.call(4), say.call(12)], [0, 1, 3, 3, 5], "Tüküren sayıları")
	dogru(b.dalga(4, true, 4).all(func(v: Array) -> bool: return v[2] != &"tukuren" or v[1] == b.yuva_yani), "hep yuva yanından")
	esit(b.dalga(5, false, 4).filter(func(v: Array) -> bool: return v[2] == &"tukuren").size(), 0, "yuva yoksa gelmez")


## Yuva patlar, akü gelir ve takılır, araç kapıda çalışır, kalan yer verilir, 3. bölgeye giriş yazılır.
func test_aku_ve_gidis() -> void:
	await _revirli()
	o.gun = 4
	dogru(not o.arac.calisir() and not o.arac.kapida(), "araç bozuk")
	o.arac.asama = 3
	o.arac.tazele()
	dogru(not o.arac.calisir() and not o.arac.odeme.gorunur, "üç parça yetmez, akü ister; hurdayla alınmaz")
	o.yuvayi_yik(o.B.yuva_x)
	esit(o.arac.aku, Arac.YOLDA, "akü yıkıntıda")
	o.t = 0.0
	await bekle(2.0)
	_dunyayi_yenile_2()
	esit(o.arac.aku, Arac.YOLDA, "yoldaki akü kayda girer")
	var ilk := o.arac.aku_x
	for k in o.kisiler:
		if k.rol == Kisi.CEKIC:
			k.position.x = o.B.yuva_x + 60.0
	dogru(await olana_dek(func() -> bool: return o.arac.aku_x > ilk + 200.0, 20.0), "çekiçli eve sürer")
	o.arac.aku_x = 400.0
	o.arac._aku_koy()
	dogru(await olana_dek(o.arac.kapida, 40.0), "takılınca araç çalışır")
	o.arac.yolcular.assign([Kisi.SILAH, Kisi.CEKIC])
	await bekle(1.0)
	dogru(await olana_dek(func() -> bool: return o.yoldaslar[0].bindi, 20.0), "Leyla kendisi biner")
	dogru(o.arac.bos_koltuk() == 2, "koltuk tutmaz")
	o.yola_cik()
	dogru(await olana_dek(func() -> bool: return not o.giris.is_empty(), 60.0), "gider")
	var d := o.durum()
	dogru(d.bolge == 3 and d.giris.yolcular.size() == 2 and d.giris.gelenler == ["leyla"] and d.giris.ogrenilen == ["RE"], "3. bölgeye giriş durumu: %s" % d)


## Akşam binenler iner, sabah yeniden biner.
func test_aksam_inilir() -> void:
	await _revirli()
	o.yuvayi_yik(o.B.yuva_x)
	o.arac.asama = 3
	o.arac.aku = Arac.TAKILI
	o.arac.yolcular.assign([Kisi.SILAH])
	var n := o.koylu_sayisi()
	o._gece_basla()
	dogru(o.arac.yolcular.is_empty() and o.kisiler.any(func(k: Kisi) -> bool: return k.yolcu), "gece nöbete iner, yeri durur")
	o._sabah()
	for k in o.kisiler:
		if k.yolcu:
			k.position.x = 560.0
	dogru(await olana_dek(func() -> bool: return o.arac.yolcular.size() == 1, 10.0), "sabah biner")
	esit(o.koylu_sayisi(), n, "kimse kaybolmaz")


## 2.1.0'ın 1. bölge sonu kaydı "Devam" ile 2. bölgeyi açar.
func test_eski_bolge_sonu_kaydi() -> void:
	Kayit.yaz({surum = 2, bolge = 2, giris = {yolcular = ["silah", "bos"], canta = 9, gun = 6, gecen = 1.0}})
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.3)
	dogru(not a.oyun.vitrin and a.oyun.B.no == 2 and a.oyun.varis and a.oyun.lider.canta == 9, "2. bölge varışla açılır")
	a.queue_free()
	Kayit.sil()


## 2.1.0'ın ara kaydı: yoldaş, öğrenilen, akü ve yatak alanları yok.
func test_surum_2_ara_kaydi() -> void:
	var d := o.durum()
	d.surum = 2
	d.erase("yoldaslar")
	d.erase("ogrenilen")
	d.arac = (d.arac as Array).slice(0, 4)
	d.kisiler = (d.kisiler as Array).map(func(k: Array) -> Array: return k.slice(0, 7))
	Kayit.yaz(d)
	var e := Kayit.oku()
	o.queue_free()
	o = Oyun.new()
	add_child(o)
	o.yukle(e)
	dogru(o.koylu_sayisi() == 2 and o.yoldaslar.is_empty() and o.arac.aku == Arac.YOK, "açılır")
	Kayit.sil()


func test_bolge2_sozleri_kisa() -> void:
	var b: Bolge = load(Bolge.YOL % 2)
	for s: StringName in b.sozler:
		dogru(b.sozler[s].length() <= 40, "%s kısa" % s)
	esit(b.sozler.size(), 10, "bölgede on söz")


# --- 3. bölge ---

const GELEN_3 := {yolcular = ["silah", "silah", "cekic", "cekic"], canta = 0.0, gelenler = ["leyla"], ogrenilen = ["RE"]}


func _bolge3(gelen := GELEN_3, inis := true) -> void:
	await _bolge2(gelen, inis, 3)


## Kemal evde, projektör kurulu; ışık doğuya bakar.
func _projektorlu() -> void:
	await _bolge3()
	var l := o.yoldasi(&"kemal")
	l.cik()
	l.hal = Yoldas.EVDE
	l.position.x = l.evi()
	o.ogrenilen.append(&"PR")
	kur([&"K", &"CT", &"ST", &"DE", &"DW", &"PR"])


func _gece_kur() -> void:
	o.gun = 3
	o._gece_basla()
	o._dalga = 999
	o.lider.mermi = 0
	for k in o.kisiler:
		k.set_physics_process(false)


## Gelen araç lastiği patlayıp ilk enkaz olur; onarılacak kamyon hangardadır. Leyla iner, Kemal kilitlidir.
func test_b3_varis() -> void:
	await _bolge3(GELEN_3, false)
	dogru(o.varis and o.arac.yolcular.size() == 4 and not o.enkazlar[0].visible and not o.lider.visible, "araç yolda, gelenler içinde")
	await bekle(0.5)
	o.arac.position.x = o.B.durak() - 70.0
	dogru(await olana_dek(func() -> bool: return not o.varis, 6.0), "durur")
	dogru(absf(o.lider.position.x - o.B.varis_durak) < 60.0 and o.enkazlar[0].visible and o.enkazlar[0].katman == 4, "araç durduğu yerde enkaz olur")
	dogru(o.arac.position.x == o.B.arac_x and not o.arac.visible and o.arac.asama == 0, "kamyon kapalı hangarda")
	dogru(await olana_dek(func() -> bool: return o.koylu_sayisi() == 4 and o.arac._tasinan.is_empty(), 5.0), "dördü iner")
	dogru(o.yoldasi(&"leyla").visible and o.yoldasi(&"kemal").hal == Yoldas.KAPALI, "Leyla bizimle, Kemal hangarda")
	dogru(o.usta_kapali() and not o.arac.odeme.acik.call(), "araca hangar açılmadan ödenmez")
	esit(o.gelen_sayi, 2, "geceyi yalnız gelen silahlılar büyütür")
	var once := JSON.stringify(o.durum())
	_dunyayi_yenile_2(3)
	esit(JSON.stringify(o.durum()), once, "kayıt aynı dünyayı kurar")


func test_b3_sifir_kisiyle_varis() -> void:
	await _bolge3({yolcular = [], canta = 0.0})
	dogru(o.koylu_sayisi() == 3 and o.rol_sayisi(Kisi.BOS) == 3 and o.gelen_sayi == 0, "üç kişi bekler")
	dogru(o.yoldasi(&"leyla") == null and o.yoldasi(&"kemal") != null, "Leyla'sız da açılır")
	var yerde: int = o.B.yol_hurdasi.size()
	for v: int in o.B.sandik.values():
		yerde += v
	dogru(yerde >= o.B.bedel[&"K1"] + o.B.bedel[&"CT"] + o.B.bedel[&"cekic"], "boş çantayla da kurulur")
	esit(JSON.stringify(o.B.dalga(3)), JSON.stringify(o.B.dalga(3, true, false, o.gelen_sayi)), "geceleri büyümez")


## 2.2.0'ın 2. bölge sonunda yazdığı kayıt "Devam" ile 3. bölgeyi açar; kaybeden de varıştan başlar.
func test_b3_devam_ve_kaybetme() -> void:
	Kayit.yaz({surum = 3, bolge = 3, giris = {yolcular = ["silah", "cekic", "bos"], canta = 11, gun = 6, gecen = 1500.0, gelenler = ["leyla"], ogrenilen = ["RE"]}})
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	for tur in 2:
		a.arayuz.secenek(&"devam").pressed.emit()
		await bekle(0.3 + 0.6 * tur)                            # kayıptan sonra önce ekran kararır
		dogru(not a.oyun.vitrin and a.oyun.B.no == 3 and a.oyun.varis and a.oyun.lider.canta == 11 and a.oyun.arac.yolcular.size() == 3, "tur %d: 3. bölge varışla açılır" % tur)
		dogru(a.oyun.ogrenilen == [&"RE"] and a.oyun.yoldasi(&"kemal").hal == Yoldas.KAPALI and not a.oyun.projektor.kurulu() and a.oyun.projektor.yan == 1, "tur %d: Kemal ve projektör baştan" % tur)
		a.oyun.arac.atla()
		await olana_dek(func() -> bool: return not a.oyun.varis and a.oyun.arac._tasinan.is_empty(), 5.0)
		a.oyun.yoldasi(&"kemal").cik()
		a.oyun.ogrenilen.append(&"PR")
		a.oyun.yapilar[&"PR"].seviye = 1
		a.oyun.projektor.cevir(-1)
		a._kaydet()
		a.oyun.kaybet()
		await bekle(2.4)
	a.queue_free()
	Kayit.sil()


## 2.2.0'ın 2. bölge ara kaydı: projektör, usta ve ödenen parça alanları yok.
func test_b2_eski_ara_kaydi() -> void:
	await _bolge2({yolcular = ["silah"], canta = 5.0})
	o.arac.asama = 2
	var d := o.durum()
	d.erase("projektor")
	d.arac = (d.arac as Array).slice(0, 6)
	Kayit.yaz(d)
	d = Kayit.oku()
	o.queue_free()
	o = Oyun.new()
	o.B = load(Bolge.YOL % 2)
	add_child(o)
	o.yukle(d)
	dogru(o.projektor == null and o.arac.asama == 2 and o.arac.odenen == 2 and o.arac.visible, "2. bölge projektörsüz açılır")
	Kayit.sil()


func test_kemal() -> void:
	await _bolge3()
	var l := o.yoldasi(&"kemal")
	kur([&"K", &"CT"])
	dogru(not o.yapi_acik(o.yapilar[&"PR"]) and o.yapi_acik(o.yapilar[&"RE"]), "projektör bilinmez, revir burada da kurulur")
	dogru(not o.enkazlar[2]._acik() and o.enkazlar[1]._acik(), "hangarın ardındaki hurdalık kilitli")
	o.lider.canta = 5
	ode(o.B.yoldas_x, 5)
	await olana_dek(func() -> bool: return l.hal == Yoldas.YOLDA, 4.0)
	bas(girdi.ode_yeri, false, 1)
	dogru(l.visible and o.arac.visible and o.enkazlar[2]._acik(), "kapı açılır: kamyon ve hurdalık görünür")
	dogru(await olana_dek(func() -> bool: return l.hal == Yoldas.EVDE, 40.0), "eve yürür")
	dogru(o.yapi_acik(o.yapilar[&"PR"]), "projektör öğrenilir")
	dogru(not o.enkazlar[1].position.x * signf(o.B.arac_x) > 0.0 and o.enkazlar[1]._acik(), "öbür yandaki enkaz hiç kilitlenmez")
	dogru(await olana_dek(func() -> bool: return absf(l.position.x - o.yapilar[&"PR"].position.x) < 60.0, 30.0), "projektörün yanında durur")


func test_kemal_kendisi_gelir() -> void:
	await _bolge3()
	o.gun = o.B.yoldas_gunu - 1
	o._gece_basla()
	o._sabah()
	dogru(o.yoldasi(&"kemal").hal == Yoldas.YOLDA and o.arac.visible, "gidilmezse kendisi çıkar, hangar açık kalır")


func test_projektor_cevrilir() -> void:
	await _projektorlu()
	var p := o.projektor
	esit(p.yan, 1, "kurulunca yuva yanına bakar")
	dogru(not p.yanar(), "gündüz yanmaz")
	ode(p.position.x, 6)
	await bekle(o.A.kol_suresi * 0.5)
	bas(girdi.ode_yeri, false, 1)
	await bekle(0.2)
	dogru(p.yan == 1 and p.odeme.tut == 0.0, "erken bırakınca dönmez")
	bas(girdi.ode_yeri, true, 1)
	dogru(await olana_dek(func() -> bool: return p.yan == -1, 2.0), "basılı tutunca döner")
	esit(o.lider.canta, 6, "hurda istemez")
	await bekle(3.0)
	esit(p.yan, -1, "parmak kalkmadan geri dönmez")
	bas(girdi.ode_yeri, false, 1)
	_dunyayi_yenile_2(3)
	dogru(o.projektor.yan == -1 and o.projektor.kurulu(), "yönü kayda girer")
	o._gece_basla()
	dogru(o.projektor.yanar() and o.isikta(-500.0) and not o.isikta(500.0), "gece kendiliğinden yanar, yalnız bir yana bakar")
	dogru(o.isikta(-200.0) and o.isikta(-74.0) and not o.isikta(-900.0), "duvarın içi ve kapı aydınlık, uzağı karanlık")
	dogru(not o.isikta(0.0) and not o.isikta(74.0), "öbür kapı karanlık")
	o.projektor.cevir(1)
	dogru(not o.isikta(-500.0) and not o.isikta(500.0), "dönerken iki yan da karanlık")
	await bekle(o.A.projektor_donus + 0.1)
	dogru(o.isikta(500.0), "dönünce öbür yan aydınlık")
	o._sabah()
	dogru(not o.isikta(500.0), "sabah söner")
	esit(o.projektor.yan, 1, "yönü geceden geceye kalır")


## Görünüş: kurulurken kafa yerden ayağın üstüne çıkar; gece ışığa giren figür açılır, çıkan söner.
func test_projektor_gorunusu() -> void:
	await _projektorlu()
	var y := o.yapilar[&"PR"]
	y.seviye = 0
	var yuk: float = o.B.is_yuku[&"PR"]
	var boy: Array[float] = []
	for oran: float in [0.1, 0.85, 0.99]:
		y.kalan = yuk * (1.0 - oran)
		y.tazele()
		await bekle(0.05)
		boy.append(o.projektor._kafa.position.y)
		dogru(o.projektor.visible and not o.projektor._huzme.visible and not o.projektor._kol.visible, "kaba inşaatta ışık ve kol yok")
	dogru(boy[0] > -20.0 and boy[1] < boy[0] and boy[1] > boy[2] and is_equal_approx(boy[2], Projektor.KAFA.y), "kafa sonradan kaldırılır: %s" % [boy])
	y.kalan = 0.0
	y.seviye = 1
	y.tazele()
	_gece_kur()
	var z := o.zombi_yap(500.0, &"iri")
	z.set_process(false)
	await bekle(0.5)
	dogru(z.cizim.self_modulate.r > 1.5 and o.projektor._huzme.visible, "ışıkta açılır")
	o.projektor.cevir(-1)
	await bekle(0.5)
	esit(z.cizim.self_modulate, Color.WHITE, "karanlıkta söner")


func test_isik_yavaslatir() -> void:
	await _projektorlu()
	_gece_kur()
	for tur: StringName in [&"yuruyen", &"kosan", &"tukuren", &"iri"]:
		var a := o.zombi_yap(645.0, tur)
		var b := o.zombi_yap(-645.0, tur)
		var oran: float = o.A.isik_hiz.get(tur, o.A.isik_hiz[&""])
		dogru(is_equal_approx(a.hizi(), b.hizi() * oran) and oran < 1.0, "%s ışıkta yavaş" % tur)
		await bekle(1.0)
		dogru(645.0 - a.position.x < (645.0 + b.position.x) * (oran + 0.12), "%s gerçekten az yol alır" % tur)
		for z: Zombi in [a, b]:
			o.zombiler.erase(z)
			z.queue_free()


## Karanlıkta mermi seker, ışıkta gözünü kapatır ve normal hasar alır.
func test_iri_isikta_savunmasiz() -> void:
	await _projektorlu()
	_gece_kur()
	var say := func(x: float) -> int:
		var z := o.zombi_yap(x, &"iri")
		z.set_physics_process(false)
		var n := 0
		while not z.oldu and n < 99:
			z.vuruldu(null)
			n += 1
		return n
	var isik: int = say.call(500.0)
	var karanlik: int = say.call(-500.0)
	esit(isik, 8, "ışıkta sekiz isabet")
	dogru(karanlik >= isik * 3, "karanlıkta en az üç katı: %d" % karanlik)
	var z := o.zombi_yap(560.0, &"iri")
	await bekle(0.3)
	esit(z.cizim.animation, &"walk_goz", "ışıkta gözünü kapatır")
	o.lider.position.x = 400.0
	await bekle(0.2)
	dogru(not o.ece.soylenen.has(&"iri") and o.iri_yani() == 0, "ışık zaten ondayken uyarı yok")
	o.projektor.cevir(-1)
	await bekle(0.2)
	esit(z.cizim.animation, &"walk", "ışık gidince açar")
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"iri"), 6.0), "karanlıktayken Kemal seslenir")
	o._sabah()
	dogru(z.oldu or z.kaciyor or z.aydinlikta(), "gündüz mermi sekmez")


## Duvarı geçip kapıya dayanan İri de baktığı yanda ışıktadır: iki kapıda da savunmasızdır.
func test_iri_kapida() -> void:
	await _projektorlu()
	_gece_kur()
	for yan: int in [1, -1]:
		kur([&"DE" if yan > 0 else &"DW"])
		o.yapilar[&"DE" if yan > 0 else &"DW"].seviye = 0
		var z := o.zombi_yap(yan * 130.0, &"iri")
		o.projektor.yan = -yan
		dogru(await olana_dek(func() -> bool: return absf(z.position.x) <= 74.5, 8.0) and not z.aydinlikta(), "%d: kapıya varır, ışık öbür yanda" % yan)
		o.projektor.cevir(yan)
		await bekle(o.A.projektor_donus + 0.3)
		dogru(z.aydinlikta() and z._parlak > 0.5, "%d: çevrilince kapıda da ışıkta" % yan)
		for i in 8:
			z.vuruldu(null)
		dogru(z.oldu, "%d: sekiz isabette düşer" % yan)


## Projektörün başında bekleyen, İri'yi görmeden haber alır: söz ve Kemal'in parmağı duvar vurulmadan gelir.
func test_iri_haberi() -> void:
	await _projektorlu()
	_gece_kur()
	var l := o.yoldasi(&"kemal")
	for ad: StringName in [&"DE", &"DW"]:
		var yan := signi(int(o.yapilar[ad].position.x))
		o.ece.soylenen.erase(&"iri")
		o.projektor.yan = -yan
		o.lider.position.x = o.projektor.position.x
		o.kamera_atla()
		var can := o.yapilar[ad].can
		var z := o.zombi_yap(yan * 860.0, &"iri")
		await bekle(0.3)
		dogru(not o.ece.soylenen.has(&"iri"), "%s: daha uzakta" % ad)
		dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"iri"), 5.0) and not o.gorunur_mu(z.position.x), "%s: ekranda değilken seslenir" % ad)
		dogru(o.yapilar[ad].can == can and absf(z.position.x - o.yapilar[ad].position.x) > 200.0, "%s: duvara varmadan" % ad)
		await bekle(0.1)
		dogru(l.cizim.animation == &"point" and l.yon == yan, "%s: Kemal o yanı gösterir" % ad)
		o.projektor.cevir(yan)
		await bekle(0.3)
		dogru(l.cizim.animation != &"point", "%s: dönünce indirir" % ad)
		o.zombiler.erase(z)
		z.queue_free()


## Projektör yokken ışık istenir; "çevir" sözü kurulduktan sonraya kalır.
func test_iri_isiksiz() -> void:
	await _projektorlu()
	o.yapilar[&"PR"].seviye = 0
	_gece_kur()
	o.zombi_yap(700.0, &"iri")
	await bekle(1.0)
	dogru(o.ece.soylenen.has(&"isiksiz") and not o.ece.soylenen.has(&"iri"), "kurulmamışken ışık ister")
	o.projektor.yan = -1
	o.yapilar[&"PR"].seviye = 1
	await bekle(0.3)
	dogru(o.ece.soylenen.has(&"iri"), "kurulunca çevirmeyi söyler")


## Kol dönerken de liderin önündedir: basış yürütmez, yeniden çevirmek için beklemek yeter.
func test_kol_donerken() -> void:
	await _projektorlu()
	var p := o.projektor
	ode(p.position.x, 6)
	dogru(await olana_dek(func() -> bool: return p.yan == -1, 2.0), "döner")
	bas(girdi.ode_yeri, false, 1)
	await bekle(0.2)
	girdi.ode_acik = o.lider.odeme_hedefi() != null       # arayüzün her karede yaptığı
	bas(girdi.ode_yeri, true, 1)
	await bekle(0.8)
	dogru(girdi.ode and girdi.yon == 0 and p.yan == -1 and p.odeme.tut == 0.0, "dönerken ikinci basış yürütmez, çevirmez")
	esit(o.lider.position.x, p.position.x, "kolun yanında kalır")
	dogru(await olana_dek(func() -> bool: return p.yan == 1, 2.5), "dönüş bitince geri çevrilir")
	bas(girdi.ode_yeri, false, 1)


func test_varista_sandik_acilmaz() -> void:
	await _bolge3(GELEN_3, false)
	o.arac.position.x = o.sandiklar[0].position.x - 10.0
	await bekle(0.5)
	dogru(o.varis and o.arac.position.x > o.sandiklar[0].position.x and o.sandiklar[0].hurda == o.B.sandik.values()[0] and o.hurdalar.size() == o.B.yol_hurdasi.size(), "araçla geçerken açılmaz")


## Kamyona henüz ödenemiyorken Kemal parça istemez, eve yöneltir.
func test_kemal_erken_sozu() -> void:
	for seviye in [1, 2]:
		await _bolge3()
		o.yapilar[&"K"].seviye = seviye
		var l := o.yoldasi(&"kemal")
		o.lider.position.x = o.B.yoldas_x + 40.0
		l.cik()
		dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"kapi"), 4.0), "%d: konuşur" % seviye)
		esit(o.ece.soylenen.has(&"kapi_erken"), seviye < 2, "%d. karargâhta sözü" % seviye)
		await bekle(0.1)
		esit(o.arac.odeme.acik.call(), seviye >= 2, "%d: kamyon o zaman ödenir" % seviye)


func test_iri_duvar_kirar() -> void:
	await _projektorlu()
	_gece_kur()
	o.projektor.yan = -1
	var d := o.yapilar[&"DE"]
	var can := d.can
	var z := o.zombi_yap(d.position.x + 60.0, &"iri")
	dogru(await olana_dek(func() -> bool: return z.cizim.animation == &"attack", 10.0) and d.can == can, "önce yumrukları kalkar")
	dogru(await olana_dek(func() -> bool: return d.can < can, 0.5), "sonra duvara vurur")
	esit(d.can, can - o.A.iri_vurus, "bir vuruşu dört zombininki kadar")
	var t := o.t
	dogru(await olana_dek(func() -> bool: return d.seviye == 0, 40.0), "duvarı kırar: %.0f sn" % (o.t - t))
	var x := z.position.x
	await bekle(o.A.iri_soluk * 0.6)
	dogru(absf(z.position.x - x) < 6.0, "kırınca soluklanır")
	dogru(await olana_dek(func() -> bool: return z.position.x < x - 40.0, 12.0), "sonra karargâha yürür")


func test_iri_geceleri() -> void:
	var b := load(Bolge.YOL % 3) as Bolge
	var say := func(g: int, yuva := true) -> Array: return b.dalga(g, yuva).filter(func(q: Array) -> bool: return q[2] == &"iri")
	esit([say.call(1).size(), say.call(2).size(), say.call(3).size(), say.call(4).size(), say.call(5).size()], [0, 0, 1, 1, 2], "İri sayıları")
	for g in range(3, 13):
		var l: Array = say.call(g)
		dogru(l.size() <= b.iri.z and b.agir_yan(b.dalga(g)) == l[0][1], "%d. gece işaret ilk İri'nin yanı" % g)
		if g > b.dalgalar.size():
			dogru(say.call(g, false).all(func(q: Array) -> bool: return q[1] == -b.yuva_yani), "%d. gece yuvasız araç yanından" % g)
	var once := b.dalga(1).size()
	for g in range(2, 13):                                  # zorluk tek geceye yığılmaz
		for gelen: int in [0, 4]:
			var n := b.dalga(g, true, false, gelen).size()
			var artis := n - b.dalga(g - 1, true, false, gelen).size()
			dogru(artis >= 0 and (artis <= 14 or g >= b.sert_gun), "%d. gece %d fazla" % [g, artis])
	dogru(once <= 4, "ilk gece hafif")


## Akşam ağır yandan adım duyulur, Kemal oraya döner; ışık hangi yana bakarsa baksın.
func test_isaret() -> void:
	await _projektorlu()
	o.gun = 4
	o.t = o.B.gun_uzunlugu(4) - o.A.isaret_ani - 1.0
	dogru(not o.isaret_vakti(), "daha erken")
	await bekle(2.0)
	dogru(o.isaret_vakti() and o._isaret >= 1, "adım duyulur")
	var l := o.yoldasi(&"kemal")
	dogru(l.cizim.animation == &"point" and l.yon == o.agir_yan(), "Kemal ağır yanı gösterir")
	await bekle(3.0)
	esit(o._isaret, o.A.isaret_sayisi, "üç adım")


## İki fıçı: ikincisi 4. gün satılır; ikisi asılmadan bayrak yok.
func test_iki_fici() -> void:
	await _projektorlu()
	kur([&"K"])
	for i in 4:
		kisi(Kisi.SILAH)
	var fi := o.yapilar[&"FI"]
	o.gun = 3
	dogru(o.yapi_acik(fi), "birinci fıçı")
	esit(fi.is_adi(), &"FI", "bedeli birincinin")
	kur([&"FI"])
	dogru(not o.yapi_acik(fi) and not o.baskin.hazir(), "3. gün ikincisi yok, bayrak da")
	o.gun = 4
	dogru(o.yapi_acik(fi) and fi.is_adi() == &"FI2" and fi.satar() == &"", "4. gün ikinci fıçı")
	kur([&"FI"])
	dogru(o.baskin.hazir() and fi.satar() == &"BA", "ikisi olunca bayrak")
	await bekle(0.1)
	_dunyayi_yenile_2(3)
	dogru(o.yapilar[&"FI"].seviye == 2 and o.baskin.hazir(), "kayda girer")


## Baskında Kemal ışıkları yakar; o yoksa baskın karanlıkta da yapılır.
func test_kapi_isigi() -> void:
	await _projektorlu()
	o.yuva_uyandi()
	dogru(o.kapi_isigi and o.isikta(o.B.yuva_x - 200.0) and not o.isikta(o.B.yuva_x - o.B.kapi_isigi - 20.0), "ağzın önü aydınlanır")
	dogru(o._direkler.all(func(d: Sprite2D) -> bool: return d.visible), "direkler yanar")
	o.yuva_yatisti()
	dogru(not o.kapi_isigi, "baskın bırakılınca söner")
	await _bolge3()
	o.yuva_uyandi()
	dogru(not o.kapi_isigi, "Kemal hangardaysa yanmaz")


## Üç parça art arda ödenir, Kemal gündüz takar, kamyonu kapıya getirir; gelenlerle 4. bölgeye giriş yazılır.
func test_b3_arac_ve_gidis() -> void:
	await _projektorlu()
	kur([&"K"])
	o.gun = 5
	o.t = 0.0
	var l := o.yoldasi(&"kemal")
	for i in 3:
		ode(o.B.arac_x, 20)
		dogru(await olana_dek(func() -> bool: return o.arac.odenen == i + 1, 6.0), "%d. parça beklemeden ödenir" % (i + 1))
		bas(girdi.ode_yeri, false, 1)
		await bekle(0.1)
	dogru(not o.arac.odeme.acik.call() and o.arac.asama == 0, "ödenecek parça kalmadı, iş duruyor")
	_dunyayi_yenile_2(3)
	l = o.yoldasi(&"kemal")
	esit(o.arac.odenen, 3, "ödenen kayda girer")
	dogru(await olana_dek(func() -> bool: return o.arac.asama >= 1, 80.0), "Kemal takar")
	o.t = o.B.gun_uzunlugu(o.gun) - o.A.isaret_ani - 10.0
	var asama := o.arac.asama
	dogru(await olana_dek(func() -> bool: return absf(l.position.x) < 1700.0, 12.0) and o.arac.asama == asama, "akşama eve döner, iş yarım kalır")
	o.t = 0.0
	dogru(await olana_dek(func() -> bool: return o.arac.usta_surer, 110.0), "biter, direksiyona geçer")
	await bekle(0.2)
	dogru(not l.visible and not o.arac.kapida(), "kamyonu o sürer")
	_dunyayi_yenile_2(3)
	l = o.yoldasi(&"kemal")
	await bekle(0.5)
	dogru(o.arac.usta_surer and not l.visible and o.arac._baslar[6].visible and not o.arac.kapida(), "kaydedip dönünce de o sürer")
	dogru(await olana_dek(o.arac.kapida, 40.0) and not o.arac.usta_surer and l.visible, "kapıya getirir, iner")
	o.yuvayi_yik(o.B.yuva_x)
	esit(o.projektor.yan, -1, "yuva yıkılınca ışık araç yanına döner")
	dogru(not o.projektor.odeme.acik.call(), "kol kapanır")
	o.arac.yolcular.assign([Kisi.SILAH, Kisi.CEKIC])
	o.t = 0.0
	dogru(await olana_dek(func() -> bool: return o.yoldaslar.all(func(y: Yoldas) -> bool: return y.bindi), 30.0), "Leyla ve Kemal kendileri biner")
	esit(o.arac.bos_koltuk(), 2, "koltuk tutmazlar")
	o.yola_cik()
	esit(o.projektor.yan, 1, "projektör yola çevrilir")
	dogru(await olana_dek(func() -> bool: return not o.giris.is_empty(), 60.0), "gider")
	var d := o.durum()
	dogru(d.bolge == 4 and d.giris.yolcular.size() == 2 and d.giris.gelenler == ["leyla", "kemal"] and d.giris.ogrenilen == ["RE", "PR"], "4. bölgeye giriş durumu: %s" % d)


## Projektör ve Kemal yeri olan her sonraki bölgede çalışır; yeri olmayan bölgede sessizce yoktur.
func test_projektor_baska_bolgede() -> void:
	o.queue_free()
	o = Oyun.new()
	o.B = o.B.duplicate(true)
	o.B.yer[&"PR"] = -112.0
	o.B.bedel[&"PR"] = 8
	o.B.is_yuku[&"PR"] = 24.0
	o.girdi = girdi
	add_child(o)
	girdi.reparent(o)
	o.yeni({yolcular = ["cekic"], canta = 0.0, gelenler = ["leyla", "kemal"], ogrenilen = ["RE", "PR"]})
	kur([&"K"])
	dogru(o.yapi_acik(o.yapilar[&"PR"]), "projektör burada da kurulur")
	kur([&"PR"])
	_gece_kur()
	dogru(o.isikta(500.0), "yanar")
	var l := o.yoldasi(&"kemal")
	dogru(await olana_dek(func() -> bool: return absf(l.position.x - o.projektor.position.x) < 60.0, 30.0), "Kemal başında durur")
	await _bolge2({yolcular = [], canta = 0.0, gelenler = ["kemal"], ogrenilen = ["PR"]})
	dogru(o.projektor == null and not o.isikta(500.0) and not o.isaret_vakti(), "yeri yoksa yoktur")
	await bekle(0.5)


func test_bolge3_sozleri_kisa() -> void:
	var b: Bolge = load(Bolge.YOL % 3)
	for s: StringName in b.sozler:
		dogru(b.sozler[s].length() <= 40, "%s kısa" % s)
	esit(b.sozler.size() - 1, 10, "en çok on söz duyulur: kapıda `kapi` ile `kapi_erken`den biri")
	for x: float in b.kamp.keys() + b.sandik.keys():
		dogru(absf(x - b.yoldas_x) > 440.0, "hangardan uzak: %d" % x)


## 2.2.0-2.5.0'ın gerçek kayıtları (`tests/kayitlar`): ara kayıtlar ve bölge sonları "Devam" ile açılır ve sürer.
func test_eski_surum_kayitlari() -> void:
	for v: Array in [["220_bolge1_gun4", 1, false], ["220_bolge1_sonu", 2, true], ["220_bolge2_gun5", 2, false], ["220_bolge2_sonu", 3, true], ["230_bolge3_gun5", 3, false], ["230_bolge3_sonu", 4, true], ["240_bolge4_gun4", 4, false], ["240_bolge4_sonu", 5, true], ["250_bolge1_gun5", 1, false]]:
		Kayit.sil()
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/kayitlar/%s.json" % v[0]), ProjectSettings.globalize_path(Kayit.yol))
		var d := Kayit.oku()
		var a := Ana.new()
		add_child(a)
		await bekle(0.2)
		a.arayuz.secenek(&"devam").pressed.emit()
		await bekle(1.0)
		dogru(not a.oyun.vitrin and a.oyun.B.no == v[1] and a.oyun.varis == v[2] and not a.oyun.bitti, "%s açılır" % v[0])
		if v[2]:
			dogru(a.oyun.arac.yolcular.size() == (d.giris.yolcular as Array).size() and a.oyun.lider.canta == int(d.giris.canta), "%s: gelenler ve çanta" % v[0])
		else:
			dogru(a.oyun.gun == int(d.gun) and a.oyun.koylu_sayisi() > 0 and a.oyun.yuva_yok == d.yuva_yok, "%s: gün, kişiler, yuva" % v[0])
		a.queue_free()
		await bekle(0.1)
	Kayit.sil()


## `Manzara.KIRP` yalnız boş ya da öndeki dolu katmanın örttüğü satırları atar. Çizim değişince burada görünür.
func test_katman_kirpma() -> void:
	for klasor: String in Manzara.KIRP:
		var t: Dictionary = Manzara.KIRP[klasor]
		var ortu := 999                                     # öndeki katmanların tam opak olmaya başladığı en yüksek y
		for i in range(Manzara.tablo(klasor).size() - 1, -1, -1):
			var k: Array = Manzara.tablo(klasor)[i]
			if k[0] == "zemin":
				continue
			var yol := "res://assets/%s/%s.png" % [klasor, k[0]]
			var img := Image.load_from_file(ProjectSettings.globalize_path(yol if FileAccess.file_exists(yol) else "res://assets/ortam/%s.png" % k[0]))
			var tepe: int = k[2] - img.get_height()
			var dolu := img.get_used_rect()
			dogru(t[k[0]][0] <= dolu.position.y, "%s/%s: üstten dolu satır atılmaz" % [klasor, k[0]])
			dogru(t[k[0]][1] >= mini(dolu.end.y, ortu - tepe), "%s/%s: alttan görünen satır atılmaz" % [klasor, k[0]])
			if String(k[0]).begins_with("orman") or k[0] == "uzak":
				var y := img.get_height()
				while y > 0 and range(img.get_width()).all(func(x: int) -> bool: return img.get_pixel(x, y - 1).a >= 1.0):
					y -= 1
				ortu = mini(ortu, tepe + y)
		dogru(t.gok >= ortu, "%s: gökyüzü dolu dağların arkasında biter" % klasor)


# --- 4. bölge ---

const GELEN_4 := {yolcular = ["silah", "silah", "cekic", "cekic"], canta = 0.0, gelenler = ["leyla", "kemal"], ogrenilen = ["RE", "PR"]}


func _bolge4(gelen := GELEN_4, inis := true) -> void:
	await _bolge2(gelen, inis, 4)


## Karargâh 2, tezgâhlar, iki duvar, projektör; lider ortada, elinde mermi yok.
func _evli() -> void:
	await _bolge4()
	kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"PR"])
	o.lider.position.x = 0.0
	o.lider.mermi = 0


func _kapak(ad: StringName, can := -1) -> Boru:
	var b := o.yapilar[ad] as Boru
	b.seviye = 1
	b.can = can if can >= 0 else b.en_cok_can()
	b.tazele()
	return b


## Dalgasız gece: yalnız borular işler, kimse ateş etmez.
func _boru_gecesi(gun: int) -> void:
	for k in o.kisiler:
		k.set_physics_process(false)
	o.gun = gun
	o._gece_basla()
	o._dalga = 999
	o.lider.mermi = 0


func _borudan() -> Array[Zombi]:
	return o.zombiler.filter(func(z: Zombi) -> bool: return z.borudan)


## Kamyon bozulmadan yanaşır; Leyla ve Kemal iner, Selim kapısının ardında kalır.
func test_b4_varis() -> void:
	var soz := []
	await _bolge4(GELEN_4, false)
	o.konus.connect(func(s: String, _k: Node2D, _t: bool) -> void: soz.append(s))
	dogru(o.varis and o.arac.yolcular.size() == 4 and o.arac._buhar == null, "kamyon yolda, buharı yok")
	o.arac.position.x = o.B.durak() + 120.0
	await bekle(0.3)
	dogru(not o.arac._tekledi, "motor teklemez")
	dogru(await olana_dek(func() -> bool: return o.koylu_sayisi() == 4 and o.arac._tasinan.is_empty(), 9.0), "dördü iner")
	dogru(soz.has(o.B.sozler[&"vardik"]), "Kemal rayı gösterir")
	dogru(o.arac.position.x == 620.0 and o.arac.visible and o.yoldasi(&"kemal").visible and o.yoldasi(&"selim").hal == Yoldas.KAPALI, "Kemal iner, Selim kapalı")
	dogru(not o.yapilar.has(&"KW") and not o.yapilar.has(&"XE") and o.borular.size() == 2, "ikinci kule ve dış duvar yok, iki ağız var")
	esit(o.gelen_sayi, 2, "geceyi gelen silahlılar büyütür")
	var once := JSON.stringify(o.durum())
	_dunyayi_yenile_2(4)
	esit(JSON.stringify(o.durum()), once, "kayıt aynı dünyayı kurar")


func test_b4_sifir_kisiyle_varis() -> void:
	await _bolge4({yolcular = [], canta = 0.0})
	esit(o.gelen_sayi, -1, "geceleri seyrektir")
	dogru(o.koylu_sayisi() == 3 and o.rol_sayisi(Kisi.BOS) == 3, "üç kişi bekler")
	dogru(o.usta_kapali() == false and o.yoldasi(&"selim") != null, "yoldaşsız da açılır")
	kur([&"K", &"CT"])
	o.lider.position.x = 0.0
	o.gun = 2
	await bekle(1.0)
	_boru_gecesi(2)
	dogru(await olana_dek(func() -> bool: return not _borudan().is_empty(), 45.0), "gece işler")


## 2.3.0'ın 3. bölge sonu kaydı burayı açar; kaybeden de varıştan, kapaksız başlar.
func test_b4_kaybeden_varistan() -> void:
	Kayit.yaz({surum = 3, bolge = 4, giris = GELEN_4})
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	for tur in 2:
		a.arayuz.secenek(&"devam").pressed.emit()
		await bekle(0.3 + 0.6 * tur)
		var u := a.oyun
		dogru(u.B.no == 4 and u.varis and u.arac.yolcular.size() == 4 and u.lider.canta == 0, "tur %d: varışla açılır" % tur)
		dogru(u.borular.all(func(b: Boru) -> bool: return b.seviye == 0) and u.komsular.is_empty() and not u.arac.kart and u.yoldasi(&"selim").hal == Yoldas.KAPALI, "tur %d: kapak, komşu ve kart baştan" % tur)
		dogru(u.ogrenilen == [&"RE", &"PR"] and u.yoldaslar.size() == 3, "tur %d: öğrenilenler ve yoldaşlar durur" % tur)
		u.arac.atla()
		await olana_dek(func() -> bool: return not u.varis and u.arac._tasinan.is_empty(), 5.0)
		u.borular[0].seviye = 1
		u.komsu_gel()
		u.arac.kart_tak()
		a._kaydet()
		u.kaybet()
		await bekle(2.4)
	a.queue_free()
	Kayit.sil()


## Altı hurdaya üç silahlı gelir, ışığın bakmadığı yanı tutar, sabah döner; ertesi gün yeniden ödenir.
func test_komsu_gelir_ve_doner() -> void:
	await _evli()
	var s := o.yoldasi(&"selim")
	ode(o.B.yoldas_x, 10)
	dogru(await olana_dek(func() -> bool: return o.komsular.size() == 3, 5.0), "üçü gelir")
	bas(girdi.ode_yeri, false, 1)
	esit(o.lider.canta, 4, "altı hurda")
	dogru(o.ece.soylenen.has(&"kapi") and s.hal == Yoldas.KAPALI, "Selim gözün ardından konuşur, çıkmaz")
	dogru(not s.odeme.acik.call(), "günde bir kez")
	esit(o.koylu_sayisi(), 4, "nüfusa sayılmaz")
	esit(o.saglam_sayisi(Kisi.SILAH), 2, "askıya sayılmaz")
	await bekle(2.0)
	var once := JSON.stringify(o.durum())
	_dunyayi_yenile_2(4)
	esit(JSON.stringify(o.durum()), once, "yoldayken kaydedilen aynı döner")
	dogru(o.komsular.size() == 3 and not o.yoldasi(&"selim").odeme.acik.call(), "kayıtta tutulmuştur")
	dogru(await olana_dek(func() -> bool: return o.komsular.all(func(k: Komsu) -> bool: return k.durgun() and k.position.x < 900.0), 20.0), "kamyonun yanında bekler")
	for yan: int in [1, -1]:
		o.projektor.yan = yan
		_gece_kur()
		o.komsu_gunu = o.gun
		o._dalga_listesi = []
		o.t = 0.0
		for b in o.borular:
			b.sus()
		dogru(await olana_dek(func() -> bool: return o.komsular.all(func(k: Komsu) -> bool: return k.position.x * yan < -250.0 and k.durgun()), 12.0), "ışık %d yanında, komşu öbür yanda" % yan)
		var d := absf(o.komsular[0].position.x - o.komsular[1].position.x)
		dogru(absf(d - 24.0) < 1.0, "yan yana dururlar")
		o.gece = false
	o._sabah()
	dogru(not o.komsular[0].gorevde() and o.yoldasi(&"selim").odeme.acik.call(), "sabah işi biter, yeniden ödenebilir")
	dogru(await olana_dek(func() -> bool: return o.komsular.is_empty(), 35.0), "fabrikaya döner")


func test_komsu_vakti() -> void:
	await _evli()
	var s := o.yoldasi(&"selim")
	o.t = o.B.gun_uzunlugu(o.gun) - 16.0
	dogru(s.odeme.acik.call(), "akşama 16 sn kala ödenir")
	o.t += 2.0
	dogru(not s.odeme.acik.call(), "14 sn kala kapı kapalı")
	o.t = 0.0
	o.komsu_gel()
	o.komsular[0].vurul()
	o.gun += 1
	o.komsu_gel()
	esit(o.komsular.filter(func(k: Komsu) -> bool: return k.gorevde()).size(), 3, "dönerken yeniden tutulursa üç kişi olur, altı değil")
	for k in o.kisiler:
		k.yan = -1
	o.yapilar[&"PR"].seviye = 0
	esit(o.komsu_yani(), 1, "projektör yokken silahlımızın az olduğu yana gider")


## Vurulan kampa ya da revire gitmez, alet düşürmez; feneri söner, evine döner.
func test_komsu_vurulur() -> void:
	await _evli()
	o.yapilar[&"RE"].seviye = 1
	_gece_kur()
	o.komsu_gel()
	o._dalga_listesi = []
	for k in o.komsular:
		k.position.x = 440.0 - 40.0 * o.komsular.find(k)
	o.zombi_yap(o.komsular[0].position.x + 10.0, &"yuruyen").can = 99
	var once := o.kisiler.size()
	dogru(await olana_dek(func() -> bool: return o.komsular[0].yarali, 4.0), "zombi vurur")
	await bekle(0.2)
	dogru(not o.komsular[0]._fener.visible and o.aletler.is_empty() and o.kisiler.size() == once and o.bos_yatak() == 0, "fener söner, alet düşmez, yatak tutmaz")
	_dunyayi_yenile_2(4)
	esit(o.komsular.size(), 2, "kayıtta iki kişi kalır")


## Tükürük komşuyu da vurur.
func test_tukuruk_komsuyu_vurur() -> void:
	await _evli()
	for k in o.kisiler:
		k.position.x = 0.0
	o.komsu_gel()
	o.komsular[0].position.x = -300.0
	o._tukuruk_dustu(-300.0, 1.0)
	dogru(o.komsular[0].yarali and not o.komsular[1].yarali, "yalnız o vurulur")


## 1. gece yalnız ses; 2. gece kalından bir yürüyen: duvarı görmez, insanı kovalamaz, karargâha vurur.
func test_boru_acilir() -> void:
	await _evli()
	var sesler := []
	o.olay.connect(func(ad: StringName, ne: StringName) -> void:
		if ad == &"boru_ses":
			sesler.append(ne))
	_boru_gecesi(1)
	await bekle(16.0)
	dogru(sesler.size() == 6 and _borudan().is_empty() and o.ece.soylenen.has(&"boru"), "ilk gece yalnız iki ağızdan ses")
	dogru(not o.yapi_acik(o.yapilar[&"KP1"]), "ilk gün kapak ödenmez")
	o.gece = false
	_boru_gecesi(2)
	var s := o.kisiler.filter(func(k: Kisi) -> bool: return k.rol == Kisi.SILAH)
	s[0].position.x = -330.0
	s[1].position.x = -340.0
	o.lider.position.x = 400.0
	dogru(await olana_dek(func() -> bool: return _borudan().size() == 1, 42.0), "2. gece biri çıkar")
	var z := _borudan()[0]
	dogru(z.tur == &"yuruyen" and z.position.x > -260.0 and z.position.x < -200.0, "kalın ağızdan, evin içinde")
	var x := z.position.x
	await bekle(0.5)
	esit(z.position.x, x, "önce doğrulur")
	var can := o.yapilar[&"K"].can
	dogru(await olana_dek(func() -> bool: return o.yapilar[&"K"].can < can, 12.0), "karargâha vurur")
	esit(o.yapilar[&"DE"].can, 30, "duvara dokunmaz")
	dogru(z.position.x > -80.0 and s[0].rol == Kisi.SILAH, "yakındakini kovalamaz")
	await bekle(o.A.vurus_ara * 2.0 + 0.05)
	esit(o.yapilar[&"K"].can, can - 3, "1,2 saniyede bir vurur")
	_dunyayi_yenile_2(4)
	dogru(_borudan().size() == 1, "içeri giren kayda girer")


## Yolunda durana vurur.
func test_iceri_giren_yolundakini_vurur() -> void:
	await _evli()
	_boru_gecesi(2)
	o.lider.position.x = 300.0
	var k := o.kisiler.filter(func(q: Kisi) -> bool: return q.rol == Kisi.SILAH)[0] as Kisi
	k.position.x = -150.0
	o.borular[0]._cikar(&"yuruyen", false)
	dogru(await olana_dek(func() -> bool: return k.rol == Kisi.BASIBOS, 8.0), "yoluna duran aletliyi vurur")


func test_boru_sayilari() -> void:
	var b: Bolge = load(Bolge.YOL % 4)
	var l := []
	for g in range(1, 10):
		l.append([b.boru(g, false), b.boru(g, true)])
	esit(l[1], [[40.0, 1], [40.0, 0]], "2. gece")
	esit(l[2], [[14.0, 3], [36.0, 1]], "3. gece kalın önce")
	esit(l[3], [[36.0, 4], [14.0, 3]], "4. gece ince önce")
	esit(l[8], [[14.0, 7], [36.0, 7]], "8. geceden sonra yedişer")
	esit(b.dalgalar.map(func(d: Array) -> int: return d.size()), [4, 9, 22, 30, 31, 45], "duvara gelen")
	esit(range(1, 9).map(func(g: int) -> int: return b.agir_yan(b.dalga(g))), [-1, -1, -1, 1, -1, 1, 1, -1], "ağır yanlar")
	for g in range(2, 9):
		dogru(b.dalga(g, true, false, -1).size() < b.dalga(g).size() * 0.8, "gece %d: kimsesiz gelene seyrek" % g)
		esit(b.dalga(g, true, false, -1).filter(func(q: Array) -> bool: return q[2] == &"iri").size(), b.dalga(g).filter(func(q: Array) -> bool: return q[2] == &"iri").size(), "gece %d: İri eksilmez" % g)
	for g in range(4, 16):
		dogru(b.dalga(g).filter(func(q: Array) -> bool: return q[2] == &"iri").size() <= 2, "gece %d: en çok iki İri" % g)
		dogru(b.dalga(g).all(func(q: Array) -> bool: return q[2] != &"tukuren" or q[1] == -1), "gece %d: Tüküren yalnız batıdan" % g)


## Kapak: bir kez ödenir, çekiçli takar; zorlanınca aşınır, biterse açılır ama ödenmiş kalır, sabah onarılır.
func test_kapak_takilir_ve_onarilir() -> void:
	await _evli()
	var b := o.yapilar[&"KP1"] as Boru
	o.gun = 2
	for k in o.kisiler:
		if k.rol == Kisi.CEKIC:
			k.position.x = -200.0
	ode(b.position.x, 5)
	dogru(await olana_dek(func() -> bool: return b.kalan > 0.0, 5.0), "beş hurdayla ödenir")
	bas(girdi.ode_yeri, false, 1)
	esit(o.lider.canta, 0, "beş hurda")
	dogru(o.ece.soylenen.has(&"iki_agiz"), "Kemal sorar")
	dogru(await olana_dek(b.kapali, 20.0) and b.can == o.A.kapak_can, "çekiçli takar")
	_boru_gecesi(3)
	o.t = 9.0
	b.gece_kur(9.0)
	dogru(await olana_dek(func() -> bool: return b._zorlayan.size() == 3, 14.0), "üçü zorlar")
	dogru(await olana_dek(func() -> bool: return not b.bekler(), 14.0), "sonra döner")
	esit(b.can, o.A.kapak_can - 3 * o.A.kapak_vurus, "sekizer vuruş")
	esit(b._ana.frame, 1, "cıvatası düşmüştür")
	dogru(_borudan().all(func(z: Zombi) -> bool: return z.position.x > 0.0), "kapalı ağızdan kimse çıkmaz")
	_dunyayi_yenile_2(4)
	b = o.yapilar[&"KP1"]
	dogru(b.can == o.A.kapak_can - 3 * o.A.kapak_vurus and b.seviye == 1, "dayanım kayda girer")
	b.can = 4
	b._zorlayan.append([&"yuruyen", 8, 0.0, false])
	dogru(await olana_dek(func() -> bool: return not b.kapali(), 6.0), "biter, açılır")
	await bekle(0.1)
	esit(_borudan().filter(func(z: Zombi) -> bool: return z.position.x < 0.0).size(), 1, "zorlayan çıkar")
	dogru(b._ana.visible and b._ana.frame == 2 and not b.odeme.acik.call(), "sarkar, yeniden ödenmez")
	_dunyayi_yenile_2(4)
	b = o.yapilar[&"KP1"]
	dogru(b.seviye == 1 and b.can == 0 and not b.kapali(), "açık hâli kayda girer")
	for z: Zombi in o.zombiler.duplicate():
		z.vuruldu(null)
		z.can = 0
		z.vuruldu(null)
	o._sabah()
	dogru(await olana_dek(func() -> bool: return b.can == o.A.kapak_can, 35.0), "sabah parasız onarılır")


func test_kapak_cekicsiz_onarilmaz() -> void:
	await _bolge4({yolcular = ["silah"], canta = 0.0, gelenler = ["kemal"], ogrenilen = []})
	kur([&"K"])
	o.gun = 3
	var b := _kapak(&"KP2", 0)
	await bekle(6.0)
	esit(b.can, 0, "çekiçli yoksa açık kalır")


## Zombi çıkmak üzereyken kapak biterse o da kapağa vurur; gece, zorlayan varken bitmez.
func test_kapak_son_anda() -> void:
	await _evli()
	_boru_gecesi(2)
	o._dalga_listesi = []
	o.t = 60.0
	var b := o.borular[0]
	b._sira = [[0.4, &"yuruyen", false]]
	b.kalan = 0.1
	b.calis(1.0, null)
	await bekle(0.6)
	dogru(b.kapali() and b._zorlayan.size() == 1 and _borudan().is_empty(), "kapağa çarpar")
	dogru(o.gece and is_inf(o._tan), "gece sürer")


## Yuva uyanınca açık ağız evin içine verir, kapalı ağız için biri duvara gelir. Kemal evde kalır.
func test_baskinda_borular() -> void:
	for kapali: bool in [false, true]:
		await _evli()
		if kapali:
			_kapak(&"KP1")
			_kapak(&"KP2")
		for k in o.kisiler:
			k.set_physics_process(false)
		o.yuva_uyandi()
		await bekle(4.5)
		esit(_borudan().size(), 0 if kapali else 3, "içeri çıkan (kapalı: %s)" % kapali)
		esit(o.zombiler.filter(func(z: Zombi) -> bool: return z.akin and not z.borudan and z.position.x > 900.0).size(), 2 if kapali else 0, "doğudan gelen")
		o.baskin.evre = Baskin.YURU
		dogru(not o.yoldasi(&"kemal")._usta(0.1), "Kemal arabayla yürümez")
		o.baskin.evre = Baskin.YOK


## Patlama: ağızlar susar, kapak yeri ödeme istemez; akşam Selim parasız gelir, ertesi gün kartı takar.
func test_selim_ve_kart() -> void:
	await _evli()
	_kapak(&"KP1", 3)
	o.gun = 5
	o.arac.asama = 3
	o.arac.odenen = 3
	o.arac.tazele()
	dogru(not o.arac.calisir() and not o.arac.odeme.acik.call(), "kartsız yürümez, parçası da kalmamıştır")
	o.yuvayi_yik(o.B.yuva_x)
	await bekle(2.0)
	dogru(not o.borular.any(func(b: Boru) -> bool: return b.bekler() or b.hasarli() or b.odeme.acik.call()), "iki ağız da öldü")
	var s := o.yoldasi(&"selim")
	dogru(s.hal == Yoldas.KAPALI and not s.odeme.acik.call(), "gündüz gelmez, para da istemez")
	o.t = o.B.gun_uzunlugu(o.gun) - 44.0
	await bekle(0.2)
	dogru(s.hal == Yoldas.YOLDA and o.komsular.size() == 3, "akşam üç adamıyla çıkar")
	esit(o.lider.canta, 0, "parasız")
	dogru(await olana_dek(func() -> bool: return s.hal == Yoldas.EVDE, 20.0), "ateşe varır")
	o.lider.position.x = s.position.x - 40.0
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"parasiz"), 3.0), "sözünü söyler")
	dogru(not o.arac.kart, "kart ertesi güne kalır")
	_dunyayi_yenile_2(4)
	s = o.yoldasi(&"selim")
	dogru(s.hal == Yoldas.EVDE and o.komsular.size() == 3, "kayıttan döner")
	o._gece_basla()
	esit(o.komsu_yan, 1, "komşu doğuya durur")
	dogru(o.borular.all(func(b: Boru) -> bool: return not b.bekler()), "gece borudan çıkan yok")
	o._sabah()
	o.lider.position.x = -900.0
	dogru(await olana_dek(func() -> bool: return o.arac.kart, 15.0) and o.arac.kapida(), "lider uzaktayken de kartı takar, araç hazırdır")
	await bekle(2.0)
	dogru(not o.ece.soylenen.has(&"kart") and not s.bindi, "sözü için bekler")
	o.lider.position.x = 560.0
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"kart2"), 8.0), "iki sözünü söyler")
	dogru(await olana_dek(func() -> bool: return s.bindi, 8.0), "biner")
	_dunyayi_yenile_2(4)
	dogru(o.arac.kart and o.arac.kapida(), "kart kayda girer")
	o.arac.yolcular.assign([Kisi.SILAH, Kisi.CEKIC])
	o.yola_cik()
	dogru(o.yoldaslar.all(func(y: Yoldas) -> bool: return y.bindi), "geride yoldaş kalmaz")
	var d := o.durum()
	dogru(d.bolge == 5 and d.giris.gelenler == ["leyla", "kemal", "selim"] and d.giris.ogrenilen == ["RE", "PR", "KP"] and d.giris.kart and d.giris.yolcular.size() == 2, "5. bölgeye giriş durumu: %s" % d)
	dogru(await olana_dek(func() -> bool: return o.bitti, 45.0), "raydan batıya gider")


## Tutulmuş komşu evdeyken yuva patlarsa akşam altı kişi olmaz; lider kapıya hiç uğramamış da olsa Selim gelir.
func test_komsu_varken_patlama() -> void:
	await _evli()
	o.gun = 5
	o.komsu_gel()
	o.yuvayi_yik(o.B.yuva_x)
	o.t = o.B.gun_uzunlugu(o.gun) - 44.0
	await bekle(0.3)
	esit(o.komsular.filter(func(k: Komsu) -> bool: return k.gorevde()).size(), 3, "üç kişi kalır")
	esit(o.yoldasi(&"selim").hal, Yoldas.YOLDA, "Selim yine gelir")
	o._gece_basla()
	dogru(await olana_dek(func() -> bool: return o.komsular.all(func(k: Komsu) -> bool: return k.position.x > 250.0 and k.durgun()), 25.0), "hepsi doğuda durur")


## Araç varışta fabrikanın önünden geçerken Selim susar; tanışma, lider kapıya kendi gelince olur. Oraya Ece götürür.
func test_b4_tanisma() -> void:
	await _bolge4(GELEN_4, false)
	dogru(await olana_dek(func() -> bool: return not o.varis, 30.0), "varış sonuna kadar oynar")
	dogru(o.ece.soylenen.has(&"vardik") and not o.ece.soylenen.has(&"kapi"), "Selim varışta konuşmaz")
	o.lider.position.x = 60.0
	await bekle(1.0)
	kur([&"K"])
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"yoldas"), 10.0), "karargâhtan sonra Ece bacayı gösterir")
	o.lider.position.x = 1100.0
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"kapi"), 3.0), "lider kapıya gelince Selim konuşur")
	dogru(await olana_dek(func() -> bool: return o.ece.adim_adi() == &"bitti", 1.0), "Ece'nin işi biter")


## Lider o gün araca uğramadıysa Selim binmez, akşam evine döner; ertesi gün sözlerini söyleyip biner. Beklenmeden yola çıkılırsa yolda söyler.
func test_kart_sozu_kaybolmaz() -> void:
	for beklenir: bool in [true, false]:
		await _evli()
		o.gun = 5
		o.arac.asama = 3
		o.arac.odenen = 3
		o.yuvayi_yik(o.B.yuva_x)
		o.t = o.B.gun_uzunlugu(o.gun) - 44.0
		var s := o.yoldasi(&"selim")
		await olana_dek(func() -> bool: return s.hal == Yoldas.EVDE, 25.0)
		o._sabah()
		o.lider.position.x = -900.0
		dogru(await olana_dek(func() -> bool: return o.arac.kapida(), 20.0), "kartı takar")
		o.t = o.B.gun_uzunlugu(o.gun) - 29.0
		await bekle(12.0)
		dogru(not s.bindi and not o.ece.soylenen.has(&"kart") and absf(s.position.x - s.evi()) < 1.0, "binmez, eve döner")
		o._sabah()
		if beklenir:
			o.lider.position.x = 560.0
			dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"kart2"), 25.0), "ertesi gün iki sözünü söyler")
			dogru(await olana_dek(func() -> bool: return s.bindi, 8.0), "sonra biner")
		else:
			var sira := []
			o.konus.connect(func(soz: String, _k: Node2D, telsiz: bool) -> void: sira.append([o.B.sozler.find_key(soz), telsiz]))
			o.lider.position.x = 600.0
			o.kamera_atla()
			o.yola_cik()
			dogru(await olana_dek(func() -> bool: return o.bitti, 45.0), "yola çıkar")
			esit(sira, [[&"kart", false], [&"kart2", false], [&"veda", false]], "sözler yolda duyulur")


## Akşam işaretini görüp ışığı çeviren oyuncu komşuları da çevirir: gece başlayınca evi boydan boya geçmezler.
func test_komsu_isikla_yan_degistirir() -> void:
	await _evli()
	o.projektor.yan = -1
	o.komsu_gel()
	await bekle(18.0)
	o.t = o.B.gun_uzunlugu(o.gun) - 25.0
	o.projektor.cevir(1)
	dogru(await olana_dek(func() -> bool: return o.gece, 27.0), "gece olur")
	dogru(o.komsular.all(func(k: Komsu) -> bool: return k.position.x < -250.0), "ışığın bakmadığı yanda hazırlar: %s" % str(o.komsular.map(func(k: Komsu) -> float: return k.position.x)))


## Zorlayan da sırası gelmemiş de kayıttan sonra yerindedir: kapatıp açmak kapağı korumaz.
func test_kapagi_zorlayan_kaydedilir() -> void:
	await _evli()
	_boru_gecesi(4)
	for ad: StringName in [&"KP1", &"KP2"]:
		_kapak(ad)
	o.t = 19.0
	for b in o.borular:
		b.gece_kur(12.0)
	dogru(await olana_dek(func() -> bool: return o.borular[1]._zorlayan.size() >= 2, 20.0), "ince kapak zorlanır")
	o.borular[0]._sira.append([-0.5, &"yuruyen", false])   # kalabalık yüzünden bekliyor
	var once := o.borular.map(func(b: Boru) -> Array: return [b.can, b._sira.size(), b._zorlayan.size()])
	var kayit := JSON.stringify(o.durum())
	_dunyayi_yenile_2(4)
	esit(o.borular.map(func(b: Boru) -> Array: return [b.can, b._sira.size(), b._zorlayan.size()]), once, "aynı sayıda")
	esit(JSON.stringify(o.durum()), kayit, "kayıt aynı dünyayı kurar")
	o._dalga_listesi = [[1.0, 1, &"yuruyen"], [2.0, 1, &"yuruyen"], [3.0, 1, &"yuruyen"]]
	o._dalga = 1
	esit(o.durum().dalga_bekler, 2, "kalabalıkta bekleyen dalga da yazılır")
	o._dalga_listesi = o._dalga_sec()
	o._dalga = o._gelmis_dalga() - 2
	var d := o._dalga
	_dunyayi_yenile_2(4)
	esit(o._dalga, d, "açılınca yine gelecektir")


## Boru ağzının önü boştur: Leyla iki yatağın arasında durur, duvara dizilenler ağza kadar uzanmaz, komşular gündüz tezgâhı örtmez.
func test_b4_agiz_onu_bos() -> void:
	await _evli()
	kur([&"RE"])
	for i in 4:
		kisi(Kisi.SILAH, 300.0).yan = 1
	for k in o.kisiler:
		if k.rol == Kisi.SILAH:
			k.yan = 1
	o.komsu_gel()
	await bekle(12.0)
	for k in o.komsular:
		dogru(o.yapilar.values().all(func(y: Yapi) -> bool: return absf(y.position.x - k.position.x) > 60.0) and absf(k.position.x - o.B.arac_x) > 100.0, "boş yerde: %d" % k.position.x)
	o.projektor.yan = -1
	_gece_kur()
	o.komsu_gunu = o.gun
	o._dalga_listesi = []
	for b in o.borular:
		b.sus()
	for k in o.kisiler:
		k.set_physics_process(true)
	await bekle(12.0)
	for f: Figur in o.kisiler + o.komsular + o.yoldaslar:
		if f.visible and f.position.x > 200.0 and f.position.x < 500.0:
			dogru(f.position.x > 358.0, "ağzın önünde değil: %d" % f.position.x)

## Kart parçalardan önce de gelebilir; yuva gece patlarsa Selim hemen gelir.
func test_kart_parcalardan_once() -> void:
	await _evli()
	o.gun = 5
	o._gece_basla()
	o._dalga_listesi = []
	o.yuvayi_yik(o.B.yuva_x)
	await bekle(0.2)
	var s := o.yoldasi(&"selim")
	dogru(s.hal == Yoldas.YOLDA and o.komsular.size() == 3, "gece hemen gelir")
	await olana_dek(func() -> bool: return s.hal == Yoldas.EVDE, 20.0)
	o._sabah()
	dogru(await olana_dek(func() -> bool: return o.arac.kart, 15.0), "kartı takar")
	dogru(not o.arac.calisir() and o.arac.odeme.acik.call(), "parçalar yine ödenir")
	for i in 3:
		o.arac.odenen += 1
		o.arac.siradaki()
	dogru(await olana_dek(o.arac.kapida, 110.0), "Kemal son parçayı takınca hazırdır")


## Fıçıların altındaki damgayı Leyla tanır.
func test_damga() -> void:
	await _evli()
	o.lider.position.x = -900.0
	await bekle(0.5)
	dogru(not o.ece.soylenen.has(&"damga"), "sökülmeden söz yok")
	o.enkazlar[0].katman -= 1
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"damga"), 20.0), "yanına gelir, söyler")
	var l := o.yoldasi(&"leyla")
	dogru(await olana_dek(func() -> bool: return absf(l.position.x - l.evi()) < 1.0, 25.0), "sonra döner")


## Komşusu, borusu olmayan bölgede bunların hiçbiri yoktur.
func test_eski_bolgelerde_boru_yok() -> void:
	for no in [1, 2, 3]:
		await _bolge2({yolcular = ["silah"], canta = 0.0}, no > 1, no)
		dogru(o.borular.is_empty() and not o.odemeler().any(func(q: Odeme) -> bool: return q.ad in [&"KO", &"KP1", &"KP2"]), "%d. bölgede yok" % no)


func test_bolge4_sozleri_kisa() -> void:
	var b: Bolge = load(Bolge.YOL % 4)
	for s: StringName in b.sozler:
		dogru(b.sozler[s].length() <= 40, "%s kısa" % s)
	esit(b.sozler.size(), 10, "bölgede on söz")
	for x: float in b.kamp.keys() + b.sandik.keys() + b.enkaz.keys():
		dogru(absf(x - b.yoldas_x) > 440.0, "Selim'in kapısından uzak: %d" % x)
	var yerler: Array = b.yer.values()
	yerler.sort()
	for i in yerler.size() - 1:
		dogru(yerler[i + 1] - yerler[i] >= 74.0, "yapılar arası %d" % yerler[i])


## Görünüş kuralları etkilemez: kart yalnız elden bırakılınca camda; kapı araç yaklaşınca açılır; adamlar evden birer birer belirir; borudan çıkan yatarak başlar.
func test_b4_gorunus() -> void:
	await _bolge4()
	var s := o.yoldasi(&"selim")
	dogru(not o.arac.kart_camda(), "kart yokken cam boş")
	o.arac.kart = true
	s.position.x = o.arac.position.x + 40.0 * o.yy
	dogru(not o.arac.kart_camda(), "sözü bitmeden kart Selim'in elinde")
	o.ece.soylenen.append(&"kart2")
	dogru(o.arac.kart_camda(), "sözü bitince camda")
	o.komsu_gel()
	await get_tree().physics_frame
	await get_tree().physics_frame
	dogru(o.komsular[2].cizim.modulate.a < 0.5, "sonuncu daha kapının karanlığında")
	dogru(await olana_dek(func() -> bool: return o.komsular.all(func(k: Komsu) -> bool: return k.cizim.modulate.a >= 1.0), 4.0), "üçü de çıkar")
	var z := o.zombi_yap(-100.0, &"yuruyen")
	z.borudan_cik()
	esit(z.cizim.animation, &"death", "yerden doğrulur")
	dogru(await olana_dek(func() -> bool: return z.cizim.animation == &"walk" and z.cizim.position.y == 0.0, 2.0), "sonra yürür")
	o.yuva_yok = true
	o._yuva_ciz()
	esit(o._gecit.frame, 0, "yer altı kapısı kilitli")
	o.yola_cik()
	o.arac.position.x = o.B.yuva_x + 340.0
	dogru(await olana_dek(func() -> bool: return o._gecit.frame == 6, 4.0), "araç yaklaşınca açılır")


# --- 5. bölge ---

const GELEN_5 := {yolcular = ["silah", "silah", "cekic", "cekic"], canta = 0.0, gelenler = ["leyla", "kemal", "selim"], ogrenilen = ["RE", "PR", "KP"]}


func _bolge5(gelen := GELEN_5, inis := true) -> void:
	await _bolge2(gelen, inis, 5)


## Yerleşim kurulu, panolar takılı, seçim açık; lider ortada, geceler zombisiz.
func _secimde(gun := 6) -> void:
	await _bolge5()
	kur([&"K", &"K", &"CT", &"ST", &"DE", &"DW", &"PR"])
	o.gun = gun
	o.t = 5.0
	for p in o.tesis.panolar:
		p.takili = true
	o.tesis.takilan_gun = gun - 1
	o.ece.soylenen.append_array([&"dolap", &"guc"])
	o.lider.mermi = 0


## Dalgası boş gece.
func _bos_gece(gun: int) -> void:
	o.gun = gun
	o._gece_basla()
	o._dalga = 999


func _ana_ac(d: Dictionary) -> Ana:
	Kayit.yaz(d)
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.4)
	return a


func test_b5_varis() -> void:
	var soz := []
	await _bolge5(GELEN_5, false)
	o.konus.connect(func(s: String, _k: Node2D, _t: bool) -> void: soz.append(s))
	dogru(o.varis and o.arac.yolcular.size() == 4, "kamyon yolda")
	o.arac.position.x = o.B.durak() - 120.0
	dogru(await olana_dek(func() -> bool: return o.koylu_sayisi() == 4 and o.arac._tasinan.is_empty(), 9.0), "dördü iner")
	dogru(soz.has(o.B.sozler[&"vardik"]), "Kemal ışığı söyler")
	dogru(o.yoldaslar.size() == 3 and o.yoldaslar.all(func(y: Yoldas) -> bool: return y.visible), "üç yoldaş da iner")
	esit(o.jenerator.isik, o.B.isik_ilk, "ilk gün dört lamba hazır yanar")
	dogru(not o.arac.onarilir() and not o.arac.calisir() and o._yuva == null, "araç yola çıkmaz, yuva yok")
	esit(o.enkazlar.filter(func(e: Enkaz) -> bool: return absf(e.position.x - o.B.arac_x) < 1.0).size(), 1, "kamyon ilk enkazdır")
	var once := JSON.stringify(o.durum())
	_dunyayi_yenile_2(5)
	esit(JSON.stringify(o.durum()), once, "kayıt aynı dünyayı kurar")


func test_b5_sifir_kisiyle_varis() -> void:
	await _bolge5({yolcular = [], canta = 0.0})
	esit(o.gelen_sayi, -1, "geceleri seyrektir")
	dogru(o.koylu_sayisi() == 3, "üç kişi bekler")
	dogru(not o.B.dalga(2, true, false, -1).any(func(q: Array) -> bool: return q[2] == &"denek"), "Denek 0 ilk gelişini 4. geceye bırakır")
	dogru(o.B.dalga(4, true, false, -1).any(func(q: Array) -> bool: return q[2] == &"denek"), "4. gece gelir")
	# Kemal gelmediyse panoyu çekiçli takar.
	kur([&"K", &"K", &"CT"])
	o.gun = 2
	o.t = 0.0
	kisi(Kisi.CEKIC, 700.0)
	o.tesis.panolar[0].odeme.tamam.call()
	dogru(await olana_dek(func() -> bool: return o.tesis.panolar[0].takili, 40.0), "çekiçli panoyu takar")


## Hurdasız gündüz de vardır; her hurda uzatır; üst sınırdan sonra yer kapanır; sabah lambalar söner.
func test_b5_gunduz_uzar() -> void:
	await _bolge5()
	kur([&"K"])
	o.gun = 2
	o.t = 1.0
	o.jenerator.isik = 0
	esit(o.gunduz(), 120.0, "hurdasız gündüz")
	dogru(not o.gece, "hiç atılmasa da gündüz sürer")
	ode(o.B.jenerator_x, 12)
	dogru(await olana_dek(func() -> bool: return o.jenerator.isik == 1, 4.0), "ilk lamba")
	esit(o.gunduz(), 130.0, "bir hurda on saniye")
	dogru(await olana_dek(func() -> bool: return o.jenerator.isik == o.B.isik_en_cok, 8.0), "basılı tutunca dolar")
	await bekle(1.5)
	bas(girdi.ode_yeri, false, 1)
	esit(o.gunduz(), 200.0, "üst sınır")
	dogru(o.jenerator.isik == 8 and o.lider.canta == 4, "dolunca hurda almaz (çanta %d)" % o.lider.canta)
	dogru(not o.jenerator.odeme.acik.call(), "yer kapanır")
	esit(JSON.parse_string(JSON.stringify(o.durum())).isik, 8.0, "lambalar kayıttadır")
	_bos_gece(2)
	dogru(not o.jenerator.odeme.acik.call(), "gece ödenmez")
	o._sabah()
	esit(o.gunduz(), 120.0, "sabah lambalar söner")
	o.t = 119.0
	dogru(await olana_dek(func() -> bool: return o.gece, 2.0), "hurdasız gün 120. saniyede biter")


func test_b5_panolar_sirayla() -> void:
	await _bolge5()
	kur([&"K", &"K"])
	var t := o.tesis
	o.gun = 1
	esit(t.siradaki(), null, "ilk gün ödenmez")
	o.gun = 4
	o.t = 0.0
	esit(t.siradaki(), t.panolar[0], "sırayla")
	ode(o.B.pano[0], 10)
	dogru(await olana_dek(func() -> bool: return t.panolar[0].kalan > 0.0, 5.0), "on hurda")
	bas(girdi.ode_yeri, false, 1)
	esit(t.siradaki(), null, "takılmadan ikincisi açılmaz")
	dogru(await olana_dek(func() -> bool: return t.panolar[0].takili, 45.0), "Kemal yürüyüp takar")
	esit(t.siradaki(), t.panolar[1], "sonra ikincisi")
	for i in [1, 2]:
		t.panolar[i].bitir(null)
	dogru(not t.secim_acik() and not t.yayin.acik.call(), "o gün daha açılmaz")
	_bos_gece(4)
	o._sabah()
	dogru(t.secim_acik() and t.kapi.acik.call(), "ertesi sabah açılır")
	dogru(not t.yayin.acik.call(), "direk sözden önce açılmaz")
	o.lider.position.x = 60.0
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"guc"), 8.0), "Kemal evde iki yeri söyler")
	dogru(t.yayin.acik.call() and t.kapi.acik.call(), "iki yer birden")
	var once := JSON.stringify(o.durum().tesis)
	_dunyayi_yenile_2(5)
	esit(JSON.stringify(o.durum().tesis), once, "panolar kayıttadır")
	dogru(o.tesis.secim_acik(), "açık kalır")


## Çift gecelerde gelir; her gelişinde daha dayanıklıdır; yeterince vurulunca ölmez, çekilir.
func test_denek_gelir_ve_cekilir() -> void:
	await _bolge5()
	kur([&"K", &"K", &"DE", &"DW"])
	var gelis := []
	for g in range(1, 13):
		gelis.append(o.B.dalga(g, true, false, 2).filter(func(q: Array) -> bool: return q[2] == &"denek").size())
	esit(gelis, [0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1], "iki gecede bir, tek")
	for i in 5:
		_bos_gece(2 + 2 * i)
		o._denek_gelir(1)
		var z: Zombi = o.zombiler[-1]
		esit(z.can, o.B.denek_can[mini(i, 3)], "%d. gelişin dayanımı" % (i + 1))
		z.position.x = 700.0
		var hurda := o.hurdalar.size()
		for n in z.can - 1:
			z.vuruldu(null)
		dogru(not z.kaciyor, "%d. geliş: son mermiye kadar yürür" % (i + 1))
		z.vuruldu(null)
		dogru(z.kaciyor and not z.oldu and o.zombiler.has(z), "%d. geliş: ölmez, çekilir" % (i + 1))
		esit(o.hurdalar.size() - hurda, 3, "ardında üç hurda")
		z.vuruldu(null)
		dogru(not z.oldu, "çekilirken de ölmez")
		o.zombiler.erase(z)
		z.queue_free()
		o._sabah()
	esit(o.denek_gelis, 5, "gelişler sayılır")
	esit(int(JSON.parse_string(JSON.stringify(o.durum())).denek), 5, "sayı kayıttadır")


func test_denek_isikta() -> void:
	await _bolge5()
	kur([&"K", &"K", &"PR"])
	_bos_gece(2)
	o._denek_gelir(1)
	var z: Zombi = o.zombiler[-1]
	o.projektor.yan = -1
	z.position.x = 600.0
	z.can = 5
	await bekle(4.5)
	dogru(z.can >= 6, "karanlıkta yarası kapanır (%d)" % z.can)
	var yol := 600.0 - z.position.x
	o.projektor.yan = 1
	o.projektor.cevir(1)
	await olana_dek(func() -> bool: return o.isikta(z.position.x), 4.0)
	var can := z.can
	var x := z.position.x
	await bekle(4.5)
	esit(z.can, can, "ışıkta kapanmaz")
	dogru(x - z.position.x < yol * 0.55, "ışıkta ağırlaşır (%d, %d)" % [x - z.position.x, yol])


## Sahnedeki Denek 0 dayanımıyla kaydedilir.
func test_denek_kaydi() -> void:
	await _bolge5()
	kur([&"K", &"K"])
	_bos_gece(4)
	o.denek_gelis = 1
	o._denek_gelir(-1)
	o.zombiler[-1].can = 9
	o.zombiler[-1].position.x = -600.0
	_dunyayi_yenile_2(5)
	var l := o.zombiler.filter(func(q: Zombi) -> bool: return q.tur == &"denek")
	dogru(l.size() == 1 and l[0].can == 9 and l[0].tam == 24 and o.denek_gelis == 2, "aynı yarayla açılır")


## Birine başlanınca öteki kapanır; vazgeçilirse hurda yere döner, öteki yine açılır.
func test_secim_birini_kapatir() -> void:
	await _secimde()
	var t := o.tesis
	ode(o.B.yayin_x, 20)
	dogru(await olana_dek(func() -> bool: return t.yayin.dolu >= 3, 5.0), "hurda girer")
	dogru(not t.kapi.acik.call(), "kapı kapanır")
	bas(girdi.ode_yeri, false, 1)
	dogru(await olana_dek(func() -> bool: return t.yayin.dolu + t.yayin.yolda == 0, 4.0), "bırakınca boşalır")
	dogru(t.kapi.acik.call() and t.secilen == &"", "kapı yine açık")
	await olana_dek(func() -> bool: return o.lider.canta == 20, 4.0)
	esit(o.lider.canta, 20, "hurda eksilmez")


func test_yayin_sonu() -> void:
	await _secimde()
	var son := []
	o.kapandi.connect(func(ne: StringName) -> void: son.append(ne))
	ode(o.B.yayin_x, 18)
	dogru(await olana_dek(func() -> bool: return o.tesis.secilen == &"yayin", 16.0), "on altı hurda direğe")
	bas(girdi.ode_yeri, false, 1)
	dogru(o.donus.lider.canta == 18 and o.donus.tesis.secilen == "" and not o.donus.gece, "seçim öncesi kayıtta hurda çantadadır")
	dogru(o.gun_kalan() <= o.B.secim_aksam and not o.jenerator.odeme.acik.call(), "akşam çabuk iner, jeneratör direğe çalışır")
	var d := o.B.son_gece(6, 2)
	esit(d.filter(func(q: Array) -> bool: return q[2] == &"denek").size(), 2, "Denek 0 iki kez")
	dogru(d.size() > o.B.dalga(6, true, false, 2).size() * 1.5, "en kalabalık gece")
	var agir := func(g: int, yan: int) -> int: return o.B.son_gece(g, 0).filter(func(q: Array) -> bool: return q[1] == yan and q[2] != &"denek").size()
	esit([agir.call(6, 1), agir.call(6, -1), agir.call(7, -1), agir.call(7, 1)], [23, 17, 20, 18], "kulesiz batı ağırken dört eksik")
	o._gece_basla()
	dogru(o.son_gece, "son gece")
	var bas_an: Dictionary = o.durum()
	o._dalga = 999
	o.t = 44.9
	o.zombi_yap(900.0, &"yuruyen")
	dogru(await olana_dek(func() -> bool: return o.donuk > 0.0, 1.0), "ses yayılır")
	var x: float = o.zombiler[-1].position.x
	await bekle(2.0)
	dogru(absf(o.zombiler[-1].position.x - x) < 2.0, "karanlıktakiler durur")
	await bekle(3.0)
	dogru(absf(o.zombiler[-1].position.x - x) > 5.0, "sonra yine yürür")
	esit(o.durum(), bas_an, "yarıda kapatılan son gece başından açılır")
	o.t = 120.0
	await bekle(1.0)
	dogru(o.gece and not o.kapanista, "şafak erken gelmez")
	o.t = o.B.son_gece_suresi - 0.1
	dogru(await olana_dek(func() -> bool: return o.kapanista and o.gece, 1.0), "süre dolar")
	o.kaybet()
	dogru(not o.bitti, "kazanılan gece kaybedilmez")
	dogru(await olana_dek(func() -> bool: return o.zombiler.any(func(z: Zombi) -> bool: return z.tur == &"denek" and z.diz), 9.0), "Denek 0 diz çöker")
	dogru(o.zombiler.all(func(z: Zombi) -> bool: return z.diz or z.sustu or not is_inf(z._cagri)), "ses ulaşan durur, ölmez")
	dogru(o.zombi_yakin(o.lider.position.x, 900.0) == null and o.nisan(o.lider.position.x, 900.0) == null, "artık ateş edilmez")
	dogru(await olana_dek(func() -> bool: return son == [&"yayin"], 14.0), "yayın sonu")


func test_kapi_sonu() -> void:
	await _secimde()
	var son := []
	o.kapandi.connect(func(ne: StringName) -> void: son.append(ne))
	ode(o.B.son_kapi_x - 10.0, 16)
	dogru(await olana_dek(func() -> bool: return o.tesis.secilen == &"kapi", 16.0), "on altı hurda kapıya")
	bas(girdi.ode_yeri, false, 1)
	dogru(o.donus.lider.canta == 16, "seçim öncesi alınır")
	dogru(o.kapanista and o.durum() == o.yedek_durumu(), "kapanışta kapatılan oyun seçimden açılır")
	var gun := o.gun
	dogru(await olana_dek(func() -> bool: return not o.lider.visible, 25.0), "herkes girer, lider en son")
	dogru(o.kisiler.all(func(k: Kisi) -> bool: return not k.visible or k.rol == Kisi.BASIBOS) and o.yoldaslar.all(func(y: Yoldas) -> bool: return not y.visible), "kimse dışarıda kalmaz")
	dogru(await olana_dek(func() -> bool: return son == [&"kapi"], 20.0), "kapı sonu")
	dogru(not o.gece and o.gun == gun, "gece gelmez")


## Kapanıştan sonra "Devam" seçimden hemen önceye döner; öteki son da görülür.
func test_sondan_sonra_devam() -> void:
	await _secimde()
	o.lider.canta = 18
	o.lider.position.x = o.B.yayin_x
	o.ece.soylenen.append_array([&"yayin", &"kapida"])
	var a: Ana = await _ana_ac(o.durum())
	var u := a.oyun
	dogru(u.tesis.secim_acik() and u.sonlar.is_empty(), "seçim açık")
	a._kaydet()
	u.secimi_kaydet(0)
	u.tesis.secilen = &"yayin"
	u.bolgeyi_bitir(&"yayin")
	dogru(await olana_dek(func() -> bool: return a.oyun.vitrin, 4.0), "kapanış açılır")
	esit(a.oyun.yoldaslar.size(), 3, "üç yoldaş oradadır")
	esit(a.oyun.kisiler.size(), 4, "yaşayanlar rolleriyle")
	dogru(await olana_dek(func() -> bool: return a.arayuz.secenek(&"devam") != null, 18.0), "emeği geçenler")
	dogru(a.arayuz.secenek(&"yeni") == null, "baştan başlatan yok")
	a.arayuz.secenek(&"lisans").pressed.emit()
	await bekle(0.2)
	var metin := "\n".join(Ana._lisans())
	dogru(metin.contains("The above copyright notice and this permission notice shall be included") and metin.contains("FreeType") and metin.contains("Apache License"), "izin metinleri tam")
	dogru(a.arayuz._menu.get_node("metin").get_child(0).get_combined_minimum_size().y > 2000.0, "metin kaydırılır")
	a.arayuz.secenek(&"emek").pressed.emit()
	await bekle(0.2)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.4)
	u = a.oyun
	dogru(not u.vitrin and u.B.no == 5 and u.tesis.secilen == &"" and u.tesis.secim_acik() and not u.gece, "seçimden önceye döner")
	dogru(u.lider.canta == 18 and absf(u.lider.position.x - u.B.yayin_x) < 5.0 and u.gun == 6, "aynı gün, aynı çanta, aynı yer")
	esit(u.sonlar, [&"yayin"] as Array[StringName], "görülen son bilinir")
	dogru(not u.ece.soylenen.has(&"kapida"), "Selim bedeli yeniden söyleyebilir")
	# Sonu gören son gecede kaybederse bölgenin başına değil seçime döner.
	u.tesis.secilen = &"yayin"
	u._gece_basla()
	u.kaybet()
	await bekle(2.5)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(1.2)
	u = a.oyun
	dogru(u.tesis.secim_acik() and u.tesis.secilen == &"" and u.lider.canta == 18 and u.gun == 6 and not u.gece, "kaybeden seçime döner")
	u.secimi_kaydet(0)
	u.bolgeyi_bitir(&"kapi")
	dogru(await olana_dek(func() -> bool: return a.arayuz.secenek(&"devam") != null, 22.0), "öteki son da biter")
	esit(Kayit.oku().sonlar, ["yayin", "kapi"], "iki son da kayıtta")
	a.queue_free()
	Kayit.sil()


## Ödemesi akşama rastlayan direk: gece çökmeden biter, son gece baştan ve bütün sürer. Parası yetmeyenin hurdası yere döner.
func test_yayin_aksam_ucunda() -> void:
	for kala: float in [9.0, 5.0, 2.0, 0.5]:
		await _secimde()
		o.t = o.gunduz() - kala
		ode(o.B.yayin_x, 18)
		dogru(await olana_dek(func() -> bool: return o.gece, 20.0), "%.1f sn: gece olur" % kala)
		dogru(o.son_gece and o.tesis.secilen == &"yayin" and o.t < 0.1 and o.gun == 6, "%.1f sn: son gece baştan (t %.1f)" % [kala, o.t])
		bas(girdi.ode_yeri, false, 1)
		await bekle(2.0)
		dogru(o.t < 2.5 and o.zombiler.size() < 6, "%.1f sn: dalga bir anda gelmez" % kala)
	await _secimde()
	o.t = o.gunduz() - 2.0
	ode(o.B.yayin_x, 9)
	dogru(await olana_dek(func() -> bool: return o.gece, 4.0), "yetmeyen ödeme geceyi bekletmez")
	bas(girdi.ode_yeri, false, 1)
	await bekle(1.0)
	dogru(not o.son_gece and o.tesis.yayin.dolu + o.tesis.yayin.yolda == 0, "yarım ödeme geceye sarkmaz")


## Basıp bırakıp hemen yürüyen: havadaki hurda da yere düşer, öteki yer açık kalır.
func test_yarim_odeme_kalmaz() -> void:
	for sure: float in [0.98, 1.02, 1.6, 2.2]:
		await _secimde()
		ode(o.B.son_kapi_x - 40.0, 16)
		await bekle(sure)
		bas(girdi.ode_yeri, false, 1)
		bas(Vector2(40, 100), true)
		await bekle(1.5)
		bas(Vector2(40, 100), false)
		var k := o.tesis.kapi
		dogru(k.dolu + k.yolda == 0 and o.tesis.yayin.acik.call(), "%.2f sn: kapıda hurda kalmaz (%d, %d)" % [sure, k.dolu, k.yolda])
		esit(o.lider.canta + o.lider.yolda + o.hurdalar.filter(func(h: Hurda) -> bool: return h.position.x > 1900.0 and not h.ucuyor()).size(), 16, "%.2f sn: hurda eksilmez" % sure)
	await _secimde()
	ode(o.B.yayin_x, 16)
	await olana_dek(func() -> bool: return o.tesis.yayin.yolda > 0, 3.0)
	o.lider.vurul(1)
	bas(girdi.ode_yeri, false, 1)
	await bekle(1.0)
	esit(o.tesis.yayin.dolu + o.tesis.yayin.yolda, 0, "vurulunca da kalmaz")
	dogru(o.tesis.kapi.acik.call(), "kapı açık")


## Kısacık dokunuşta hurda elden kalkar ve geri iner: çanta eksilmez, basılı tutunca dolacağı görülür.
func test_kisa_dokunus_gorunur() -> void:
	ode(0.0, 5)
	await bekle(0.15)
	dogru(o.lider._kalkan.visible and o.lider._kalkan.position.y < -24.0, "hurda kalkar")
	bas(girdi.ode_yeri, false, 1)
	await bekle(0.5)
	dogru(not o.lider._kalkan.visible and o.lider.canta == 5 and o.yapilar[&"K"].odeme.yolda == 0, "geri iner, çanta eksilmez")
	ode(0.0, 5)
	await bekle(0.5)
	dogru(not o.lider._kalkan.visible and o.lider.canta < 5, "tutunca uçar")
	bas(girdi.ode_yeri, false, 1)


## Seçim sabahı: önce Kemal iki yeri söyler, sonra direğin yuvası açılır; Ece kapıyı bir kez gösterir. Bir seferde tek söz.
func test_secim_ogretilir() -> void:
	await _secimde()
	var soz := []
	o.konus.connect(func(s: String, _k: Node2D, _t: bool) -> void: soz.append([s, o.gecen]))
	o.ece.soylenen.erase(&"dolap")
	o.ece.soylenen.erase(&"guc")
	o.ece.sira = o.ece.adimlar.size() - 1
	o.t = 0.0
	o.lider.position.x = 60.0
	dogru(not o.tesis.yayin.acik.call() and o.tesis.kapi.acik.call(), "söylenmeden direğe ödenmez")
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"guc"), 6.0), "Kemal evde söyler")
	dogru(o.tesis.yayin.acik.call(), "direk açılır")
	dogru(await olana_dek(func() -> bool: return o.ece._cagri == &"secim" and o.ece.position.x > 150.0, 8.0), "Ece kapıya doğru yürür")
	o.lider.position.x = o.B.kulube_x - 60.0
	o.denek_gelis = 1
	o.ece.soylenen.append(&"dolap")
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"kulube"), 6.0), "Selim kulübede konuşur")
	o.lider.position.x = o.B.son_kapi_x - 60.0
	dogru(await olana_dek(func() -> bool: return o.ece.soylenen.has(&"kapida"), 8.0), "sonra kapıyı söyler")
	await bekle(0.2)
	esit(o.ece._cagri, &"", "kapı görülünce çağrı biter")
	for i in soz.size() - 1:
		dogru(soz[i + 1][1] - soz[i][1] > 3.6, "sözler üst üste binmez: %s" % soz[i + 1][0])
	o.ece.soylenen.erase(&"guc")
	o.gun += 1
	dogru(o.tesis.yayin.acik.call(), "söz kaçırılsa da ertesi gün açılır")


## Son gece kazanılınca kayıt o an seçime döner: sahne sürerken kapatılan oyun geceyi yeniden oynatmaz.
func test_kazanilan_gece_kaydi() -> void:
	await _secimde()
	o.lider.canta = 18
	var a: Ana = await _ana_ac(o.durum())
	var u := a.oyun
	u.secimi_kaydet(0)
	u.tesis.secilen = &"yayin"
	u._gece_basla()
	u._dalga = 999
	u.t = u.B.son_gece_suresi - 0.05
	dogru(await olana_dek(func() -> bool: return u.kapanista, 1.0), "gece dolar")
	a._kaydet()
	var d := Kayit.oku()
	dogru(d.tesis.secilen == "" and not d.gece and d.sonlar == ["yayin"] and d.lider.canta == 18, "seçimden, görülen sonla açılır")
	a.queue_free()
	await bekle(0.1)
	Kayit.sil()


## Kuledeki nöbetçi sıraya yerden girer; kimse ekranın içinde belirmez; lider Selim'in önünü kapatmaz.
func test_kapi_sirasi() -> void:
	await _secimde()
	kur([&"KE"])
	var k := kisi(Kisi.SILAH, 300.0)
	o.lider.position.x = o.B.son_kapi_x
	o.ece.position.x = o.B.son_kapi_x - 100.0
	o.kamera_atla()
	await get_tree().process_frame
	o.ece.position.x = o.B.son_kapi_x - 100.0
	var ekranda := func(f: Figur) -> bool: return o.gorunur_mu(f.position.x)
	k._kuleye(true)
	o.tesis._kapi_odendi()
	dogru(o.tesis._girenler.all(func(f: Figur) -> bool: return f.position.y == 0.0), "herkes yerde")
	dogru(o.tesis._girenler.filter(ekranda).all(func(f: Figur) -> bool: return f == o.lider or f == o.ece), "ekranda kimse belirmez")
	esit(o.ece.position.x, o.B.son_kapi_x - 100.0, "ekrandaki yerinden kalkar")
	dogru(await olana_dek(func() -> bool: return o.tesis._kart > 0.5, 8.0), "Selim kartı okutur")
	dogru(absf(o.lider.position.x - o.tesis._girenler[0].position.x) > 60.0, "lider yanında, önünde değil")
	dogru(await olana_dek(func() -> bool: return not o.lider.visible, 25.0), "herkes girer")


## Yayın bitince uzaktaki Leyla ekranın dışından yürüyerek gelir, yetişir.
func test_leyla_yuruyerek_gelir() -> void:
	await _secimde()
	o.tesis.secilen = &"yayin"
	o._gece_basla()
	o._dalga = 999
	o.lider.position.x = 480.0
	o.yoldasi(&"leyla").position.x = -346.0
	o.kamera_atla()
	await bekle(0.2)
	o.yoldasi(&"leyla").position.x = -346.0
	o.t = o.B.son_gece_suresi
	await bekle(0.1)
	dogru(not o.gorunur_mu(o.yoldasi(&"leyla").position.x), "ekranda belirmez")
	dogru(await olana_dek(func() -> bool: return o.tesis._sise > 0.0, 14.0), "yetişir (%.1f sn)" % o.tesis._sabah)


## Yuvasız bölge açılıp kapanınca düğüm sızmaz.
func test_b5_sizinti_yok() -> void:
	var once := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	await _bolge5()
	await bekle(0.2)
	dogru(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= once, "yetim düğüm yok")


## Uygulamayı kapatıp açar, Devam'a basar.
func _kapat_ac(a: Ana) -> Ana:
	a.queue_free()
	await bekle(0.1)
	a = Ana.new()
	add_child(a)
	await bekle(0.2)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.4)
	return a


## Yazılırken yarım kalmış ana kayıt.
func _kaydi_boz() -> void:
	var f := FileAccess.open(Kayit.yol, FileAccess.WRITE)
	f.store_string("{\"surum\": 3, \"bolge\": 1, \"gun")
	f.close()


func _yeniden(a: Ana) -> void:
	await olana_dek(func() -> bool: return a.arayuz.secenek(&"devam") != null, 4.0)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(1.2)


## Hiç son görmeden yayın gecesini kaybeden seçimden başlar, öteki sonu da seçebilir; seçimden sonraki sıradan gecede kaybeden varıştan.
func test_son_gecede_kaybeden() -> void:
	var a: Ana = await _ana_ac({surum = 3, bolge = 5, giris = GELEN_5})
	var u := a.oyun
	u.arac.atla()
	await olana_dek(func() -> bool: return not u.varis and u.arac._tasinan.is_empty(), 5.0)
	u.gun = 6
	u.t = u.gunduz() - 20.0                                  # akşama kala öder: o günün geri alma hakkı burada biter
	for p in u.tesis.panolar:
		p.takili = true
	u.tesis.takilan_gun = 5
	u.lider.canta = 3
	u.secimi_kaydet(16)
	u.tesis.secilen = &"yayin"
	u._gece_basla()
	esit(Kayit.oku().tesis.secilen, "yayin", "son gecenin başı kaydedilir")
	a = await _kapat_ac(a)
	dogru(a.oyun.son_gece, "kapat-aç son gecenin başındadır")
	var secimde := func(a: Ana) -> bool: return a.oyun.B.no == 5 and not a.oyun.varis and a.oyun.gun == 6 and not a.oyun.gece and a.oyun.lider.canta == 19 and a.oyun.tesis.secilen == &"" and a.oyun.tesis.secim_acik() and a.oyun.sonlar.is_empty()
	a.oyun.kaybet()
	a = await _kapat_ac(a)                                  # kayıp ekranında kapatır
	dogru(secimde.call(a), "kayıp ekranında kapatan seçimden açar")
	a = await _kapat_ac(a)
	dogru(secimde.call(a), "hemen kapatan yine seçimden açar")
	_kaydi_boz()
	a = await _kapat_ac(a)
	dogru(secimde.call(a), "ana kayıt bozulsa da seçimden açılır")
	dogru(a.oyun.tesis._acik() and a.oyun.tesis.kapi.acik.call(), "öteki son da seçilebilir")
	# Aynı akşam biriktirip yeniden ödeyen saati bir daha geri alamaz: önceki an kalır.
	u = a.oyun
	u.t = u.gunduz() - 5.0
	u.lider.canta = 4
	u.secimi_kaydet(16)
	esit(u.donus.lider.canta, 19.0, "aynı akşam kaynak çoğalmaz")
	u.tesis.secilen = &"yayin"
	u._gece_basla()
	u.kaybet()
	await _yeniden(a)
	dogru(secimde.call(a), "ikinci kayıp da aynı ana döner")
	u = a.oyun
	u.gun = 7                                               # güçlenip ertesi gün ödeyen yeni ana döner
	u.secimi_kaydet(0)
	esit(u.donus.gun, 7, "sonraki günün seçimi yenidir")
	u.gun = 6
	u.tesis.secilen = &""
	u._gece_basla()
	u.kaybet()                                              # yayına ödemeden sıradan gecede
	dogru(Kayit.oku().has("giris"), "öteki kayıp varışa yazılır")
	await _yeniden(a)
	dogru(a.oyun.varis and a.oyun.gun == 1 and a.oyun.arac.yolcular.size() == 4 and a.oyun.tesis.takilan_gun == 0 and a.oyun.donus.is_empty(), "varıştan başlar")
	a.queue_free()
	Kayit.sil()


## 2.5.0 seçimi ayrı dosyada tutuyordu. Gerçek kayıtları: son gecede ve bir son görülmüşken kaybeden seçime döner; dosyası yoksa varışa.
func test_b5_250_kaydi() -> void:
	for v: Array in [["250_bolge5_son_gece", true], ["250_bolge5_son_goruldu", true], ["250_bolge5_son_gece", false]]:
		Kayit.sil()
		for ek: String in ["", ".secim"] if v[1] else [""]:
			DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/kayitlar/%s.json%s" % [v[0], ek]), ProjectSettings.globalize_path(Kayit.yol + ek))
		var d := Kayit.oku()
		var secim := Kayit.secim_oku()
		dogru(not d.is_empty() and not d.has("donus") and secim.is_empty() != v[1], "%s okunur" % v[0])
		var a: Ana = await _ana_ac(d)
		if not a.oyun.gece:
			a.oyun._gece_basla()
		a.oyun.kaybet()
		await _yeniden(a)
		if v[1]:
			dogru(a.oyun.gun == int(secim.gun) and not a.oyun.gece and a.oyun.lider.canta == int(secim.lider.canta) and a.oyun.tesis._acik() and a.oyun.sonlar.size() == (d.get("sonlar", []) as Array).size(), "%s: seçime döner" % v[0])
		else:
			dogru(a.oyun.varis and a.oyun.gun == 1, "seçim dosyası yoksa varışa")
		a.queue_free()
		await bekle(0.1)
	Kayit.sil()


## Saat geri alınmadıkça aynı günün her ödemesi yeni andır; geri alma günde birdir ve hak, araya erken bir ödeme ya da kapat-aç girse de geri gelmez.
func test_ayni_gun_yeniden_odeyen() -> void:
	var a: Ana = await _ana_ac({surum = 3, bolge = 5, giris = GELEN_5})
	a.oyun.arac.atla()
	await olana_dek(func() -> bool: return not a.oyun.varis and a.oyun.arac._tasinan.is_empty(), 5.0)
	a.oyun.gun = 6
	a.oyun.t = 30.0
	a.oyun.lider.canta = 3
	for p in a.oyun.tesis.panolar:
		p.takili = true
	a.oyun.tesis.takilan_gun = 5
	var ode_kaybet := func(a: Ana) -> void:
		a.oyun.secimi_kaydet(16)
		a.oyun.tesis.secilen = &"yayin"
		a.oyun._gece_basla()
		a.oyun.kaybet()
		await _yeniden(a)
	await ode_kaybet.call(a)
	dogru(a.oyun.gun == 6 and a.oyun.t < 33.0 and a.oyun.lider.canta == 19, "erken ödeyen o ana döner")
	# Aynı gün hazırlanır, akşama 20 saniye kala yeniden öder.
	a.oyun.yapilar[&"K"].seviye = 2
	a.oyun.lider.canta = 2
	a.oyun.t = a.oyun.gunduz() - 20.0
	await ode_kaybet.call(a)
	var kalan := a.oyun.gunduz() - a.oyun.t
	dogru(a.oyun.gun == 6 and kalan <= a.oyun.B.secim_aksam and kalan > a.oyun.B.secim_aksam - 3.0, "akşam ödeyen ikinci ödemeye döner, akşama 40 saniye kalır")
	dogru(a.oyun.yapilar[&"K"].seviye == 2 and a.oyun.lider.canta == 18 and a.oyun.tesis._acik(), "günün hazırlığı durur")
	a = await _kapat_ac(a)
	a.oyun.lider.canta = 9
	a.oyun.t = a.oyun.gunduz() - 5.0
	await ode_kaybet.call(a)
	esit(a.oyun.lider.canta, 18, "saat ikinci kez geri alınmaz")
	a.oyun.jenerator.isik += 3                              # gündüz uzadı: yeniden erken sayılır, saat yerinde kalır
	a.oyun.lider.canta = 1
	await ode_kaybet.call(a)
	esit(a.oyun.lider.canta, 17, "saati geri almayan ödeme yeni andır")
	a.oyun.lider.canta = 9
	a.oyun.t = a.oyun.gunduz() - 5.0
	await ode_kaybet.call(a)
	esit(a.oyun.lider.canta, 17, "araya erken ödeme girse de hak geri gelmez")
	a.queue_free()
	Kayit.sil()


## 2.5.0'dan gelen, bir son görmüş oyuncunun ana kaydı bozuksa oyun varıştan açılır ama seçim dosyası sayılır: kaybeden seçime döner.
func test_b5_250_bozuk_ana() -> void:
	Kayit.sil()
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/kayitlar/250_bolge5_son_goruldu.json.secim"), ProjectSettings.globalize_path(Kayit.yol + ".secim"))
	var secim := Kayit.secim_oku()
	Kayit.varis_yaz({surum = 3, bolge = 5, giris = secim.varis, sonlar = ["yayin"]})
	_kaydi_boz()
	var a := Ana.new()
	add_child(a)
	await bekle(0.2)
	a.arayuz.secenek(&"devam").pressed.emit()
	await bekle(0.4)
	dogru(a.oyun.varis and a.oyun.sonlar.has(&"yayin"), "varıştan açılır")
	a._kaydet()
	a = await _kapat_ac(a)                                  # varışta kapatıp açan da seçimi yitirmez
	a.oyun.arac.atla()
	await olana_dek(func() -> bool: return not a.oyun.varis and a.oyun.arac._tasinan.is_empty(), 5.0)
	a.oyun._gece_basla()
	a.oyun.kaybet()
	await _yeniden(a)
	dogru(not a.oyun.varis and a.oyun.gun == int(secim.gun) and a.oyun.lider.canta == int(secim.lider.canta) and a.oyun.tesis._acik() and a.oyun.sonlar.size() == 1, "kaybeden seçime döner")
	a.queue_free()
	Kayit.sil()


## 1. bölgede 4. günün sabahından sonra kaybeden o sabahtan, önce kaybeden baştan başlar.
func test_dorduncu_sabah() -> void:
	Kayit.sil()
	var a: Ana = await _ana_ac(o.durum())
	a.oyun.yapilar[&"K"].seviye = 1
	a.oyun.lider.canta = 7
	for g in [2, 3]:
		a.oyun._sabah()
		dogru(a.oyun.gun == g and a.oyun.donus.is_empty() and a.oyun.kayip_durumu().get("giris") == {}, "%d. gün: dönüş baştandır" % g)
	a.oyun._gece_basla()
	a.oyun.kaybet()
	a = await _kapat_ac(a)
	dogru(a.oyun.gun == 1 and a.oyun.lider.canta == 0 and a.oyun.yapilar[&"K"].seviye == 0, "3. gecede kaybeden baştan başlar")
	a.oyun.yapilar[&"K"].seviye = 1
	a.oyun.lider.canta = 7
	for i in 3:
		a.oyun._sabah()
	var an: Dictionary = Kayit.oku().donus
	dogru(an.gun == 4.0 and an.lider.canta == 7.0 and not an.has("donus") and (an.hurda as Array).size() >= 3, "4. sabah bütün, sabah hurdasıyla alınır")
	var sabahta := func(a: Ana) -> bool: return not a.oyun.vitrin and a.oyun.gun == 4 and a.oyun.t < 3.0 and not a.oyun.gece and a.oyun.lider.canta + a.oyun.lider.yolda <= 10 and a.oyun.yapilar[&"K"].seviye == 1
	for tur in 3:                                           # biriktirir, 6. gecede kaybeder: hep aynı sabah
		a.oyun.lider.canta = 20
		a.oyun.yapilar[&"K"].seviye = 2
		a.oyun._sabah()
		a.oyun._sabah()
		esit(a.oyun.gun, 6, "6. gün")
		dogru(Kayit.oku().donus == an, "tur %d: sabah kaydı değişmez" % tur)
		if tur == 1:
			a = await _kapat_ac(a)                          # ara kayıttan sürerken de bilinir
		a.oyun._gece_basla()
		a.oyun.kaybet()
		if tur == 2:
			_kaydi_boz()                                    # kayıp anında yazılan da bozulsa yedek aynı sabahtır
		if tur == 0:
			await _yeniden(a)
		else:
			a = await _kapat_ac(a)
		dogru(sabahta.call(a), "tur %d: 4. sabah" % tur)
	a = await _kapat_ac(a)
	dogru(sabahta.call(a), "dönüp hemen kapatan yine o sabahtadır")
	dogru(a.oyun.koylu_sayisi() == 2 and a.oyun.hurdalar.size() + a.oyun.lider.yolda + a.oyun.lider.canta == (an.hurda as Array).size() + 7, "aynı kişiler, aynı hurda")
	a._duraklat()
	a.arayuz.secenek(&"cikis").pressed.emit()
	await bekle(0.1)
	a.arayuz.secenek(&"yeni").pressed.emit()
	a.arayuz.secenek(&"yeni").pressed.emit()
	await bekle(0.3)
	dogru(a.oyun.gun == 1 and a.oyun.donus.is_empty() and not FileAccess.file_exists(Kayit.yol) and Kayit.oku().get("giris") == {}, "Yeni sabahı da siler")
	a.queue_free()
	Kayit.sil()


## Sabahı kayıtlı olmayan eski kayıt: gündüz açılan açıldığı ana, gece açılan sonraki sabahına döner; o sabaha varmadan kaybeden baştan başlar.
func test_sabahsiz_eski_kayit() -> void:
	kur([&"K"])
	o.gun = 6
	o.t = 30.0
	o.lider.canta = 5
	var gunduz := o.durum()
	o._gece_basla()
	var gece := o.durum()
	dogru(not gunduz.has("donus"), "eski kayıt")
	var a: Ana = await _ana_ac(gunduz)
	a.oyun.lider.canta = 20
	a.oyun._gece_basla()
	a.oyun.kaybet()
	await _yeniden(a)
	dogru(a.oyun.gun == 6 and a.oyun.lider.canta == 5 and a.oyun.t > 29.0 and not a.oyun.gece, "gündüz açılan o ana")
	a.queue_free()
	await bekle(0.1)
	Kayit.sil()
	a = await _ana_ac(gece)
	dogru(a.oyun.gece and a.oyun.kayip_durumu().get("giris") == {}, "gece açılan o gece kaybederse baştan")
	a.oyun._sabah()
	a.oyun._gece_basla()
	a.oyun.kaybet()
	await _yeniden(a)
	dogru(a.oyun.gun == 7 and not a.oyun.gece, "ilk sabahına")
	a.queue_free()
	Kayit.sil()


func test_son_gece_kaydi_acilir() -> void:
	await _secimde()
	o.tesis.secilen = &"yayin"
	o._gece_basla()
	var d := o.durum()
	await bekle(6.0)
	_dunyayi_yenile_2(5)
	dogru(o.son_gece and o.gece and o.t < 0.5 and o.tesis.secilen == &"yayin", "son gecenin başından açılır")
	esit(JSON.stringify(o.durum()), JSON.stringify(d), "aynı kayıt")
	dogru(o._dalga_listesi.size() > 50, "bütün gece önündedir")


## Tam yanan kemer jeneratörün yanan lambası kadardır; hurdasız gün kısıktır ama karanlık değildir; akşam uçtan eve söner; ödeme salonu kısar.
func test_lambalar() -> void:
	await _bolge5()
	kur([&"K", &"K", &"DE", &"DW"])
	var t := o.tesis
	var tam := func() -> int: return t._lambalar.filter(func(l: Tesis.Lamba) -> bool: return l.x > 0.0 and l.yanan == 2).size()
	var sonuk := func() -> Array: return t._lambalar.filter(func(l: Tesis.Lamba) -> bool: return l.x > 0.0 and l.yanan == 0).map(func(l: Tesis.Lamba) -> float: return l.x)
	o.gun = 3
	o.t = 30.0
	o.jenerator.isik = 0
	await bekle(0.6)
	esit(tam.call(), 0, "ödenmemiş günde hiçbiri tam yanmaz")
	esit(sonuk.call(), [], "ama hepsi kısık yanar")
	o.jenerator.isik = 3
	await bekle(0.6)
	esit(tam.call(), 3, "üç hurda, üç kemer")
	o.t = o.gunduz() - 45.0
	await bekle(0.6)
	esit(tam.call(), 2, "gün azaldıkça en dıştaki kısılır")
	o.t = o.gunduz() - 18.0
	await bekle(0.6)
	var s: Array = sonuk.call()
	dogru(not s.is_empty() and s.min() > 900.0, "akşam uçtan söner, ev hâlâ aydınlık (%s)" % [s])
	o.t = o.gunduz() - 1.5
	await bekle(0.6)
	dogru(sonuk.call().size() >= 8, "en son ev söner")


## Denek 0 her gelişinde irileşir, yarası isabetle açılır; kayıttan aynı boyda döner.
func test_denek_buyur() -> void:
	await _bolge5()
	kur([&"K", &"K"])
	_bos_gece(4)
	o.denek_gelis = 2
	o._denek_gelir(1)
	var z: Zombi = o.zombiler[-1]
	esit(z.boy, 2, "üçüncü gelişin boyu")
	z.position.x = 650.0
	for i in 17:
		z.vuruldu(null)
	await bekle(1.2)
	dogru(z._iz > 0.35 and z._catlak.visible, "yarası görünür (%.2f)" % z._iz)
	dogru(Zombi.CATLAK.all(func(c: Array) -> bool: return c.size() > 3), "çatlakların çizgisi var")
	_dunyayi_yenile_2(5)
	esit(o.zombiler[-1].boy, 2, "kayıttan aynı boyda")


## Kısa sözler, aralıklı yapılar, eski bölgelerde yer altının izi yok.
func test_bolge5_verisi() -> void:
	var b: Bolge = load(Bolge.YOL % 5)
	for s: StringName in b.sozler:
		dogru(b.sozler[s].length() <= 50, "%s kısa" % s)
	esit(b.sozler.size(), 13, "on iki söz; sonuncusu iki sondan birinin")
	var yerler: Array = b.yer.values() + [b.jenerator_x, b.yayin_x]
	yerler.sort()
	for i in yerler.size() - 1:
		dogru(yerler[i + 1] - yerler[i] >= 74.0, "yapılar arası %d" % yerler[i])
	for i in range(1, 5):
		var e: Bolge = load(Bolge.YOL % i)
		dogru(e.isik_en_cok == 0 and e.pano.is_empty() and e.denek_ara == 0 and e.ganimet_pay == 1.0, "%d. bölge değişmez" % i)
	dogru(o.jenerator == null and o.tesis == null, "1. bölgede jeneratör yok")
