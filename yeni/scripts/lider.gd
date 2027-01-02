class_name Lider
extends Figur
## Oyuncunun kişisi. Yürür, koşar, hurda taşır ve öder; yalnız dururken kendiliğinden ateş eder.

var canta := 0
## Yalnız test paketinde ("Android Test" ön ayarının özelliği): çanta hep dolu kalır.
static var sinirsiz := OS.has_feature("sinirsiz")
## Çantaya doğru uçan hurda (yer hesabı için).
var yolda := 0
var mermi := 18
var soluk := 4.0
## Düşmüşse kalkmasına kalan süre.
var dusuk := 0.0
var _dokunulmaz := 0.0
var _ates := 0.0
var _dolum := 0.0
var _adim := 0.0
var _ode := 0.0
var _basili := false
var _bitti := false
var _hedef: Odeme
## Basılı tutarken beslenen yer (`Odeme.surer`): o kapanınca parmak yandakini ödemeye başlamasın.
var _beslenen: Odeme
var _isaret := Node2D.new()
## Düğmeye basar basmaz elden kalkan ilk hurda. Daha ödenmemiştir: `odeme_ilk` dolunca uçar, erken bırakılınca ele geri iner.
var _kalkan := Sprite2D.new()
var _kalk := 0.0
var _ilk := false


func _ready() -> void:
	kur(oyun, &"lider")
	z_index = 2
	cizim.sprite_frames = Resim.karakter("player", Resim.LIDER)
	cizim.play(&"idle")
	soluk = oyun.A.soluk
	mermi = oyun.A.mermi
	_isaret.draw.connect(_isaret_ciz)
	oyun.manzara.isiksiz(_isaret)
	add_child(_isaret)
	_kalkan.texture = Odeme.DOLU
	_kalkan.hframes = 3
	_kalkan.z_index = 29
	_kalkan.visible = false
	oyun.manzara.isiksiz(_kalkan)
	add_child(_kalkan)


func ayakta() -> bool:
	return dusuk <= 0.0


func yer_var() -> bool:
	return sinirsiz or canta + yolda < oyun.A.canta


func odeme_hedefi() -> Odeme:
	return _hedef


func adim(dt: float) -> void:
	_isaret.queue_redraw()
	if sinirsiz:
		canta = oyun.A.canta
	if dusuk > 0.0:
		dusuk -= dt
		hedef_birak()
		if dusuk <= 0.0:
			position.x = 0.0
			_kilit = 0.0
			cizim.modulate.a = 1.0
			mermi = oyun.A.mermi
			oyun.kamera_atla()
		return
	_dokunulmaz -= dt
	cizim.modulate.a = 0.45 if _dokunulmaz > 0.0 and fmod(_dokunulmaz, 0.2) > 0.1 else 1.0
	var g := oyun.girdi
	var yurume := g.yon if g != null and not g.ode else 0
	_topla()
	_hedef_sec()
	_odeme(dt, g != null and g.ode)
	_kalkani_isle(dt, g != null and g.ode)
	if yurume != 0:
		var kosuyor := g.kos and soluk > 0.0
		soluk = maxf(0.0, soluk - dt) if kosuyor else soluk
		if soluk <= 0.0:
			g.kos = false
		bak(yurume)
		var x := position.x + yurume * (oyun.A.kos if kosuyor else oyun.A.yuru) * dt
		position.x = clampf(x, oyun.B.harita.x, oyun.B.harita.y)
		oynat(&"run" if kosuyor else &"walk")
		_adim -= dt
		if _adim <= 0.0:
			_adim = 0.24 if kosuyor else 0.32
			oyun.ses.cal(&"step" if oyun.zar.randf() < 0.5 else &"step_b", position.x, oyun.zar.randf_range(0.85, 1.15))
			if kosuyor:
				oyun.kirinti(Vector2(position.x - yon * 6, -1), [Color("87664a"), Color("6b4e38")], 3, 26.0)
	else:
		oynat(&"idle")
		_silah(dt)
	if yurume == 0 or not g.kos:
		soluk = minf(oyun.A.soluk, soluk + dt * oyun.A.soluk / oyun.A.soluk_dolma)
	_ates -= dt
	if mermi < oyun.A.mermi and (absf(position.x) < oyun.A.karargah_yakin or oyun.baskin.yakin(position.x)):
		var sakin := oyun.zombi_yakin(position.x, oyun.A.sicak_menzil) == null
		_dolum += dt * oyun.A.mermi / (oyun.A.mermi_dolma if sakin else oyun.A.mermi_dolma_sicak)
		while _dolum >= 1.0:
			_dolum -= 1.0
			mermi = mini(mermi + 1, oyun.A.mermi)


func _silah(_dt: float) -> void:
	if _ates > 0.0 or mermi <= 0:
		return
	var z := oyun.nisan(position.x, oyun.A.lider_menzil)
	if z == null:
		return
	mermi -= 1
	_ates = oyun.A.lider_aralik
	bak(signi(int(z.position.x - position.x)))
	bir_kez(&"interact", 0.35)
	oyun.ates(position + Vector2(yon * 16, -20), z, oyun.A.lider_isabet, null)


func _topla() -> void:
	for h: Hurda in oyun.hurdalar.duplicate():
		if not h.ucuyor() and h.bekle <= 0.0 and absf(h.position.x - position.x) < oyun.A.toplama_menzili:
			if yer_var():
				oyun.cantaya_ucur(h)
			else:                                       # çanta dolu: parça ayak ucunda seker
				h.bekle = 0.8
				h.hiz = Vector2(oyun.zar.randf_range(-14, 14), -70)


## Lidere en yakın açık ödeme yeri; ödeme sürerken değişmez.
func _hedef_sec() -> void:
	if _hedef != null and is_instance_valid(_hedef) and (_hedef.dolu + _hedef.yolda > 0 or _hedef.tut > 0.0) and absf(_hedef.global_position.x - position.x) < _menzil(_hedef) + 12.0:
		return
	var iyi: Odeme = null
	var en := INF
	for o in oyun.odemeler() if not oyun.kapanista else []:
		var m := absf(o.global_position.x - position.x)
		if m < en and m < _menzil(o) and o.acik.call():
			en = m
			iyi = o
	if iyi != _hedef:
		hedef_birak()
		_hedef = iyi
		if iyi != null:
			iyi.gorunur = true


func _menzil(o: Odeme) -> float:
	return o.menzil if o.menzil > 0.0 else oyun.A.odeme_menzili


func hedef_birak() -> void:
	if _hedef != null and is_instance_valid(_hedef):
		_hedef.gorunur = false
		_hedef.tut = 0.0
		_geri_dok()
	_hedef = null


## Yuvalara oturmuş ama tamamlanmamış hurda yere düşer.
func _geri_dok() -> void:
	if _hedef.dolu > 0:
		for i in _hedef.dolu:
			var yer := _hedef.yuva_yeri(i)                    # liderin ayağına doğru düşer, uzağa saçılmaz
			oyun.hurda_koy(yer, Vector2((position.x - yer.x) * 1.5 + oyun.zar.randf_range(-14, 14), -20), 0.5)
		oyun.ses.cal(&"hurda", position.x, 0.7)
		_hedef.dolu = 0
		_hedef.queue_redraw()


func _odeme(dt: float, basili: bool) -> void:
	if not basili:
		if _basili and _hedef != null and _hedef.yolda == 0:
			_geri_dok()
		elif _hedef != null and _hedef.yolda == 0 and _hedef.dolu > 0:
			_geri_dok()
		if _hedef != null:
			_hedef.tut = 0.0
		_basili = false
		_bitti = false
		_beslenen = null
		return
	if not _basili:
		_basili = true
		_ilk = true
		_ode = oyun.A.odeme_ilk
		bir_kez(&"interact", 0.4)
	_ode -= dt
	if _beslenen != null and _hedef != _beslenen:
		_bitti = true
	if _hedef != null and _hedef.sure > 0.0:                # hurdasız iş: basılı tutmak yeter
		if not _bitti and not _hedef.mesgul.call():
			_hedef.tut += dt
			if _hedef.tut >= _hedef.sure:
				_bitti = true
				_hedef.tut = 0.0
				_hedef.tamam.call()
		return
	if _hedef == null or _bitti or _ode > 0.0 or _hedef.dolu + _hedef.yolda >= _hedef.bedel:
		return
	_ode = _hedef.ara if _hedef.ara > 0.0 else oyun.A.odeme_ara
	if canta <= 0:
		oyun.ses.cal(&"dialogue_open", position.x, 0.6)
		_ode = 0.6
		return
	canta -= 1
	_ilk = false
	var o := _hedef
	var i := o.dolu + o.yolda
	o.yolda += 1
	if o.surer:
		_beslenen = o
	elif i + 1 >= o.bedel:
		_bitti = true
	var h := oyun.hurda_koy(position + (_kalkan.position if _kalk > 0.0 else Vector2(yon * 6, -22)), Vector2.ZERO, 0.0)
	h.frame = i % 3
	h.z_index = 31
	h.uc(func() -> Vector2: return o.yuva_yeri(i) if is_instance_valid(o) else h.position, func() -> void:
		oyun.hurdalar.erase(h)
		oyun.ses.cal(&"hurda", position.x, 0.92 + 0.07 * i)
		if not is_instance_valid(o):
			return
		if o != _hedef and o.dolu + o.yolda < o.bedel:      # havadayken yürünüp gidildi: yarım ödeme yuvada kalmaz, yere düşer
			o.yolda -= 1
			oyun.hurda_koy(o.yuva_yeri(i), Vector2(oyun.zar.randf_range(-14, 14), -20), 0.5)
		else:
			o.otur())


## İlk hurdanın kalkışı: basılı tutmanın dolduracağı, kısacık dokunuşta bile görülür.
func _kalkani_isle(dt: float, basili: bool) -> void:
	var tutar := basili and _ilk and not _bitti and canta > 0 and _hedef != null and _hedef.sure <= 0.0
	if tutar:
		_kalk = clampf(1.0 - _ode / oyun.A.odeme_ilk, 0.01, 1.0)
	elif not _ilk:                                          # uçtu: yerini gerçek hurda aldı
		_kalk = 0.0
	elif _kalk > 0.0:
		_kalk = maxf(0.0, _kalk - dt * 4.0)
		if _kalk == 0.0:
			oyun.ses.cal(&"hurda", position.x, 0.7)
	_kalkan.visible = _kalk > 0.0 and ayakta()
	if _kalkan.visible:
		var bas := Vector2(yon * 6, -22)
		var yuva := _hedef.yuva_yeri(0) - position if _hedef != null else bas + Vector2(0, -50)
		_kalkan.position = bas.lerp(yuva, 0.5 * (1.0 - (1.0 - _kalk) * (1.0 - _kalk))).round()


func vurul(it: int) -> void:
	if _dokunulmaz > 0.0:
		return
	_dokunulmaz = oyun.A.dokunulmaz
	position.x += it * 30.0
	hedef_birak()
	oyun.efekt(&"hit_spark", position + Vector2(0, -28), 3, 14)
	oyun.sarsinti = 0.25
	if canta > 0:
		var n := mini(canta, oyun.A.sacilan)
		canta -= n
		for i in n:
			oyun.hurda_koy(position + Vector2(0, -24), Vector2(it * oyun.zar.randf_range(20, 90), oyun.zar.randf_range(-130, -60)), 0.9)
		bir_kez(&"injured", 0.35)
		oyun.ses.cal(&"player_hurt", position.x)
		oyun.olay.emit(&"lider_vuruldu", &"")
	else:
		dusuk = oyun.A.kalkma
		bir_kez(&"death", 99.0)
		oyun.ses.cal(&"player_death", position.x)
		oyun.olay.emit(&"lider_dustu", &"")


## Belindeki mermi ışığı: yeşil dolu, kehribar azaldı (yanıp söner), sönük boş.
func _isaret_ciz() -> void:
	if not ayakta():
		return
	var c := Color("8fbf6a")
	if mermi <= 0:
		c = Color("3a1d15")
	elif mermi <= oyun.A.mermi_az:
		c = Color("e8923a") if fmod(oyun.t, 0.5) > 0.2 else Color("5e2d1c")
	_isaret.draw_rect(Rect2(-yon * 1 - 1, -19, 2, 2), c)
