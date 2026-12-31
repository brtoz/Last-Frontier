class_name Yapi
extends IsYeri
## Yerleşimdeki yapı ya da kesilecek ağaç. Ödenir, kişiler yapar, bitince `seviye` artar.
## Kimlikler: K karargâh; CT, ST tezgâhlar; DE, DW iç duvar; KE, KW kule; AE1.. ağaç; XE, XW dış duvar; FI direk ve dibindeki fıçı (iki fıçılı bölgede ikinci aşaması FI2); RE revir; PR projektörün ayağı; KP1, KP2 boru kapağı (`Boru`).
## İkinci harf E yuva yanı, W araç yanı.

const DUVAR := preload("res://assets/yapi/duvar_ic.png")
const DUVAR_TAS := preload("res://assets/yapi/duvar_dis.png")

var seviye := 0
var can := 0
## Tezgâhta asılı, henüz alınmamış alet.
var raf := 0
var odeme: Odeme
var _ana: Sprite2D
var _kazik: Sprite2D
var _iskelet: Sprite2D
var _kulube: Sprite2D
var _isiklar: Array[Sprite2D] = []
## Karargâhın aşama başına kapı feneri, kulenin ve duvarın feneri.
var _fenerler: Array[Sprite2D] = []
var _iskele: Array[Sprite2D] = []
## Bu duvar yıkıldı: yenisi yapılana dek kırıkları durur.
var yikik := false
var _cadirlar: Array[Sprite2D] = []
var _duman: CPUParticles2D
var _titre := 0.0
var _onarim := 0.0


func kur(o: Oyun, ad: StringName) -> void:
	oyun = o
	kimlik = ad
	position.x = o.B.yer[ad]
	z_index = -5
	if not karargah_mi():
		_kazik = Resim.dur("yapi/kaziklar")
		_kazik.position.y = 1
		add_child(_kazik)
	var y := -58.0
	match ad:
		&"K":
			_karargah_kur()
			can = en_cok_can()
			y = -62.0
		&"CT": _ana = Resim.dur("yapi/tezgah_cekic", 4)
		&"ST": _ana = Resim.dur("yapi/tezgah_silah", 4)
		&"KE", &"KW":
			_ana = Resim.dur("yapi/kule", 4)
			_fenerler.append(o.manzara.lamba(self, Vector2(0, -118), 56, Color("f5a942"), 0.9))
		&"FI":
			_ana = Resim.dur("yapi/direk")
			_ana.offset.x = 14
		&"RE":
			_ana = Resim.dur("yapi/revir")
			_ana.position.y = 2
			_iskelet = Resim.dur("yapi/revir_kaba")         # direkler ve boş karyola; bez üstüne gerilir
			_iskelet.position.y = 2
			add_child(_iskelet)
			var isik := Resim.dur("yapi/revir_isik")
			isik.position.y = 2
			o.manzara.pencere(isik)
			_ana.add_child(isik)
			isik.position.y = 0
			_isiklar.append(isik)
			_fenerler.append(o.manzara.lamba(self, Vector2(0, -36), 66, Color("f5c98a"), 0.8))
		&"PR": _ana = Resim.dur("yapi/projektor")
		&"KP1", &"KP2": _ana = Resim.dur("yapi/kapak_%s" % ("kalin" if ad == &"KP1" else "ince"), 3)
		&"AE1", &"AW2": _ana = Resim.dur(o.B.agaclar[0], 2)
		&"AE2", &"AW1": _ana = Resim.dur(o.B.agaclar[1], 2)
		_:
			_ana = Resim.dur("yapi/duvar_ic" if ad.begins_with("D") else "yapi/duvar_dis", 6)
			_ana.flip_h = position.x < 0.0
			_fenerler.append(o.manzara.lamba(self, Vector2(signf(position.x) * 26.0, -30), 39, Color("f5a942"), 0.7))
	if duvar_mi():
		z_index = -1
		y = -76.0
	elif tezgah_mi():
		y = -70.0
	if _ana.get_parent() == null:
		add_child(_ana)
	odeme = Odeme.yap(ad, 0, y, _acik, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)


func _karargah_kur() -> void:
	for x: float in [-226.0, 212.0]:
		var c := Resim.dur("dunya/kamp_cadir")
		c.position.x = x
		c.flip_h = x > 0
		add_child(c)
		_cadirlar.append(c)
	_iskelet = Resim.dur("yapi/%siskelet" % oyun.B.ev)
	_iskelet.position.y = 1
	add_child(_iskelet)
	_kulube = Resim.dur("yapi/%skulube" % oyun.B.ev)
	_kulube.position.y = 2
	add_child(_kulube)
	_ana = Resim.dur("yapi/%skonak" % oyun.B.ev)
	_ana.position.y = 2
	add_child(_ana)
	for yol: String in ["yapi/%skulube_isik", "yapi/%skonak_isik"]:
		var s := Resim.dur(yol % oyun.B.ev)
		s.position.y = 2
		oyun.manzara.pencere(s)
		add_child(s)
		_isiklar.append(s)
	for yer: Array in [[Vector2(29, -36), 62], [Vector2(0, -36), 96]]:
		_fenerler.append(oyun.manzara.lamba(self, yer[0], yer[1], Color("f5a942"), 1.0))
	for i in 2:
		var s := Resim.dur("yapi/iskele")
		add_child(s)
		_iskele.append(s)
	_duman = CPUParticles2D.new()
	_duman.amount = 14
	_duman.lifetime = 4.0
	_duman.direction = Vector2(0.4, -1)
	_duman.spread = 12.0
	_duman.gravity = Vector2(2, -3)
	_duman.initial_velocity_min = 7.0
	_duman.initial_velocity_max = 11.0
	_duman.scale_amount_min = 2.0
	_duman.scale_amount_max = 4.0
	_duman.color = Color(0.72, 0.68, 0.62, 0.35)
	_duman.show_behind_parent = true
	add_child(_duman)


func karargah_mi() -> bool:
	return kimlik == &"K"


func duvar_mi() -> bool:
	return oyun.A.duvar_can.has(kimlik)


func tezgah_mi() -> bool:
	return kimlik in [&"CT", &"ST"]


func agac_mi() -> bool:
	return kimlik.begins_with("A")


func alet() -> StringName:
	return Kisi.CEKIC if kimlik == &"CT" else Kisi.SILAH


## Bittikten sonra burada ayrıca ödenen: tezgâhta alet, direkte baskının bayrağı.
func satar() -> StringName:
	if seviye == 0:
		return &""
	return alet() if tezgah_mi() else (&"BA" if kimlik == &"FI" and seviye >= oyun.B.fici_sayisi() else &"")


## Giderken arkada yanık bırakılan ışık.
func yanik_birak() -> void:
	if seviye > 0:
		for s: Sprite2D in _isiklar + _fenerler:
			oyun.manzara.hep_yak(s)


func ic_duvar_mi() -> bool:
	return kimlik in [&"DE", &"DW"]


## İç duvar ikinci kez ödenince taş temelli olur (DE2, DW2) ve dış duvar kadar dayanır.
func en_cok_can() -> int:
	if karargah_mi():
		return oyun.A.karargah_can[seviye]
	return oyun.A.duvar_can[StringName(kimlik + "2") if ic_duvar_mi() and seviye > 1 else kimlik]


## Şu an yapılan işin ayar adı (karargâhta ve iç duvarda aşamaya göre).
func is_adi() -> StringName:
	if karargah_mi():
		return StringName("K%d" % (seviye + 1))
	return StringName(kimlik + "2") if (ic_duvar_mi() or kimlik == &"FI") and seviye > 0 else kimlik


func elle_olur() -> bool:
	return kimlik in [&"CT", &"ST"] or (karargah_mi() and seviye == 0)


func _acik() -> bool:
	return kalan <= 0.0 and oyun.yapi_acik(self)


## Ne için ödenecek: yapının kendisi ya da tezgâhtaki alet.
func bedel_yenile() -> void:
	if odeme.dolu + odeme.yolda > 0:
		return
	odeme.ad = is_adi() if satar() == &"" else satar()
	odeme.bedel = oyun.B.bedel[odeme.ad] if not (karargah_mi() and seviye >= 2) else 0


func _odendi() -> void:
	if satar() == &"BA":
		oyun.olay.emit(&"odendi", &"BA")
		oyun.baskin.basla()
	elif satar() != &"":
		raf += 1
		oyun.ses.cal(&"upgrade", position.x, 1.2)
		oyun.olay.emit(&"odendi", alet())
	else:
		kalan = oyun.B.is_yuku[is_adi()]
		oyun.olay.emit(&"odendi", is_adi())
	tazele()


func is_var() -> bool:
	return kalan > 0.0 or (hasarli() and not oyun.gece)


func hasarli() -> bool:
	return duvar_mi() and seviye > 0 and can < en_cok_can()


func calis(is_miktari: float, kisi: Kisi) -> void:
	if kalan > 0.0:
		super(is_miktari, kisi)
		tazele()
	elif hasarli():
		_onarim += is_miktari / oyun.A.cekic_gucu * oyun.A.onarim_hizi
		while _onarim >= 1.0:
			_onarim -= 1.0
			can = mini(can + 1, en_cok_can())
		tazele()


func bitir(_kisi: Kisi) -> void:
	var ad := is_adi()
	var once := en_cok_can() if karargah_mi() else 0
	seviye += 1
	yikik = false
	_titre = 0.12
	if duvar_mi():
		can = en_cok_can()
	elif karargah_mi():
		can += en_cok_can() - once
	if agac_mi():                                           # devrilen ağacın yaprakları savrulur
		oyun.kirinti(Vector2(position.x, -80), oyun.B.yaprak if not oyun.B.yaprak.is_empty() else [Color("c4652d"), Color("d59a3c")] if not oyun.B.yagmur else [Color("5c5853"), Color("7c776e")], 26, 50.0)
	for i in ([-66.0, -22.0, 22.0, 66.0] if karargah_mi() else [-14.0, 14.0]):
		oyun.toz(position.x + i)
	oyun.ses.cal(&"build_done", position.x)
	tazele()
	oyun.olay.emit(&"bitti", ad)


func vurul(hasar := 1) -> void:
	can -= hasar
	_titre = 0.18
	oyun.alarm(position.x)
	oyun.ses.cal(&"melee_hit", position.x, oyun.zar.randf_range(0.85, 1.05))
	oyun.efekt(&"hit_spark", Vector2(position.x + signf(position.x) * 8.0, -26), 3, 14)
	if can <= 0:
		oyun.ses.cal(&"building_collapse", position.x)
		oyun.toz(position.x)
		if karargah_mi():
			_yikil()
			oyun.kaybet()
		else:
			seviye = 0
			kalan = minf(kalan, oyun.B.is_yuku[kimlik])     # güçlendirmesi ödenmişse o hurda yeniden yapımına sayılır
			yikik = true
			oyun.kirinti(Vector2(position.x, -30), [Color("5f473a"), Color("80634d")], 18, 80.0)
			oyun.olay.emit(&"yikildi", kimlik)
	tazele()


func _yikil() -> void:
	for s: Sprite2D in [_kulube, _iskelet] + _isiklar + _iskele + _fenerler:
		s.visible = false
	for i in 5:
		oyun.toz(position.x - 60.0 + 30.0 * i)
	_ana.texture = load("res://assets/yapi/%syikinti.png" % oyun.B.ev)
	_ana.region_enabled = false
	_ana.offset.y = -31
	_ana.visible = true
	_duman.position = Vector2(-10, -24)
	_duman.emitting = true
	set_physics_process(false)


func _physics_process(dt: float) -> void:
	if _titre > 0.0:
		_titre -= dt
		_ana.position.x = 0.0 if _titre <= 0.0 else roundf(sin(_titre * 70.0))


## Alttan yukarı `oran` kadarını gösterir. Çok kareli çizimde kare `kare` ile seçilir.
func _kes(s: Sprite2D, oran: float, kare := 0, kareler := 1) -> void:
	var t := s.texture.get_size()
	var w := t.x / kareler
	var h := roundf(t.y * clampf(oran, 0.0, 1.0))
	s.hframes = 1
	s.region_enabled = true
	s.region_rect = Rect2(w * kare, t.y - h, w, h)
	s.offset.y = -h * 0.5


func tazele() -> void:
	if can <= 0 and karargah_mi():
		return
	bedel_yenile()
	var ilerleme := 1.0 - kalan / oyun.B.is_yuku[is_adi()] if kalan > 0.0 else 0.0
	var kuruluyor := kalan > 0.0
	if karargah_mi():
		odeme.position.y = -62.0 if seviye == 0 else -112.0
		_duman.emitting = seviye >= 1 and oyun.jenerator == null   # yer altında baca tütmez
		for c in _cadirlar:
			c.visible = seviye < 2
		_duman.position = Vector2(38, -98) if seviye == 1 else Vector2(43, -128)
		_iskelet.visible = seviye == 0
		_kulube.visible = (seviye == 1 and ilerleme < 0.7) or (seviye == 0 and kuruluyor)
		_kes(_kulube, 1.0 if seviye == 1 else ilerleme)
		_ana.visible = seviye >= 2 or (seviye == 1 and kuruluyor)
		_kes(_ana, 1.0 if seviye >= 2 else ilerleme)
		for i in 2:
			_iskele[i].visible = kuruluyor
			_iskele[i].position.x = (i * 2 - 1) * (62 if seviye == 0 else 84)
			_isiklar[i].visible = seviye == i + 1 and not kuruluyor
			_fenerler[i].visible = seviye == i + 1 and not kuruluyor
		return
	_kazik.visible = seviye == 0 and (kuruluyor or oyun.yapi_acik(self))
	if agac_mi():                                           # ipli kazık: bu ağaç kesilebilir
		_ana.frame = 0 if seviye == 0 else 1
		return
	_ana.visible = seviye > 0 or kuruluyor
	if kimlik == &"FI":
		odeme.position.y = -58.0 if seviye == 0 else -92.0      # askının üstünde
		return
	if tezgah_mi():
		_kazik.visible = _kazik.visible and not kuruluyor
		_kes(_ana, ilerleme if kuruluyor else 1.0, mini(raf, 3), 4)
	elif kimlik == &"PR":
		_kes(_ana, ilerleme / Projektor.KALDIR if kuruluyor else 1.0)
	elif kimlik == &"RE":
		_iskelet.visible = kuruluyor
		_kes(_iskelet, ilerleme * 2.2)
		_ana.visible = seviye > 0 or ilerleme > 0.45
		_kes(_ana, (ilerleme - 0.45) / 0.55 if kuruluyor else 1.0)
		_isiklar[0].visible = seviye > 0
		_fenerler[0].visible = seviye > 0
	elif duvar_mi():
		if ic_duvar_mi():
			_ana.texture = DUVAR_TAS if seviye > 1 else DUVAR
		_ana.frame = mini(int(ilerleme * 3.0), 2) if kuruluyor and seviye == 0 else 3
		if seviye > 0 and can * 2 < en_cok_can():
			_ana.frame = 4
		elif yikik and not kuruluyor:
			_ana.visible = true
			_ana.frame = 5
		_fenerler[0].visible = seviye > 0
	else:
		_fenerler[0].visible = seviye > 0
		_ana.frame = mini(int(ilerleme * 3.0), 2) if kuruluyor else 3
