class_name Yapi
extends IsYeri
## Yerleşimdeki yapı ya da kesilecek ağaç. Ödenir, kişiler yapar, bitince `seviye` artar.
## Kimlikler: K karargâh; CT, ST tezgâhlar; DE, DW iç duvar; KE, KW kule; AE1.. ağaç; XE, XW dış duvar.

var seviye := 0
var can := 0
## Tezgâhta asılı, henüz alınmamış alet.
var raf := 0
var odeme: Odeme
var _ana: Sprite2D
var _kazik: Sprite2D
var _kulube: Sprite2D
var _isiklar: Array[Sprite2D] = []
var _cadirlar: Array[Sprite2D] = []
var _duman: CPUParticles2D
var _titre := 0.0
var _onarim := 0.0


func kur(o: Oyun, ad: StringName) -> void:
	oyun = o
	kimlik = ad
	position.x = o.A.yer[ad]
	z_index = -5
	if not agac_mi() and not karargah_mi():
		_kazik = Resim.dur("yapi/kaziklar")
		_kazik.position.y = 1
		add_child(_kazik)
	var y := -58.0
	match ad:
		&"K":
			_karargah_kur()
			can = o.A.karargah_can
			y = -74.0
		&"CT": _ana = Resim.dur("yapi/tezgah_cekic", 4)
		&"ST": _ana = Resim.dur("yapi/tezgah_silah", 4)
		&"KE", &"KW": _ana = Resim.dur("yapi/kule", 4)
		&"AE1", &"AW2": _ana = Resim.dur("dunya/agac_a", 2)
		&"AE2", &"AW1": _ana = Resim.dur("dunya/agac_b", 2)
		_: _ana = Resim.dur("yapi/duvar", 7)
	if duvar_mi():
		z_index = 1
		y = -84.0
	elif tezgah_mi():
		y = -64.0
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
	_kulube = Resim.dur("yapi/kulube")
	_kulube.position.y = 2
	add_child(_kulube)
	_ana = Resim.dur("yapi/karargah", 4)
	add_child(_ana)
	for yol: String in ["yapi/kulube_isik", "yapi/karargah_isik"]:
		var s := Resim.dur(yol)
		s.position.y = 2 if _isiklar.is_empty() else 0
		oyun.manzara.pencere(s)
		add_child(s)
		_isiklar.append(s)
	_duman = CPUParticles2D.new()
	_duman.position = Vector2(38, -98)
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


## Şu an yapılan işin ayar adı (karargâhta aşamaya göre).
func is_adi() -> StringName:
	return StringName("K%d" % (seviye + 1)) if karargah_mi() else kimlik


func elle_olur() -> bool:
	return kimlik in [&"CT", &"ST"] or (karargah_mi() and seviye == 0)


func _acik() -> bool:
	return kalan <= 0.0 and oyun.yapi_acik(self)


## Ne için ödenecek: yapının kendisi ya da tezgâhtaki alet.
func bedel_yenile() -> void:
	if odeme.dolu + odeme.yolda > 0:
		return
	odeme.bedel = oyun.A.bedel[alet() if tezgah_mi() and seviye > 0 else is_adi()] if not (karargah_mi() and seviye >= 2) else 0
	odeme.ad = alet() if tezgah_mi() and seviye > 0 else is_adi()


func _odendi() -> void:
	if tezgah_mi() and seviye > 0:
		raf += 1
		oyun.ses.cal(&"upgrade", position.x, 1.2)
		oyun.olay.emit(&"odendi", alet())
	else:
		kalan = oyun.A.is_yuku[is_adi()]
		oyun.olay.emit(&"odendi", is_adi())
	tazele()


func is_var() -> bool:
	return kalan > 0.0 or (hasarli() and not oyun.gece)


func hasarli() -> bool:
	return duvar_mi() and seviye > 0 and can < oyun.A.duvar_can[kimlik]


func calis(is_miktari: float, kisi: Kisi) -> void:
	if kalan > 0.0:
		super(is_miktari, kisi)
		tazele()
	elif hasarli():
		_onarim += is_miktari / oyun.A.cekic_gucu * oyun.A.onarim_hizi
		while _onarim >= 1.0:
			_onarim -= 1.0
			can = mini(can + 1, oyun.A.duvar_can[kimlik])
		tazele()


func bitir(_kisi: Kisi) -> void:
	var ad := is_adi()
	seviye += 1
	if duvar_mi():
		can = oyun.A.duvar_can[kimlik]
	oyun.toz(position.x - 20.0)
	oyun.toz(position.x + 20.0)
	oyun.ses.cal(&"build_done", position.x)
	tazele()
	oyun.olay.emit(&"bitti", ad)


func vurul() -> void:
	can -= 1
	_titre = 0.18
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
			oyun.olay.emit(&"yikildi", kimlik)
	tazele()


func _yikil() -> void:
	_kulube.visible = false
	_ana.texture = preload("res://assets/yapi/karargah_yikik.png")
	_ana.hframes = 5
	create_tween().tween_property(_ana, "frame", 4, 1.0).from(0)
	set_physics_process(false)


func _physics_process(dt: float) -> void:
	if _titre > 0.0:
		_titre -= dt
		_ana.position.x = 0.0 if _titre <= 0.0 else roundf(sin(_titre * 70.0))


## Alttan yukarı `oran` kadarını gösterir.
func _kes(s: Sprite2D, oran: float) -> void:
	var t := s.texture.get_size()
	var h := roundf(t.y * clampf(oran, 0.0, 1.0))
	s.region_enabled = true
	s.region_rect = Rect2(0, t.y - h, t.x, h)
	s.offset.y = -h * 0.5


func tazele() -> void:
	if can <= 0 and karargah_mi():
		return
	bedel_yenile()
	var ilerleme := 1.0 - kalan / oyun.A.is_yuku[is_adi()] if kalan > 0.0 else 0.0
	var kuruluyor := kalan > 0.0
	if karargah_mi():
		odeme.position.y = -74.0 if seviye == 0 else -112.0
		_duman.emitting = seviye >= 1
		for c in _cadirlar:
			c.visible = seviye < 2
		_kulube.visible = (seviye == 1 and ilerleme < 0.34) or (seviye == 0 and kuruluyor)
		_kes(_kulube, 1.0 if seviye == 1 else ilerleme)
		_ana.visible = seviye != 1 or kuruluyor
		_ana.frame = 0 if seviye == 0 or ilerleme < 0.34 else (1 if ilerleme < 0.67 else 2)
		if seviye >= 2:
			_ana.frame = 3
		_isiklar[0].visible = seviye == 1 and not kuruluyor
		_isiklar[1].visible = seviye == 2
		return
	if agac_mi():
		_ana.frame = 0 if seviye == 0 else 1
		return
	_kazik.visible = seviye == 0 and (kuruluyor or oyun.yapi_acik(self))
	_ana.visible = seviye > 0 or kuruluyor
	if tezgah_mi():
		_ana.frame = mini(raf, 3)
		_kazik.visible = _kazik.visible and not kuruluyor
		if kuruluyor:
			_ana.visible = ilerleme > 0.5
	elif duvar_mi():
		_ana.frame = mini(int(ilerleme * 3.0), 2) if kuruluyor else (3 if kimlik.begins_with("D") else 4)
		if seviye > 0 and can * 2 < oyun.A.duvar_can[kimlik]:
			_ana.frame = 5
	else:
		_ana.frame = mini(int(ilerleme * 3.0), 2) if kuruluyor else 3
